import pytest
import math
from app.core.cusum import calculate_cusum_parameters, calculate_cusum_trajectory

def test_cusum_parameters_iot_directa():
    params = calculate_cusum_parameters(0.05, 0.10, 0.10, 0.10)
    assert params is not None
    assert abs(params["p_logit"] - 0.693147) < 1e-5
    assert abs(params["q_logit"] - 0.054067) < 1e-5
    assert abs(params["s"] - 0.072358) < 1e-5
    assert abs(params["h1"] - 2.940554) < 1e-5
    assert abs(params["h0"] - (-2.940554)) < 1e-5

def test_cusum_vector_1():
    """
    Vector 1 oficial:
    iot_directa (p0=0.05, p1=0.10, alpha=beta=0.10)
    Resultados: Éxito, Éxito, Fallo, Éxito, Éxito, Éxito, Fallo, Éxito, Éxito, Éxito, Éxito, Éxito
    exito = [1, 1, 0, 1, 1, 1, 0, 1, 1, 1, 1, 1]
    Valores esperados:
    -0.072358, -0.144717, +0.782925, +0.710566, +0.638208, +0.565850,
    +1.493491, +1.421133, +1.348775, +1.276416, +1.204058, +1.131699
    """
    params = calculate_cusum_parameters(0.05, 0.10, 0.10, 0.10)
    seq = [1, 1, 0, 1, 1, 1, 0, 1, 1, 1, 1, 1]
    res = calculate_cusum_trajectory(seq, params["s"], params["h0"], params["h1"])

    expected = [
        -0.072358, -0.144717, 0.782925, 0.710566, 0.638208, 0.565850,
        1.493491, 1.421133, 1.348775, 1.276416, 1.204058, 1.131699
    ]

    actual = [p["cusum"] for p in res["puntos"]]
    assert len(actual) == len(expected)
    for a, e in zip(actual, expected):
        assert abs(a - e) < 1e-4

    assert res["estado"] == "en_formacion"
    assert res["n_cruce_h0"] is None
    assert res["n_cruce_h1"] is None

def test_cusum_vector_2():
    """
    Vector 2 oficial:
    iot_directa: Éxito, Fallo, Fallo, Éxito, Éxito, Fallo, Fallo, Éxito, Éxito, Éxito, Éxito, Éxito, Fallo
    exito = [1, 0, 0, 1, 1, 0, 0, 1, 1, 1, 1, 1, 0]
    Valores esperados:
    -0.072358, +0.855283, +1.782925, +1.710566, +1.638208, +2.565850, +3.493491,
    +3.421133, +3.348775, +3.276416, +3.204058, +3.131699, +4.059341
    H1 se cruza por primera vez en n = 7 -> estado = alerta, n_cruce_h1 = 7
    """
    params = calculate_cusum_parameters(0.05, 0.10, 0.10, 0.10)
    seq = [1, 0, 0, 1, 1, 0, 0, 1, 1, 1, 1, 1, 0]
    res = calculate_cusum_trajectory(seq, params["s"], params["h0"], params["h1"])

    expected = [
        -0.072358, 0.855283, 1.782925, 1.710566, 1.638208, 2.565850, 3.493491,
        3.421133, 3.348775, 3.276416, 3.204058, 3.131699, 4.059341
    ]

    actual = [p["cusum"] for p in res["puntos"]]
    assert len(actual) == len(expected)
    for a, e in zip(actual, expected):
        assert abs(a - e) < 1e-4

    assert res["n_cruce_h1"] == 7
    assert res["estado"] == "alerta"

def test_cusum_epidural():
    """
    Catéter epidural: p0=0.10, p1=0.30, alpha=beta=0.10
    s = 0.186169, H0 = -1.627662, H1 = 1.627662
    """
    params = calculate_cusum_parameters(0.10, 0.30, 0.10, 0.10)
    assert abs(params["s"] - 0.186169) < 1e-5
    assert abs(params["h1"] - 1.627662) < 1e-5
    assert abs(params["h0"] - (-1.627662)) < 1e-5

def test_cusum_empty_trajectory():
    params = calculate_cusum_parameters(0.05, 0.10, 0.10, 0.10)
    res = calculate_cusum_trajectory([], params["s"], params["h0"], params["h1"])
    assert res["puntos"] == []
    assert res["estado"] == "en_formacion"
    assert res["n_cruce_h0"] is None
    assert res["n_cruce_h1"] is None

def test_cusum_single_point():
    params = calculate_cusum_parameters(0.05, 0.10, 0.10, 0.10)
    res = calculate_cusum_trajectory([1], params["s"], params["h0"], params["h1"])
    assert len(res["puntos"]) == 1
    assert abs(res["puntos"][0]["cusum"] - (-0.072358)) < 1e-5
    assert res["estado"] == "en_formacion"

def test_invalid_parameters_cvc():
    """
    cvc tiene p0=0.5 y p1=0.15 (p0 >= p1), debe ser rechazado analíticamente.
    """
    params = calculate_cusum_parameters(0.5, 0.15, 0.10, 0.10)
    assert params is None

def test_competente_state():
    """
    Una serie continuada de éxitos debe cruzar H0 y marcar estado competente.
    """
    params = calculate_cusum_parameters(0.05, 0.10, 0.10, 0.10)
    # H0 = -2.940554. Cada éxito resta s = 0.072358.
    # 41 éxitos = 41 * -0.072358 = -2.966678 <= H0
    seq = [1] * 42
    res = calculate_cusum_trajectory(seq, params["s"], params["h0"], params["h1"])
    assert res["estado"] == "competente"
    assert res["n_cruce_h0"] is not None
    assert res["n_cruce_h0"] == 41
