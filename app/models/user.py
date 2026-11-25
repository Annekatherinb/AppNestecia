from sqlalchemy import Column, Integer, String, Boolean, Date, DateTime, Enum, SmallInteger, ForeignKey
from sqlalchemy.sql import func
from sqlalchemy.orm import relationship
from app.core.database import Base

class User(Base):
    __tablename__ = "users"

    id                    = Column(Integer, primary_key=True, autoincrement=True)
    username              = Column(String(60), unique=True, nullable=False)
    email                 = Column(String(120), unique=True, nullable=False)
    password_hash         = Column(String(255), nullable=False)
    nombre                = Column(String(80), nullable=False)
    apellido              = Column(String(80), nullable=False)
    codigo                = Column(String(20), nullable=True)
    especializacion       = Column(String(100), default="Anestesiología")
    semestre              = Column(SmallInteger, default=1)
    fecha_ingreso         = Column(Date, nullable=True)
    rol                   = Column(Enum("estudiante", "docente", "admin"), default="estudiante")
    is_active             = Column(Boolean, default=True)
    email_verified        = Column(Boolean, default=False, nullable=False)
    email_verified_at     = Column(DateTime, nullable=True)
    token_version         = Column(Integer, default=0, nullable=False)
    failed_login_attempts = Column(Integer, default=0, nullable=False)
    locked_until          = Column(DateTime, nullable=True)
    reset_token           = Column(String(255), nullable=True)
    reset_token_exp       = Column(DateTime, nullable=True)
    created_at            = Column(DateTime, server_default=func.now())
    updated_at            = Column(DateTime, server_default=func.now(), onupdate=func.now())

    # Relaciones
    reset_tokens          = relationship("PasswordResetToken", back_populates="user", cascade="all, delete-orphan")
    verification_tokens   = relationship("EmailVerificationToken", back_populates="user", cascade="all, delete-orphan")


class PasswordResetToken(Base):
    __tablename__ = "password_reset_tokens"

    id         = Column(Integer, primary_key=True, autoincrement=True)
    user_id    = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    token_hash = Column(String(255), nullable=False)
    expires_at = Column(DateTime, nullable=False)
    used_at    = Column(DateTime, nullable=True)
    created_at = Column(DateTime, server_default=func.now())

    user       = relationship("User", back_populates="reset_tokens")


class EmailVerificationToken(Base):
    __tablename__ = "email_verification_tokens"

    id         = Column(Integer, primary_key=True, autoincrement=True)
    user_id    = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    token_hash = Column(String(255), nullable=False)
    expires_at = Column(DateTime, nullable=False)
    used_at    = Column(DateTime, nullable=True)
    created_at = Column(DateTime, server_default=func.now())

    failed_attempts = Column(Integer, default=0, server_default="0", nullable=False)

    user       = relationship("User", back_populates="verification_tokens")
