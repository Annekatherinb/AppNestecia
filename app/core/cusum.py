import math
from typing import List, Dict, Any, Optional

def calculate_cusum_parameters(p0: float, p1: float, alpha: float = 0.1, beta: float = 0.1) -> Optional[Dict[str, float]]:
    """
    Calcula los parámetros analíticos de la curva CUSUM a partir de las probabilidades de fallo.
    p0: Probabilidad tolerable de fallo aceptable
    p1: Probabilidad de fallo inaceptable
    alpha: Error tipo I
    beta: Error tipo II
    """
    if p0 is None or p1 is None or p0 <= 0 or p1 >= 1 or p0 >= p1:
        return None
    if alpha <= 0 or alpha >= 1 or beta <= 0 or beta >= 1:
        return None

    p_logit = math.log(p1 / p0)
    q_logit = math.log((1 - p0) / (1 - p1))
    s = q_logit / (p_logit + q_logit)
    a = math.log((1 - beta) / alpha)
    b = math.log((1 - alpha) / beta)
    h1 = a / (p_logit + q_logit)
    h0 = -b / (p_logit + q_logit)

    return {
        "p_logit": round(p_logit, 6),
        "q_logit": round(q_logit, 6),
        "s": round(s, 6),
        "h0": round(h0, 6),
        "h1": round(h1, 6),
    }

def calculate_cusum_trajectory(
    exitos: List[int],
    s: float,
    h0: float,
    h1: float,
    fechas: Optional[List[Any]] = None,
) -> Dict[str, Any]:
    """
    Calcula la trayectoria CUSUM a partir de observaciones individuales (1 = éxito, 0 = fallo).
    Fórmula:
      X_i = 1 - exito_i (X=1 fallo, X=0 éxito)
      CUSUM_0 = 0
      CUSUM_i = CUSUM_{i-1} + (X_i - s)
    """
    puntos = []
    current_cusum = 0.0
    n_cruce_h0 = None
    n_cruce_h1 = None

    for i, exito in enumerate(exitos, start=1):
        x_i = 1 - exito
        current_cusum = current_cusum + (x_i - s)
        val_rounded = round(current_cusum, 6)

        if n_cruce_h0 is None and current_cusum <= h0:
            n_cruce_h0 = i
        if n_cruce_h1 is None and current_cusum >= h1:
            n_cruce_h1 = i

        fecha_val = fechas[i - 1] if fechas and len(fechas) >= i else None
        puntos.append({
            "n": i,
            "x": x_i,
            "exito": exito,
            "cusum": val_rounded,
            "fecha": fecha_val.isoformat() if hasattr(fecha_val, "isoformat") else str(fecha_val) if fecha_val else None,
        })

    # Estado final según el último punto
    if not puntos:
        estado = "en_formacion"
    else:
        last_val = puntos[-1]["cusum"]
        if last_val <= h0:
            estado = "competente"
        elif last_val >= h1:
            estado = "alerta"
        else:
            estado = "en_formacion"

    return {
        "estado": estado,
        "n_cruce_h0": n_cruce_h0,
        "n_cruce_h1": n_cruce_h1,
        "puntos": puntos,
    }
