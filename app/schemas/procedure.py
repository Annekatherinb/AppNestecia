from pydantic import BaseModel, field_validator
from typing import Optional, List
from datetime import datetime
import base64

VALID_POPULATION = {"Adulto", "Pediátrico"}
VALID_SURGERY_TYPES = {"Emergencia", "Urgencia", "Programada"}

# ─── Items del procedimiento ───────────────────────────────────
class ProcedureItemCreate(BaseModel):
    procedure_type: str
    exito:          int          # 1 = éxito, 0 = fallo
    num_intentos:   int = 1      # 1 a 20
    tecnica:        Optional[str] = None

    @field_validator("exito")
    @classmethod
    def validate_exito(cls, v):
        if v not in (0, 1):
            raise ValueError("El resultado 'exito' debe ser 1 (éxito) o 0 (fallo).")
        return v

    @field_validator("num_intentos")
    @classmethod
    def validate_num_intentos(cls, v):
        if v < 1 or v > 20:
            raise ValueError("El número de intentos debe estar entre 1 y 20.")
        return v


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
    firma_nombre:         Optional[str] = None
    firma_base64:         Optional[str] = None
    items:                List[ProcedureItemCreate] = []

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
        if len(v) > 300_000:  # ~200 KB binario
            raise ValueError("La firma digital excede el tamaño máximo permitido (~200 KB).")
        try:
            # Validar que sea base64 decodificable
            raw = base64.b64decode(v)
            # Validar cabecera PNG opcional si es imagen
            if len(raw) > 8 and raw[:8] != b"\x89PNG\r\n\x1a\n" and not raw.startswith(b"GIF") and not raw.startswith(b"\xff\xd8"):
                # Si no es un header típico de imagen, permitirlo si decodificó válidamente a bytes
                pass
        except Exception:
            raise ValueError("El campo firma_base64 debe ser una cadena base64 válida.")
        return v

    @field_validator("exitos")
    @classmethod
    def validate_legacy_exitos(cls, v, values):
        if v is not None:
            if v < 0:
                raise ValueError("Los éxitos no pueden ser negativos.")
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
