import re
from pydantic import BaseModel, EmailStr, Field, field_validator
from typing import Optional
from datetime import date

COMMON_PASSWORDS = {
    "123456", "password", "12345678", "qwerty", "123456789",
    "12345", "1234", "111111", "1234567", "dragon",
    "admin", "administrator", "password123", "contraseña",
    "javeriana", "javerianacali", "anestesia", "appnestecia",
}

def validate_password_complexity(v: str) -> str:
    if len(v) < 12:
        raise ValueError("La contraseña debe tener al menos 12 caracteres.")
    if v.lower() in COMMON_PASSWORDS:
        raise ValueError("La contraseña elegida es demasiado común o predecible.")
    if not re.search(r"[A-Z]", v):
        raise ValueError("La contraseña debe contener al menos una letra mayúscula.")
    if not re.search(r"[a-z]", v):
        raise ValueError("La contraseña debe contener al menos una letra minúscula.")
    if not re.search(r"\d", v):
        raise ValueError("La contraseña debe contener al menos un número.")
    return v


# ─── Registro ──────────────────────────────────────────────────
class UserRegister(BaseModel):
    username:        str = Field(min_length=1, max_length=60)
    email:           EmailStr
    password:        str
    nombre:          str = Field(min_length=1, max_length=80)
    apellido:        str = Field(min_length=1, max_length=80)
    codigo:          Optional[str] = Field(default=None, max_length=20)
    especializacion: Optional[str] = "Anestesiología"
    semestre:        Optional[int] = 1
    fecha_ingreso:   Optional[date] = None

    @field_validator("password")
    @classmethod
    def password_strength(cls, v):
        return validate_password_complexity(v)


# ─── Login ─────────────────────────────────────────────────────
class UserLogin(BaseModel):
    username: str
    password: str


# ─── Respuesta token ───────────────────────────────────────────
class TokenResponse(BaseModel):
    access_token: str
    token_type:   str = "bearer"


# ─── Perfil público ────────────────────────────────────────────
class UserProfile(BaseModel):
    id:              int
    username:        str
    email:           str
    nombre:          str
    apellido:        str
    codigo:          Optional[str] = None
    especializacion: Optional[str] = "Anestesiología"
    semestre:        Optional[int] = 1
    fecha_ingreso:   Optional[date] = None
    rol:             str
    email_verified:  bool = False

    class Config:
        from_attributes = True


# ─── Cambiar contraseña (autenticado) ──────────────────────────
class ChangePassword(BaseModel):
    current_password: str
    new_password:     str

    @field_validator("new_password")
    @classmethod
    def password_strength(cls, v):
        return validate_password_complexity(v)


# ─── Solicitar reset (olvidé contraseña) ───────────────────────
class ForgotPassword(BaseModel):
    email: EmailStr


# ─── Resetear con token ────────────────────────────────────────
class ResetPassword(BaseModel):
    token:        str
    new_password: str

    @field_validator("new_password")
    @classmethod
    def password_strength(cls, v):
        return validate_password_complexity(v)


# ─── Verificación de correo ────────────────────────────────────
class VerifyEmailRequest(BaseModel):
    email: EmailStr
    code: str = Field(max_length=64)


class ResendVerificationRequest(BaseModel):
    email: EmailStr


# ─── Actualizar perfil ─────────────────────────────────────────
class UserUpdate(BaseModel):
    nombre:   Optional[str] = None
    apellido: Optional[str] = None
    email:    Optional[EmailStr] = None
