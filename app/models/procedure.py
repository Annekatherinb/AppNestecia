from sqlalchemy import (Column, Integer, String, Boolean, DateTime,
                        Enum, Text, ForeignKey, SmallInteger, DECIMAL)
from sqlalchemy.sql import func
from sqlalchemy.orm import relationship
from app.core.database import Base


class ProcedureType(Base):
    __tablename__ = "procedure_types"

    id                   = Column(Integer, primary_key=True, autoincrement=True)
    codigo               = Column(String(50), unique=True, nullable=False)
    nombre               = Column(String(120), nullable=False)
    grupo_ui             = Column(String(80), nullable=False)
    orden                = Column(Integer, default=0)
    definicion           = Column(Text, nullable=True)
    criterios_exito      = Column(Text, nullable=True)
    criterios_fallo      = Column(Text, nullable=True)
    p0                   = Column(DECIMAL(6, 4), nullable=True)
    p1                   = Column(DECIMAL(6, 4), nullable=True)
    alpha                = Column(DECIMAL(6, 4), nullable=True)
    beta                 = Column(DECIMAL(6, 4), nullable=True)
    p_logit              = Column(DECIMAL(12, 6), nullable=True)
    q_logit              = Column(DECIMAL(12, 6), nullable=True)
    s                    = Column(DECIMAL(12, 6), nullable=True)
    h0                   = Column(DECIMAL(12, 6), nullable=True)
    h1                   = Column(DECIMAL(12, 6), nullable=True)
    parametros_validados = Column(Boolean, default=False, nullable=False)
    activo               = Column(Boolean, default=True, nullable=False)
    created_at           = Column(DateTime, server_default=func.now())
    updated_at           = Column(DateTime, server_default=func.now(), onupdate=func.now())

    attempts             = relationship("ProcedureAttempt", back_populates="procedure_type")


class Procedure(Base):
    __tablename__ = "procedures"

    id                   = Column(Integer, primary_key=True, autoincrement=True)
    user_id              = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    grupo_poblacional    = Column(Enum("Adulto", "Pediátrico"), nullable=False)
    tipo_cirugia         = Column(Enum("Emergencia", "Urgencia", "Programada"), nullable=False)
    grupo_quirurgico     = Column(String(100), nullable=False)
    intentos             = Column(SmallInteger, nullable=True)  # Obsoleto para nuevos casos
    exitos               = Column(SmallInteger, nullable=True)  # Obsoleto para nuevos casos
    comentario_evaluador = Column(Text, nullable=True)
    firma_nombre         = Column(String(120), nullable=True)
    firma_base64         = Column(Text, nullable=True)
    legacy               = Column(Boolean, default=False, nullable=False)
    fecha                = Column(DateTime, server_default=func.now())
    created_at           = Column(DateTime, server_default=func.now())
    updated_at           = Column(DateTime, server_default=func.now(), onupdate=func.now())

    attempts             = relationship("ProcedureAttempt", back_populates="procedure", cascade="all, delete-orphan")
    items                = relationship("ProcedureItem", back_populates="procedure", cascade="all, delete-orphan")


class ProcedureAttempt(Base):
    __tablename__ = "procedure_attempts"

    id                = Column(Integer, primary_key=True, autoincrement=True)
    procedure_id      = Column(Integer, ForeignKey("procedures.id", ondelete="CASCADE"), nullable=False)
    user_id           = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    procedure_type_id = Column(Integer, ForeignKey("procedure_types.id"), nullable=False)
    exito             = Column(SmallInteger, nullable=False)  # 1 = exito, 0 = fallo
    num_intentos      = Column(SmallInteger, default=1, nullable=False)  # 1 a 20
    tecnica           = Column(String(20), nullable=True)  # directa/indirecta, anatomica/ecoguiada
    fecha             = Column(DateTime, nullable=False)
    created_at        = Column(DateTime, server_default=func.now())

    procedure         = relationship("Procedure", back_populates="attempts")
    procedure_type    = relationship("ProcedureType", back_populates="attempts")


class ProcedureItem(Base):
    __tablename__ = "procedure_items"

    id           = Column(Integer, primary_key=True, autoincrement=True)
    procedure_id = Column(Integer, ForeignKey("procedures.id", ondelete="CASCADE"), nullable=False)
    nombre       = Column(String(100), nullable=False)
    realizado    = Column(Boolean, nullable=False)

    procedure    = relationship("Procedure", back_populates="items")


class CusumRecord(Base):
    __tablename__ = "cusum_records"

    id                 = Column(Integer, primary_key=True, autoincrement=True)
    user_id            = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    procedure_id       = Column(Integer, ForeignKey("procedures.id", ondelete="CASCADE"), nullable=False)
    tipo_procedimiento = Column(String(50), default="orotraqueal")
    cusum_value        = Column(DECIMAL(10, 4), default=0)
    alerta             = Column(Boolean, default=False)
    umbral             = Column(DECIMAL(10, 4), default=5.0)
    fecha              = Column(DateTime, server_default=func.now())


class UserMetrics(Base):
    __tablename__ = "user_metrics"

    id                   = Column(Integer, primary_key=True, autoincrement=True)
    user_id              = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), unique=True)
    total_procedimientos = Column(Integer, default=0)
    tasa_exito           = Column(DECIMAL(5, 2), default=0.00)
    intubaciones         = Column(Integer, default=0)
    anestesias_generales = Column(Integer, default=0)
    bloqueos_regionales  = Column(Integer, default=0)
    anestesias_locales   = Column(Integer, default=0)
    updated_at           = Column(DateTime, server_default=func.now(), onupdate=func.now())
