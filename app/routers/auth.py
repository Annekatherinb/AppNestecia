import secrets
import hashlib
import logging
from datetime import datetime, timedelta, timezone
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, status, Query
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.database import get_db
from app.core.security import (hash_password, verify_password,
                                create_access_token, get_current_user)
from app.models.user import User, PasswordResetToken, EmailVerificationToken
from app.schemas.user import (UserRegister, TokenResponse,
                               UserProfile, ChangePassword,
                               ForgotPassword, ResetPassword, UserUpdate,
                               VerifyEmailRequest)

logger = logging.getLogger("appnestecia.auth")
router = APIRouter(prefix="/auth", tags=["Autenticación"])

def hash_token(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8")).hexdigest()

def send_or_log_email(to_email: str, subject: str, message: str, token: str, purpose: str):
    """
    Envía email vía SMTP si está configurado, o escribe en el log del servidor
    para pruebas de desarrollo (docs/PRUEBAS_MANUALES.md).
    """
    if settings.SMTP_HOST and settings.SMTP_USER:
        try:
            import smtplib
            from email.mime.text import MIMEText
            msg = MIMEText(message, "plain", "utf-8")
            msg["Subject"] = subject
            msg["From"] = settings.MAIL_FROM
            msg["To"] = to_email
            with smtplib.SMTP(settings.SMTP_HOST, settings.SMTP_PORT) as server:
                server.starttls()
                server.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
                server.send_message(msg)
            return
        except Exception as e:
            logger.error(f"Error enviando correo SMTP a {to_email}: {e}")

    # Modo desarrollo: registrar en el log del contenedor
    print(f"\n[CORREO DEV - {purpose.upper()}] Para: {to_email} | Asunto: {subject} | Token: {token}\n", flush=True)


# ─── REGISTRO ──────────────────────────────────────────────────
@router.post("/register", response_model=UserProfile, status_code=status.HTTP_201_CREATED)
def register(data: UserRegister, db: Session = Depends(get_db)):
    # Validación de dominio institucional permitido (Decisión D2)
    allowed_domains = settings.allowed_domains_list
    if allowed_domains:
        email_domain = data.email.split("@")[-1].lower()
        if email_domain not in allowed_domains:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"El dominio del correo debe ser uno de los permitidos: {', '.join(allowed_domains)}"
            )

    # VULN-04 & Decisión D1: Respuesta idéntica y genérica si usuario o correo ya existen
    existing_user = db.query(User).filter(
        (User.username == data.username) | (User.email == data.email)
    ).first()
    if existing_user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="No pudimos completar el registro con esos datos. Verifica la información o intenta iniciar sesión."
        )

    # VULN-09: Todo nuevo registro recibe rol estudiante y email_verified=False
    user = User(
        username        = data.username,
        email           = data.email,
        password_hash   = hash_password(data.password),
        nombre          = data.nombre,
        apellido        = data.apellido,
        codigo          = data.codigo,
        especializacion = data.especializacion or "Anestesiología",
        semestre        = data.semestre or 1,
        fecha_ingreso   = data.fecha_ingreso,
        rol             = "estudiante",
        is_active       = True,
        email_verified  = False,
        token_version   = 0,
        failed_login_attempts = 0,
    )
    db.add(user)
    db.flush()

    # Generar token de verificación de correo
    raw_token = secrets.token_urlsafe(32)
    t_hash = hash_token(raw_token)
    now = datetime.now(timezone.utc)
    expires = now + timedelta(hours=24)

    verification_record = EmailVerificationToken(
        user_id    = user.id,
        token_hash = t_hash,
        expires_at = expires,
    )
    db.add(verification_record)
    db.commit()
    db.refresh(user)

    send_or_log_email(
        to_email = user.email,
        subject  = "Verifica tu cuenta - AppNestecia",
        message  = f"Bienvenido a AppNestecia. Usa este token para verificar tu cuenta: {raw_token}",
        token    = raw_token,
        purpose  = "verificacion_correo",
    )

    return user


