import base64
from typing import List, Optional, Dict, Any
from datetime import datetime, date

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session
from sqlalchemy import func, or_

from app.core.database import get_db
from app.core.security import get_current_user
from app.core.cusum import calculate_cusum_parameters, calculate_cusum_trajectory
from app.models.user import User
from app.models.procedure import Procedure, ProcedureAttempt, ProcedureType, ProcedureItem
from app.schemas.procedure import (
    ProcedureCreate, ProcedureOut, ProcedureItemOut,
    ProcedureTypeOut, CusumOut, CusumPoint,
    MetricsSummaryOut, MetricItemOut
)

router = APIRouter(tags=["Procedimientos"])

DASHBOARD_INDICATOR_CODES = [
    "iot_directa",
    "iot_indirecta",
    "iot_nasotraqueal",
    "mascara_laringea",
    "raquidea",
    "epidural",
    "arterial_anatomica",
    "arterial_ecoguiada",
    "cvc",
]

def format_procedure_out(p: Procedure, db: Session) -> ProcedureOut:
    items_out = []
    if p.attempts:
        for att in p.attempts:
            ptype_nombre = att.procedure_type.nombre if att.procedure_type else str(att.procedure_type_id)
            ptype_code = att.procedure_type.codigo if att.procedure_type else str(att.procedure_type_id)
            items_out.append(ProcedureItemOut(
                procedure_type = ptype_code,
                nombre         = ptype_nombre,
                exito          = att.exito,
                num_intentos   = att.num_intentos,
                tecnica        = att.tecnica,
            ))
    elif p.items:
        for pi in p.items:
            items_out.append(ProcedureItemOut(
                procedure_type = "legacy",
                nombre         = pi.nombre,
                exito          = 1 if pi.realizado else 0,
                num_intentos   = p.intentos or 1,
                tecnica        = None,
            ))

    return ProcedureOut(
        id                   = p.id,
        codigo_caso          = f"PROC{p.id:03d}",
        user_id              = p.user_id,
        grupo_poblacional    = p.grupo_poblacional,
        tipo_cirugia         = p.tipo_cirugia,
        grupo_quirurgico     = p.grupo_quirurgico,
        firma_nombre         = p.firma_nombre,
        comentario_evaluador = p.comentario_evaluador,
        fecha                = p.fecha,
        legacy               = p.legacy,
        items                = items_out,
    )


def curve_parameters(procedure_type: ProcedureType):
    values = (procedure_type.p0, procedure_type.p1, procedure_type.alpha, procedure_type.beta)
    if not procedure_type.parametros_validados or any(value is None for value in values):
        return None
    return calculate_cusum_parameters(*(float(value) for value in values))


def resident_attempts(db: Session, user_id: int):
    return db.query(ProcedureAttempt).join(Procedure).filter(
        ProcedureAttempt.user_id == user_id,
        Procedure.user_id == user_id,
        Procedure.legacy.is_(False),
    )


