from pydantic import BaseModel, Field, field_validator
from typing import Optional, List
from datetime import datetime
import base64
from io import BytesIO

from PIL import Image

VALID_POPULATION = {"Adulto", "Pediátrico"}
VALID_SURGERY_TYPES = {"Emergencia", "Urgencia", "Programada"}

# ─── Items del procedimiento ───────────────────────────────────
class ProcedureItemCreate(BaseModel):
    procedure_type: str = Field(min_length=1, max_length=50)
    exito: int = Field(strict=True, ge=0, le=1)
    num_intentos: int = Field(strict=True, ge=1, le=20)
    tecnica: Optional[str] = None


class ProcedureItemOut(BaseModel):
    procedure_type: str
    nombre:         str
    exito:          int
    num_intentos:   int
    tecnica:        Optional[str] = None

    class Config:
        from_attributes = True


# ─── Crear procedimiento ───────────────────────────────────────
class ProcedureCreate(BaseModel):
    grupo_poblacional:    str
    tipo_cirugia:         str
    grupo_quirurgico:     str
    comentario_evaluador: Optional[str] = None
    firma_nombre:         Optional[str] = Field(default=None, max_length=120)
    firma_base64:         Optional[str] = None
    items:                List[ProcedureItemCreate] = Field(default_factory=list, max_length=20)

    # Campos legados para compatibilidad hacia atrás
    intentos:             Optional[int] = None
    exitos:               Optional[int] = None

    @field_validator("grupo_poblacional")
    @classmethod
    def validate_pop(cls, v):
        if v not in VALID_POPULATION:
            raise ValueError(f"Grupo poblacional inválido. Opciones: {', '.join(VALID_POPULATION)}")
        return v

    @field_validator("tipo_cirugia")
    @classmethod
    def validate_surgery(cls, v):
        if v not in VALID_SURGERY_TYPES:
            raise ValueError(f"Tipo de cirugía inválido. Opciones: {', '.join(VALID_SURGERY_TYPES)}")
        return v

    @field_validator("comentario_evaluador")
    @classmethod
    def validate_comment(cls, v):
        if v and len(v) > 2000:
            raise ValueError("El comentario del evaluador no puede superar los 2000 caracteres.")
        return v

    @field_validator("firma_base64")
    @classmethod
    def validate_signature(cls, v):
        if not v:
            return v
        size_limit = 200 * 1024
        if len(v) > 4 * ((size_limit + 2) // 3):
            raise ValueError("La firma digital excede el máximo de 200 KB.")
        try:
            raw = base64.b64decode(v, validate=True)
            if len(raw) > size_limit:
                raise ValueError
            with Image.open(BytesIO(raw), formats=["PNG"]) as image:
                image.verify()
        except (ValueError, OSError, SyntaxError, Image.DecompressionBombError):
            raise ValueError("La firma debe ser un PNG válido de hasta 200 KB.") from None
        return v


# ─── Respuesta procedimiento ───────────────────────────────────
class ProcedureOut(BaseModel):
    id:                   int
    codigo_caso:          str
    user_id:              int
    grupo_poblacional:    str
    tipo_cirugia:         str
    grupo_quirurgico:     str
    firma_nombre:         Optional[str] = None
    comentario_evaluador: Optional[str] = None
    fecha:                datetime
    legacy:               bool = False
    items:                List[ProcedureItemOut] = []

    class Config:
        from_attributes = True


# ─── Catálogo de tipos de procedimiento ────────────────────────
class ProcedureTypeOut(BaseModel):
    id:                   int
    codigo:               str
    nombre:               str
    grupo_ui:             str
    orden:                int
    definicion:           Optional[str] = None
    criterios_exito:      Optional[str] = None
    criterios_fallo:      Optional[str] = None
    p0:                   Optional[float] = None
    p1:                   Optional[float] = None
    alpha:                Optional[float] = None
    beta:                 Optional[float] = None
    s:                    Optional[float] = None
    h0:                   Optional[float] = None
    h1:                   Optional[float] = None
    parametros_validados: bool
    tiene_curva:          bool
    activo:               bool

    class Config:
        from_attributes = True


# ─── CUSUM ─────────────────────────────────────────────────────
class CusumPoint(BaseModel):
    n:     int
    x:     int
    exito: int
    cusum: float
    fecha: Optional[str] = None

class CusumOut(BaseModel):
    codigo:     str
    nombre:     str
    p0:         Optional[float] = None
    p1:         Optional[float] = None
    alpha:      Optional[float] = None
    beta:       Optional[float] = None
    s:          Optional[float] = None
    h0:         Optional[float] = None
    h1:         Optional[float] = None
    estado:     str
    n_cruce_h0: Optional[int] = None
    n_cruce_h1: Optional[int] = None
    puntos:     List[CusumPoint] = []


# ─── Métricas del Dashboard ───────────────────────────────────
class MetricItemOut(BaseModel):
    codigo:     str
    nombre:     str
    total:      int
    exitos:     int
    fallos:     int
    tasa_exito: Optional[float] = None

class MetricsSummaryOut(BaseModel):
    total_procedimientos: int
    tasa_exito_global:    Optional[float] = None
    indicadores:          List[MetricItemOut] = []
