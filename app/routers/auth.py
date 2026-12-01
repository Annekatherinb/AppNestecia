import secrets
import hashlib
import logging
from hmac import compare_digest
from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException, status, Request, BackgroundTasks
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session
from app.core.rate_limit import limit

from app.core.config import settings
from app.core.database import get_db
from app.core.security import (hash_password, verify_password,
                                create_access_token, get_current_user)
from app.models.user import User, PasswordResetToken, EmailVerificationToken
from app.schemas.user import (UserRegister, TokenResponse,
                               UserProfile, ChangePassword,
                               ForgotPassword, ResetPassword, UserUpdate,
                               VerifyEmailRequest, ResendVerificationRequest)
from app.core.email import (send_smtp_email, build_verification_html,
                             build_password_reset_html, is_smtp_configured)

logger = logging.getLogger("appnestecia.auth")
router = APIRouter(prefix="/auth", tags=["Autenticación"])

def hash_token(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8")).hexdigest()

def send_or_log_email(to_email: str, subject: str, message: str, token: str, purpose: str, recipient_name: str = "Usuario"):
    """
    Envía email vía SMTP con plantilla HTML institucional si SMTP está configurado,
    o registra en log del servidor si no está configurado (modo desarrollo).
    """
    if purpose in ("verificacion_correo", "cambio_correo", "reenvio_verificacion"):
        html = build_verification_html(recipient_name, token)
    elif purpose == "recuperacion_contraseña":
        html = build_password_reset_html(recipient_name, token)
    else:
        html = None

    if is_smtp_configured():
        send_smtp_email(to_email, subject, message, html)
    elif settings.ENV.strip().lower() != "production":
        logger.warning("[DEV-MAIL] %s para %s: %s", purpose, to_email, token)


def issue_verification(db: Session, user_id: int) -> str:
    now = datetime.now(timezone.utc)
    existing = db.query(EmailVerificationToken).filter_by(user_id=user_id)
    recent_hashes = {
        token_hash for (token_hash,) in existing.with_entities(EmailVerificationToken.token_hash)
        .filter(EmailVerificationToken.expires_at > now)
    }
    existing.filter_by(used_at=None).update({"used_at": now})
    code = f"{secrets.randbelow(1_000_000):06d}"
    while hash_token(code) in recent_hashes:
        code = f"{secrets.randbelow(1_000_000):06d}"
    db.add(EmailVerificationToken(
        user_id=user_id, token_hash=hash_token(code),
        expires_at=now + timedelta(minutes=15),
    ))
    return code


def deliver_verification(background: BackgroundTasks, user: User, code: str) -> None:
    background.add_task(
        send_or_log_email, user.email, "Tu código de verificación de AppNestecia",
        f"Tu código de verificación es: {code}. Es válido por 15 minutos. Si no fuiste tú, ignora este mensaje.",
        code, "verificacion_correo", user.nombre,
    )


def check_email_domain(email: str) -> None:
    allowed = settings.allowed_domains_list
    if allowed and email.rsplit("@", 1)[-1].lower() not in allowed:
        raise HTTPException(400, "El dominio del correo no está permitido.")


@router.post("/register", status_code=status.HTTP_201_CREATED)
def register(data: UserRegister, background: BackgroundTasks, db: Session = Depends(get_db)):
    check_email_domain(data.email)
    response = {"message": "Introduce el código de verificación de tu correo."}
    password_hash = hash_password(data.password)
    existing = db.query(User.id).filter(
        (User.username == data.username) | (User.email == data.email)
    ).first()
    if existing:
        return response

    user = User(
        username=data.username, email=data.email, password_hash=password_hash,
        nombre=data.nombre, apellido=data.apellido, codigo=data.codigo or None,
        especializacion=data.especializacion or "Anestesiología",
        semestre=data.semestre or 1, fecha_ingreso=data.fecha_ingreso,
        rol="estudiante", is_active=False, email_verified=False,
    )
    try:
        db.add(user)
        db.flush()
        code = issue_verification(db, user.id)
        db.commit()
    except IntegrityError:
        db.rollback()
        duplicate = db.query(User.id).filter(
            (User.username == data.username) | (User.email == data.email)
        ).first()
        if duplicate:
            return response
        raise
    deliver_verification(background, user, code)
    return response


@router.post("/verify-email")
def verify_email(data: VerifyEmailRequest, request: Request, db: Session = Depends(get_db)):
    limit("verify-ip", request.client.host, ((100, 3600),))
    now = datetime.now(timezone.utc)
    invalid = HTTPException(400, "Código inválido o vencido")
    user = db.query(User).filter_by(email=data.email).with_for_update().first()
    if user is None or user.email_verified:
        raise invalid
    record = db.query(EmailVerificationToken).filter(
        EmailVerificationToken.user_id == user.id,
        EmailVerificationToken.used_at.is_(None),
        EmailVerificationToken.expires_at > now,
    ).order_by(EmailVerificationToken.id.desc()).with_for_update().first()
    if record is None:
        raise invalid
    if not (len(data.code) == 6 and data.code.isascii() and data.code.isdecimal()
            and compare_digest(record.token_hash, hash_token(data.code))):
        record.failed_attempts += 1
        if record.failed_attempts >= 5:
            record.used_at = now
        db.commit()
        raise invalid
    record.used_at = now
    user.email_verified = True
    user.email_verified_at = now
    user.is_active = True
    db.commit()
    return {"message": "Correo verificado. Ya puedes iniciar sesión."}


@router.post("/resend-verification")
def resend_verification(
    data: ResendVerificationRequest, request: Request, background: BackgroundTasks,
    db: Session = Depends(get_db),
):
    windows = ((1, 60), (5, 3600))
    limit("resend-ip", request.client.host, windows)
    limit("resend-email", data.email.casefold(), windows)
    user = db.query(User).filter_by(email=data.email).with_for_update().first()
    if user is not None and not user.email_verified:
        code = issue_verification(db, user.id)
        db.commit()
        deliver_verification(background, user, code)
    return {"message": "Si la cuenta requiere verificación, recibirás un nuevo código."}


# ─── LOGIN ─────────────────────────────────────────────────────
@router.post("/login", response_model=TokenResponse)
def login(
    request: Request,
    form_data: OAuth2PasswordRequestForm = Depends(),
    db: Session = Depends(get_db),
):
    limit("login-ip", request.client.host, ((29, 60),))
    user = db.query(User).filter(User.username == form_data.username).with_for_update().first()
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
                user.locked_until = now + timedelta(minutes=min(60, 2 ** min(user.failed_login_attempts - 5, 6)))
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
    background: BackgroundTasks,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    db.refresh(current_user, with_for_update=True)
    updates = data.model_dump(exclude_none=True)
    code = None
    if "email" in updates and updates["email"] != current_user.email:
        # Verificar duplicados
        exist = db.query(User).filter(User.email == updates["email"], User.id != current_user.id).first()
        if exist:
            raise HTTPException(status_code=400, detail="El correo ya se encuentra en uso por otra cuenta.")
        current_user.email = updates["email"]
        current_user.email_verified = False
        current_user.email_verified_at = None

        check_email_domain(current_user.email)
        current_user.token_version += 1
        code = issue_verification(db, current_user.id)

    if "nombre" in updates:
        current_user.nombre = updates["nombre"]
    if "apellido" in updates:
        current_user.apellido = updates["apellido"]

    db.commit()
    db.refresh(current_user)
    if code is not None:
        deliver_verification(background, current_user, code)
    return current_user


# ─── CAMBIAR CONTRASEÑA (usuario autenticado) ──────────────────
@router.post("/change-password")
def change_password(
    data: ChangePassword,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    db.refresh(current_user, with_for_update=True)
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
    db.refresh(current_user, with_for_update=True)
    current_user.token_version += 1
    db.commit()
    return {"message": "Todas las sesiones han sido revocadas exitosamente."}


# ─── OLVIDÉ MI CONTRASEÑA ──────────────────────────────────────
@router.post("/forgot-password")
def forgot_password(data: ForgotPassword, background: BackgroundTasks, db: Session = Depends(get_db)):
    # VULN-01 & VULN-04: Respuesta unificada sin exponer reset_token
    generic_response = {
        "message": "Si el correo está registrado, recibirás instrucciones para restablecer tu contraseña."
    }

    user = db.query(User).filter(User.email == data.email).with_for_update().first()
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
    db.commit()
    background.add_task(
        send_or_log_email, user.email, "Recuperación de contraseña - AppNestecia",
        f"Usa este token para restablecer tu contraseña (válido por 30 minutos): {raw_token}",
        raw_token, "recuperacion_contraseña", user.nombre,
    )

    return generic_response


# ─── RESETEAR CONTRASEÑA CON TOKEN ────────────────────────────
@router.post("/reset-password")
def reset_password(data: ResetPassword, db: Session = Depends(get_db)):
    now = datetime.now(timezone.utc)
    t_hash = hash_token(data.token)

    matches = db.query(PasswordResetToken).filter(
        PasswordResetToken.token_hash == t_hash,
        PasswordResetToken.used_at.is_(None),
        PasswordResetToken.expires_at > now,
    )
    user_id = matches.with_entities(PasswordResetToken.user_id).scalar()
    invalid = HTTPException(400, "Token inválido o expirado")
    if user_id is None:
        raise invalid
    user = db.query(User).filter_by(id=user_id).with_for_update().first()
    record = matches.with_for_update().first()
    if user is None or record is None:
        raise invalid

    record.used_at = now
    user.password_hash = hash_password(data.new_password)
    user.reset_token = None
    user.reset_token_exp = None
    user.token_version += 1
    user.failed_login_attempts = 0
    user.locked_until = None
    db.commit()
    return {"message": "Contraseña restablecida correctamente"}