# ─── VERIFICAR CORREO ──────────────────────────────────────────
@router.post("/verify-email")
def verify_email(data: VerifyEmailRequest, db: Session = Depends(get_db)):
    t_hash = hash_token(data.token)
    now = datetime.now(timezone.utc)
    record = db.query(EmailVerificationToken).filter(
        EmailVerificationToken.token_hash == t_hash,
        EmailVerificationToken.used_at.is_(None),
        EmailVerificationToken.expires_at > now,
    ).first()

    if not record:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Token de verificación inválido o expirado.",
        )

    record.used_at = now
    user = db.query(User).filter(User.id == record.user_id).first()
    if user:
        user.email_verified = True
        user.email_verified_at = now
    db.commit()

    return {"message": "Correo electrónico verificado exitosamente. Ya puedes iniciar sesión."}


@router.get("/verify-email")
def verify_email_get(token: str = Query(...), db: Session = Depends(get_db)):
    return verify_email(VerifyEmailRequest(token=token), db)


# ─── LOGIN ─────────────────────────────────────────────────────
@router.post("/login", response_model=TokenResponse)
def login(
    form_data: OAuth2PasswordRequestForm = Depends(),
    db: Session = Depends(get_db),
):
    user = db.query(User).filter(User.username == form_data.username).first()
    now = datetime.now(timezone.utc)

    # VULN-05: Rate limiting y bloqueo por cuenta
    if user and user.locked_until:
        # MySQL datetimes can be naive
        locked_time = user.locked_until
        if locked_time.tzinfo is None:
            locked_time = locked_time.replace(tzinfo=timezone.utc)
        if now < locked_time:
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="Demasiados intentos fallidos. Cuenta bloqueada temporalmente. Intenta más tarde.",
            )

    if not user or not verify_password(form_data.password, user.password_hash):
        if user:
            user.failed_login_attempts = (user.failed_login_attempts or 0) + 1
            if user.failed_login_attempts >= 5:
                user.locked_until = now + timedelta(minutes=15)
            db.commit()
            if user.failed_login_attempts >= 5:
                raise HTTPException(
                    status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                    detail="Demasiados intentos fallidos. Cuenta bloqueada temporalmente.",
                )
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Usuario o contraseña incorrectos",
            headers={"WWW-Authenticate": "Bearer"},
        )

    # Restablecer intentos fallidos
    if user.failed_login_attempts > 0 or user.locked_until is not None:
        user.failed_login_attempts = 0
        user.locked_until = None
        db.commit()

    # VULN-09: No permitir login si el correo no ha sido verificado
    if not user.email_verified:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Debes verificar tu correo electrónico antes de iniciar sesión. Revisa tu bandeja de entrada.",
        )

    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Cuenta desactivada",
        )

    # Incluir token_version en payload (VULN-14)
    token = create_access_token({"sub": str(user.id), "tv": user.token_version})
    return {"access_token": token, "token_type": "bearer"}


# ─── PERFIL ACTUAL ─────────────────────────────────────────────
@router.get("/me", response_model=UserProfile)
def me(current_user: User = Depends(get_current_user)):
    return current_user