# ─── CATÁLOGO DE TIPOS DE PROCEDIMIENTO ────────────────────────
@router.get("/procedure-types", response_model=List[ProcedureTypeOut])
def list_procedure_types(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    types = (db.query(ProcedureType)
               .filter(ProcedureType.activo == True)
               .order_by(ProcedureType.orden.asc(), ProcedureType.id.asc())
               .all())
    
    result = []
    for t in types:
        parameters = curve_parameters(t)
        result.append(ProcedureTypeOut(
            id                   = t.id,
            codigo               = t.codigo,
            nombre               = t.nombre,
            grupo_ui             = t.grupo_ui,
            orden                = t.orden,
            definicion           = t.definicion,
            criterios_exito      = t.criterios_exito,
            criterios_fallo      = t.criterios_fallo,
            p0                   = float(t.p0) if t.p0 is not None else None,
            p1                   = float(t.p1) if t.p1 is not None else None,
            alpha                = float(t.alpha) if t.alpha is not None else None,
            beta                 = float(t.beta) if t.beta is not None else None,
            s                    = parameters["s"] if parameters else None,
            h0                   = parameters["h0"] if parameters else None,
            h1                   = parameters["h1"] if parameters else None,
            parametros_validados = t.parametros_validados,
            tiene_curva          = parameters is not None,
            activo               = t.activo,
        ))
    return result


# ─── REGISTRAR PROCEDIMIENTO ───────────────────────────────────
@router.post("/procedures", response_model=ProcedureOut, status_code=status.HTTP_201_CREATED)
def create_procedure(
    data: ProcedureCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    if not data.items:
        raise HTTPException(400, "Debe registrar al menos un procedimiento realizado.")
    if not data.firma_nombre or not data.firma_nombre.strip():
        raise HTTPException(400, "El nombre del evaluador es obligatorio.")
    if not data.firma_base64:
        raise HTTPException(400, "La firma digital del evaluador es obligatoria.")

    type_codes = [item.procedure_type for item in data.items]
    if len(type_codes) != len(set(type_codes)):
        raise HTTPException(400, "No se permiten procedimientos duplicados en un mismo caso.")

    types = db.query(ProcedureType).filter(
        ProcedureType.codigo.in_(type_codes), ProcedureType.activo.is_(True)
    ).all()
    ptypes_by_code = {item.codigo: item for item in types}
    techniques = {
        "iot_directa": {"directa"},
        "iot_indirecta": {"indirecta"},
        "arterial_anatomica": {"anatomica"},
        "arterial_ecoguiada": {"ecoguiada"},
        "cvc": {"anatomica", "ecoguiada"},
    }
    for item in data.items:
        if item.procedure_type not in ptypes_by_code:
            raise HTTPException(400, "El tipo de procedimiento no existe o no está activo.")
        if item.tecnica not in techniques.get(item.procedure_type, {None}):
            raise HTTPException(400, "La técnica no corresponde al procedimiento seleccionado.")

    proc = Procedure(
        user_id              = current_user.id,
        grupo_poblacional    = data.grupo_poblacional,
        tipo_cirugia         = data.tipo_cirugia,
        grupo_quirurgico     = data.grupo_quirurgico,
        firma_nombre         = data.firma_nombre.strip() if data.firma_nombre else None,
        comentario_evaluador = data.comentario_evaluador,
        firma_base64         = data.firma_base64,
        legacy               = False,
    )
    db.add(proc)
    db.flush()  # Obtener proc.id

    proc_fecha = proc.fecha if proc.fecha is not None else datetime.utcnow()
    for item in data.items:
        ptype = ptypes_by_code[item.procedure_type]
        attempt = ProcedureAttempt(
            procedure_id      = proc.id,
            user_id           = current_user.id,
            procedure_type_id = ptype.id,
            exito             = item.exito,
            num_intentos      = item.num_intentos,
            tecnica           = item.tecnica,
            fecha             = proc_fecha,
        )
        db.add(attempt)

        # Persistencia en procedure_items para compatibilidad con vistas históricas legacy
        legacy_item = ProcedureItem(
            procedure_id = proc.id,
            nombre       = ptype.nombre,
            realizado    = bool(item.exito == 1),
        )
        db.add(legacy_item)

    db.commit()
    db.refresh(proc)

    return format_procedure_out(proc, db)


# ─── LISTAR PROCEDIMIENTOS DEL USUARIO ────────────────────────
@router.get("/procedures", response_model=List[ProcedureOut])
def list_procedures(
    procedure_type: Optional[str] = Query(None, description="Filtrar por código de tipo de procedimiento"),
    grupo_quirurgico: Optional[str] = Query(None, description="Filtrar por grupo quirúrgico"),
    evaluador: Optional[str] = Query(None, description="Búsqueda parcial en firma_nombre"),
    fecha: Optional[str] = Query(None, description="Fecha YYYY-MM-DD"),
    desde: Optional[str] = Query(None, description="Fecha inicio YYYY-MM-DD"),
    hasta: Optional[str] = Query(None, description="Fecha fin YYYY-MM-DD"),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    query = db.query(Procedure).filter(Procedure.user_id == current_user.id)

    if grupo_quirurgico:
        query = query.filter(Procedure.grupo_quirurgico == grupo_quirurgico)

    if evaluador:
        query = query.filter(Procedure.firma_nombre.icontains(evaluador.strip(), autoescape=True))

    if fecha:
        try:
            d_val = datetime.strptime(fecha, "%Y-%m-%d").date()
            query = query.filter(func.date(Procedure.fecha) == d_val)
        except ValueError:
            pass

    if desde:
        try:
            d_desde = datetime.strptime(desde, "%Y-%m-%d").date()
            query = query.filter(func.date(Procedure.fecha) >= d_desde)
        except ValueError:
            pass

    if hasta:
        try:
            d_hasta = datetime.strptime(hasta, "%Y-%m-%d").date()
            query = query.filter(func.date(Procedure.fecha) <= d_hasta)
        except ValueError:
            pass

    if procedure_type:
        ptype = db.query(ProcedureType).filter(ProcedureType.codigo == procedure_type).first()
        if ptype:
            query = query.join(ProcedureAttempt).filter(ProcedureAttempt.procedure_type_id == ptype.id)
        else:
            return []

    procs = query.order_by(Procedure.fecha.desc(), Procedure.id.desc()).all()
    return [format_procedure_out(p, db) for p in procs]


# ─── DETALLE DE PROCEDIMIENTO ──────────────────────────────────
@router.get("/procedures/{procedure_id}", response_model=ProcedureOut)
def get_procedure(
    procedure_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    proc = db.query(Procedure).filter(
        Procedure.id == procedure_id,
        Procedure.user_id == current_user.id,
    ).first()
    if not proc:
        raise HTTPException(status_code=404, detail="Procedimiento no encontrado")
    return format_procedure_out(proc, db)


# ─── CURVAS CUSUM DEL USUARIO ─────────────────────────────────
@router.get("/cusum/me", response_model=List[CusumOut])
@router.get("/procedures/cusum/data")
def get_cusum_me(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    active_types = (db.query(ProcedureType)
                      .filter(ProcedureType.activo == True)
                      .order_by(ProcedureType.orden.asc(), ProcedureType.id.asc())
                      .all())

    result = []
    for t in active_types:
        parameters = curve_parameters(t)
        if parameters is None:
            result.append(CusumOut(
                codigo     = t.codigo,
                nombre     = t.nombre,
                p0         = float(t.p0) if t.p0 is not None else None,
                p1         = float(t.p1) if t.p1 is not None else None,
                alpha      = float(t.alpha) if t.alpha is not None else None,
                beta       = float(t.beta) if t.beta is not None else None,
                s          = None,
                h0         = None,
                h1         = None,
                estado     = "sin_parametros",
                n_cruce_h0 = None,
                n_cruce_h1 = None,
                puntos     = [],
            ))
            continue

        s_val, h0_val, h1_val = (parameters[key] for key in ("s", "h0", "h1"))
        attempts = (
            resident_attempts(db, current_user.id)
            .filter(ProcedureAttempt.procedure_type_id == t.id)
            .order_by(Procedure.fecha.asc(), ProcedureAttempt.id.asc())
            .all()
        )

        exitos = [att.exito for att in attempts]
        fechas = [att.fecha for att in attempts]

        traj = calculate_cusum_trajectory(exitos, s_val, h0_val, h1_val, fechas)

        puntos_out = [
            CusumPoint(
                n     = p["n"],
                x     = p["x"],
                exito = p["exito"],
                cusum = p["cusum"],
                fecha = p["fecha"],
            )
            for p in traj["puntos"]
        ]

        result.append(CusumOut(
            codigo     = t.codigo,
            nombre     = t.nombre,
            p0         = float(t.p0) if t.p0 is not None else None,
            p1         = float(t.p1) if t.p1 is not None else None,
            alpha      = float(t.alpha) if t.alpha is not None else None,
            beta       = float(t.beta) if t.beta is not None else None,
            s          = s_val,
            h0         = h0_val,
            h1         = h1_val,
            estado     = traj["estado"],
            n_cruce_h0 = traj["n_cruce_h0"],
            n_cruce_h1 = traj["n_cruce_h1"],
            puntos     = puntos_out,
        ))

    return result


# ─── MÉTRICAS DEL DASHBOARD ───────────────────────────────────
@router.get("/procedures/metrics/me")
def get_metrics_me(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    # Tipos de catálogo para los 9 indicadores circulares
    cat_types = (db.query(ProcedureType)
                   .filter(ProcedureType.codigo.in_(DASHBOARD_INDICATOR_CODES))
                   .all())
    cat_by_code = {t.codigo: t for t in cat_types}

    # Contar intentos no legados del usuario
    attempts = resident_attempts(db, current_user.id).all()

    # Agrupar por procedure_type_id
    attempts_by_type: Dict[int, List[ProcedureAttempt]] = {}
    for att in attempts:
        attempts_by_type.setdefault(att.procedure_type_id, []).append(att)

    indicadores = []
    total_procs = 0
    total_exitos = 0

    for code in DASHBOARD_INDICATOR_CODES:
        pt = cat_by_code.get(code)
        nombre = pt.nombre if pt else code
        pt_id = pt.id if pt else None

        items = attempts_by_type.get(pt_id, []) if pt_id else []
        total = len(items)
        exitos = sum(1 for it in items if it.exito == 1)
        fallos = total - exitos
        tasa = round((exitos / total) * 100, 2) if total > 0 else None

        total_procs += total
        total_exitos += exitos

        indicadores.append({
            "codigo":     code,
            "nombre":     nombre,
            "total":      total,
            "exitos":     exitos,
            "fallos":     fallos,
            "tasa_exito": tasa,
        })

    tasa_global = round((total_exitos / total_procs) * 100, 2) if total_procs > 0 else 0.0

    # Diccionario enriquecido que satisface tanto al nuevo Flutter como al script validar_hallazgos
    return {
        "total_procedimientos": total_procs,
        "tasa_exito":           tasa_global,
        "indicadores":          indicadores,
        "intubaciones":         sum(ind["total"] for ind in indicadores if "iot" in ind["codigo"]),
        "anestesias_generales": 0,
        "bloqueos_regionales":  sum(ind["total"] for ind in indicadores if "raquidea" in ind["codigo"] or "epidural" in ind["codigo"] or "bloqueo" in ind["codigo"]),
        "anestesias_locales":   0,
    }
