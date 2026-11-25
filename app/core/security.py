import uuid
from datetime import datetime, timedelta, timezone
from passlib.context import CryptContext
import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from sqlalchemy.orm import Session
from typing import Optional

from app.core.config import settings
from app.core.database import get_db
from app.models.user import User

# ─── Hashing de contraseñas ────────────────────────────────────
pwd_context = CryptContext(schemes=["bcrypt_sha256", "bcrypt"], deprecated="auto")

def hash_password(password: str) -> str:
    return pwd_context.hash(password)

def verify_password(plain: str, hashed: str) -> bool:
    return pwd_context.verify(plain, hashed)

# ─── JWT (PyJWT) ───────────────────────────────────────────────
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/auth/login")

def create_access_token(data: dict, expires_delta: Optional[timedelta] = None) -> str:
    payload = data.copy()
    now = datetime.now(timezone.utc)
    duration = expires_delta if expires_delta is not None else timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)
    expire = now + min(duration, timedelta(minutes=60))

    payload.update({
        "exp": expire,
        "iat": now,
        "jti": uuid.uuid4().hex,
    })
    return jwt.encode(payload, settings.SECRET_KEY, algorithm="HS256")

# ─── Usuario actual ────────────────────────────────────────────
def get_current_user(
    token: str = Depends(oauth2_scheme),
    db: Session = Depends(get_db),
) -> User:
    credentials_exc = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Token inválido o expirado",
        headers={"WWW-Authenticate": "Bearer"},
    )
    try:
        payload = jwt.decode(
            token, settings.SECRET_KEY, algorithms=["HS256"],
            options={"require": ["exp", "iat", "jti", "sub", "tv"]},
        )
        sub = payload.get("sub")
        if not isinstance(sub, str) or not sub.isascii() or not sub.isdecimal():
            raise credentials_exc
        user_id = int(sub)
        if not 0 < user_id <= 2_147_483_647:
            raise credentials_exc
        if type(payload["tv"]) is not int or payload["exp"] - payload["iat"] > 3600:
            raise credentials_exc
    except (jwt.PyJWTError, ValueError, TypeError):
        # VULN-11: Atrapa ValueError y TypeError para que no genere HTTP 500
        raise credentials_exc

    user = db.query(User).filter(User.id == user_id).first()
    if user is None:
        raise credentials_exc

    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Cuenta desactivada",
        )

    # VULN-09: No permitir autenticación si el correo no está verificado
    if not user.email_verified:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Debes verificar tu correo electrónico antes de acceder.",
        )

    # VULN-14: Invalidación de sesiones si token_version no coincide
    token_version = payload.get("tv")
    if token_version != user.token_version:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Sesión revocada. Inicia sesión nuevamente.",
            headers={"WWW-Authenticate": "Bearer"},
        )

    return user

# ─── Control de roles ──────────────────────────────────────────
def require_role(*roles: str):
    def role_checker(current_user: User = Depends(get_current_user)) -> User:
        if current_user.rol not in roles:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="No tienes los permisos requeridos para esta acción.",
            )
        return current_user
    return role_checker