# ─── ACTUALIZAR PERFIL ─────────────────────────────────────────
@router.patch("/me", response_model=UserProfile)
def update_profile(
    data: UserUpdate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    updates = data.model_dump(exclude_none=True)
    if "email" in updates and updates["email"] != current_user.email:
        # Verificar duplicados
        exist = db.query(User).filter(User.email == updates["email"], User.id != current_user.id).first()
        if exist:
            raise HTTPException(status_code=400, detail="El correo ya se encuentra en uso por otra cuenta.")
        current_user.email = updates["email"]
        current_user.email_verified = False
        current_user.email_verified_at = None

        # Emitir token de verificación
        raw_token = secrets.token_urlsafe(32)
        t_hash = hash_token(raw_token)
        now = datetime.now(timezone.utc)
        db.add(EmailVerificationToken(
            user_id    = current_user.id,
            token_hash = t_hash,
            expires_at = now + timedelta(hours=24),
        ))
        send_or_log_email(
            to_email = current_user.email,
            subject  = "Verifica tu nuevo correo - AppNestecia",
            message  = f"Has actualizado tu correo. Usa este token para verificarlo: {raw_token}",
            token    = raw_token,
            purpose  = "cambio_correo",
        )

    if "nombre" in updates:
        current_user.nombre = updates["nombre"]
    if "apellido" in updates:
        current_user.apellido = updates["apellido"]

    db.commit()
    db.refresh(current_user)
    return current_user


# ─── CAMBIAR CONTRASEÑA (usuario autenticado) ──────────────────
@router.post("/change-password")
def change_password(
    data: ChangePassword,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    if not verify_password(data.current_password, current_user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="La contraseña actual es incorrecta",
        )

    current_user.password_hash = hash_password(data.new_password)
    # VULN-14: Invalidar todas las sesiones previas
    current_user.token_version = (current_user.token_version or 0) + 1
    db.commit()
    return {"message": "Contraseña actualizada correctamente"}


# ─── CERRAR TODAS LAS SESIONES ─────────────────────────────────
@router.post("/logout-all")
def logout_all(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    current_user.token_version = (current_user.token_version or 0) + 1
    db.commit()
    return {"message": "Todas las sesiones han sido revocadas exitosamente."}


# ─── OLVIDÉ MI CONTRASEÑA ──────────────────────────────────────
@router.post("/forgot-password")
def forgot_password(data: ForgotPassword, db: Session = Depends(get_db)):
    # VULN-01 & VULN-04: Respuesta unificada sin exponer reset_token
    generic_response = {
        "message": "Si el correo está registrado, recibirás instrucciones para restablecer tu contraseña."
    }

    user = db.query(User).filter(User.email == data.email).first()
    if not user:
        return generic_response

    # Invalidar tokens anteriores
    now = datetime.now(timezone.utc)
    db.query(PasswordResetToken).filter(
        PasswordResetToken.user_id == user.id,
        PasswordResetToken.used_at.is_(None)
    ).update({"used_at": now})

    raw_token = secrets.token_urlsafe(32)
    t_hash = hash_token(raw_token)
    expires = now + timedelta(minutes=30)

    reset_record = PasswordResetToken(
        user_id    = user.id,
        token_hash = t_hash,
        expires_at = expires,
    )
    db.add(reset_record)
    # También actualizar columnas históricas en users para compatibilidad
    user.reset_token = t_hash
    user.reset_token_exp = expires
    db.commit()

    send_or_log_email(
        to_email = user.email,
        subject  = "Recuperación de contraseña - AppNestecia",
        message  = f"Usa este token para restablecer tu contraseña (válido por 30 minutos): {raw_token}",
        token    = raw_token,
        purpose  = "recuperacion_contraseña",
    )

    return generic_response


# ─── RESETEAR CONTRASEÑA CON TOKEN ────────────────────────────
@router.post("/reset-password")
def reset_password(data: ResetPassword, db: Session = Depends(get_db)):
    now = datetime.now(timezone.utc)
    t_hash = hash_token(data.token)

    record = db.query(PasswordResetToken).filter(
        PasswordResetToken.token_hash == t_hash,
        PasswordResetToken.used_at.is_(None),
        PasswordResetToken.expires_at > now,
    ).first()

    # Si no coincide por tabla, revisar compatibilidad directa por si el token viejo era plain
    user = None
    if record:
        user = db.query(User).filter(User.id == record.user_id).first()
        record.used_at = now
    else:
        # Búsqueda por token plano antiguo en users
        legacy_user = db.query(User).filter(
            User.reset_token == data.token,
            User.reset_token_exp > now,
        ).first()
        if legacy_user:
            user = legacy_user

    if not user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Token inválido o expirado",
        )

    user.password_hash  = hash_password(data.new_password)
    user.reset_token     = None
    user.reset_token_exp = None
    # VULN-14: Invalidar sesiones existentes al restablecer contraseña
    user.token_version   = (user.token_version or 0) + 1
    db.commit()

    return {"message": "Contraseña restablecida correctamente"}
