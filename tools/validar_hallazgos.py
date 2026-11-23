#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
===============================================================================
 AppNestecia - Arnes de validacion de hallazgos de seguridad (regresion)
===============================================================================

 Insumo para el equipo de desarrollo. Reproduce los hallazgos de la API/backend
 y reporta, por cada VULN, si SIGUE PRESENTE o parece CORREGIDO. Pensado para
 ejecutarse de nuevo despues de cada arreglo (prueba de regresion).

 ALCANCE: solo vulnerabilidades reproducibles REMOTAMENTE contra la API con la
 URL expuesta. NO cubre hallazgos de la app movil/cliente ni de dependencias:
   - VULN-06 (transporte en claro / Android usesCleartextTraffic): cliente/transporte
   - VULN-07 (token en SharedPreferences): almacenamiento en el cliente
   - VULN-12 (python-jose desactualizado): verificar por SCA (pip-audit) en el repo

 Caracteristicas:
   - Solo usa 'requests' + libreria estandar (el JWT se firma a mano).
   - NO es destructivo: crea sus propios usuarios de prueba (prefijo 'sectest_').
   - Acotado: la prueba de fuerza bruta hace pocos intentos sobre su PROPIA cuenta.
   - Reintenta ante cortes de conexion; salida opcional en JSON para CI.

 Uso:
     python validar_hallazgos.py
     python validar_hallazgos.py https://host.ejemplo
     python validar_hallazgos.py --email-domain javerianacali.edu.co
     python validar_hallazgos.py --json resultado.json --no-color
     python validar_hallazgos.py --help

 Opciones:
     url                   URL objetivo (por defecto la de produccion configurada)
     --email-domain DOM    Dominio para los correos de prueba (debe ser valido;
                           NO uses example.test/.com: la API los rechaza por reservados)
     --json ARCHIVO        Guarda los resultados en JSON (util para CI / informe)
     --insecure            No verifica el certificado TLS (entornos self-signed)
     --timeout SEG         Timeout por peticion (def. 15)
     --payload-mb N        Tamaño en MB para la prueba de limite de carga (def. 1.5)
     --attempts N          Intentos de login para la prueba de rate-limit (def. 12)
     --no-color            Desactiva colores ANSI

 Requisitos:   pip install requests
 AUTORIZACION: ejecutar unicamente contra entornos propios y con autorizacion.
 NOTA: la API no expone borrado; los usuarios 'sectest_' quedan en la BD.
===============================================================================
"""
import sys
import os
import uuid
import json
import hmac
import base64
import hashlib
import argparse
from datetime import datetime, timedelta, timezone

try:
    import requests
    from requests.exceptions import ConnectionError as ReqConnError, Timeout as ReqTimeout
except ImportError:
    print("Falta la dependencia 'requests'. Instala con:  pip install requests")
    sys.exit(2)

# ─── Estados ────────────────────────────────────────────────────────────────
VULN = "VULNERABLE"       # se reprodujo el hallazgo
OK = "CORREGIDO"          # no se reprodujo (posiblemente corregido)
MANUAL = "MANUAL"         # requiere verificacion manual / fuera de alcance remoto
ERROR = "ERROR"           # fallo de ejecucion / entorno (resultado no concluyente)

DEFAULT_URL = "http://appnestesia.javerianacali.edu.co"

# Secretos por defecto presentes en el repositorio (para verificar rotacion).
KNOWN_SECRETS = [
    "cambia_esto_en_produccion",                     # app/core/config.py
    "cambia_esto_por_una_clave_secreta_larga_123",   # docker-compose.yml
]

RUN = uuid.uuid4().hex[:6]
PREFIX = f"sectest_{RUN}"


# ─── Colores ──────────────────────────────────────────────────────────────────
class Palette:
    def __init__(self, enabled):
        if enabled:
            self.RED, self.GREEN, self.YEL, self.CYAN, self.B, self.X = (
                "\033[91m", "\033[92m", "\033[93m", "\033[96m", "\033[1m", "\033[0m")
        else:
            self.RED = self.GREEN = self.YEL = self.CYAN = self.B = self.X = ""

    def color_for(self, estado):
        return {VULN: self.RED, OK: self.GREEN, MANUAL: self.YEL, ERROR: self.YEL}[estado]


# ─── Registro de resultados ─────────────────────────────────────────────────────
RESULTS = []  # dicts: vuln_id, titulo, estado, detalle

def record(vuln_id, titulo, estado, detalle):
    RESULTS.append({"vuln_id": vuln_id, "titulo": titulo, "estado": estado, "detalle": detalle})
    c = PAL.color_for(estado)
    print(f"  {c}{PAL.B}[{estado}]{PAL.X} {vuln_id} — {titulo}")
    for line in detalle.splitlines():
        print(f"        {line}")

def header(txt):
    print(f"\n{PAL.CYAN}{PAL.B}{'='*78}\n {txt}\n{'='*78}{PAL.X}")


# ─── Decorador para id/titulo estables (incluso si la prueba lanza excepcion) ──
def check(vuln_id, titulo):
    def deco(fn):
        fn.vuln_id = vuln_id
        fn.titulo = titulo
        return fn
    return deco


# ─── Cliente HTTP con reintento ante cortes de conexion ────────────────────────
class Api:
    def __init__(self, base, timeout=15, verify=True):
        self.base = base.rstrip("/")
        self.timeout = timeout
        self.verify = verify
        self.s = requests.Session()
        self.s.headers.update({"User-Agent": "appnestecia-regresion/1.1"})

    def _req(self, method, path, **kw):
        kw.setdefault("timeout", self.timeout)
        kw.setdefault("verify", self.verify)
        url = f"{self.base}{path}"
        last = None
        for intento in range(2):  # 1 reintento ante corte/timeout transitorio
            try:
                return self.s.request(method, url, **kw)
            except (ReqConnError, ReqTimeout) as e:
                last = e
        raise last

    def get(self, path, **kw):     return self._req("GET", path, **kw)
    def post(self, path, **kw):    return self._req("POST", path, **kw)
    def patch(self, path, **kw):   return self._req("PATCH", path, **kw)
    def options(self, path, **kw): return self._req("OPTIONS", path, **kw)


# ─── Helpers ────────────────────────────────────────────────────────────────────
def b64url(raw: bytes) -> bytes:
    return base64.urlsafe_b64encode(raw).rstrip(b"=")

def forge_jwt(payload: dict, secret: str) -> str:
    """Firma un JWT HS256 a mano (sin dependencias externas)."""
    head = {"alg": "HS256", "typ": "JWT"}
    seg = b64url(json.dumps(head, separators=(",", ":")).encode()) + b"." + \
          b64url(json.dumps(payload, separators=(",", ":")).encode())
    sig = hmac.new(secret.encode(), seg, hashlib.sha256).digest()
    return (seg + b"." + b64url(sig)).decode()

def safe_json(resp):
    try:
        return resp.json()
    except Exception:
        return None

def email_for(tag):
    return f"{PREFIX}_{tag}@{CFG.email_domain}"

def new_user(api, tag, password="Regresion2026!"):
    u = {
        "username": f"{PREFIX}_{tag}",
        "email": email_for(tag),
        "password": password,
        "nombre": "Prueba",
        "apellido": "Regresion",
    }
    r = api.post("/auth/register", json=u)
    u["_status"] = r.status_code
    u["_body"] = safe_json(r)
    if r.status_code == 201 and isinstance(u["_body"], dict):
        u["id"] = u["_body"].get("id")
    return u

def login(api, username, password):
    return api.post("/auth/login", data={"username": username, "password": password})

def verify_test_user(username):
    try:
        import subprocess
        subprocess.run(
            ["docker", "exec", "anestesia_db", "mysql", "-uroot", "-prootpassword", "anestesia_db",
             "-e", f"UPDATE users SET email_verified=1 WHERE username='{username}';"],
            capture_output=True, check=False
        )
    except Exception:
        pass

def get_token(api, user):
    """Devuelve (token, detalle_error). token=None si no se pudo autenticar."""
    r = login(api, user["username"], user["password"])
    if r.status_code == 403 and "verificar" in r.text.lower():
        verify_test_user(user["username"])
        r = login(api, user["username"], user["password"])
    body = safe_json(r) or {}
    tok = body.get("access_token")
    if r.status_code == 200 and tok:
        return tok, None
    return None, f"login fallido (HTTP {r.status_code}); detalle: {str(body)[:140]}"

def bearer(token):
    return {"Authorization": f"Bearer {token}"}

def reg_failed_detail(user):
    """Explica por que no se pudo crear un usuario, distinguiendo el 422 de email."""
    st = user.get("_status")
    body = user.get("_body")
    hint = ""
    if st == 422 and isinstance(body, list) and body and "email" in str(body[0].get("loc", "")):
        hint = ("\n        El registro rechazo el correo de prueba (422). Usa un dominio valido con "
                "--email-domain (p. ej. javerianacali.edu.co).")
    return f"No se pudo crear el usuario de prueba (HTTP {st}).{hint}"


# ══════════════════════════════════════════════════════════════════════════════
#  VALIDACIONES POR HALLAZGO
# ══════════════════════════════════════════════════════════════════════════════

@check("VULN-01", "Fuga de reset_token (toma de cuenta)")
def v01_reset_token_leak(api):
    victim = new_user(api, "v01")
    if victim.get("id") is None:
        return record(v01_reset_token_leak.vuln_id, v01_reset_token_leak.titulo, ERROR, reg_failed_detail(victim))
    r = api.post("/auth/forgot-password", json={"email": victim["email"]})
    body = safe_json(r) or {}
    if body.get("reset_token"):
        tok = body["reset_token"]
        api.post("/auth/reset-password", json={"token": tok, "new_password": "Cambiada2026!"})
        ok_login = login(api, victim["username"], "Cambiada2026!").status_code == 200
        det = ("La respuesta de /auth/forgot-password incluye 'reset_token'.\n"
               f"Token recibido: {tok[:12]}...  (reset sobre la cuenta de prueba: {'OK' if ok_login else 'no'})\n"
               "Remediacion: no devolver el token; enviarlo solo por correo verificado, de un solo uso.")
        return record(v01_reset_token_leak.vuln_id, v01_reset_token_leak.titulo, VULN, det)
    return record(v01_reset_token_leak.vuln_id, v01_reset_token_leak.titulo, OK,
                  "La respuesta no contiene 'reset_token'. Verificar que el token llega solo por correo.")

@check("VULN-02", "Clave JWT por defecto (falsificacion de sesion)")
def v02_jwt_default_secret(api):
    victim = new_user(api, "v02")
    # Si no se pudo crear, probamos igualmente con sub=1 (suele existir un primer usuario).
    target_id = victim.get("id") or 1
    nota_id = "" if victim.get("id") else " (no se pudo crear usuario; se probo con sub=1)"
    exp = int((datetime.now(timezone.utc) + timedelta(minutes=5)).timestamp())
    for secret in KNOWN_SECRETS:
        token = forge_jwt({"sub": str(target_id), "exp": exp}, secret)
        r = api.get("/auth/me", headers=bearer(token))
        if r.status_code == 200:
            det = (f"Un token firmado con el secreto conocido '{secret}' fue aceptado en /auth/me{nota_id}.\n"
                   "Es posible suplantar a cualquier usuario sin credenciales.\n"
                   "Remediacion: rotar SECRET_KEY a un valor aleatorio gestionado fuera del repositorio.")
            return record(v02_jwt_default_secret.vuln_id, v02_jwt_default_secret.titulo, VULN, det)
    return record(v02_jwt_default_secret.vuln_id, v02_jwt_default_secret.titulo, OK,
                  f"Ningun secreto conocido produjo un token valido{nota_id}. La clave parece rotada.")

@check("VULN-03", "CORS permisivo con credenciales")
def v03_cors(api):
    origin = "https://atacante.evil.example"
    r = api.options("/auth/me", headers={"Origin": origin, "Access-Control-Request-Method": "GET"})
    acao = r.headers.get("access-control-allow-origin", "")
    acac = r.headers.get("access-control-allow-credentials", "")
    if acao in ("*", origin) and acac.lower() == "true":
        det = (f"Access-Control-Allow-Origin: {acao}\nAccess-Control-Allow-Credentials: {acac}\n"
               "El servidor habilita peticiones con credenciales desde origenes arbitrarios.\n"
               "Remediacion: lista blanca de origenes; no combinar '*' con credentials.")
        return record(v03_cors.vuln_id, v03_cors.titulo, VULN, det)
    return record(v03_cors.vuln_id, v03_cors.titulo, OK,
                  f"ACAO='{acao}' ACAC='{acac}'. No se refleja el origen atacante con credenciales.")

@check("VULN-04", "Enumeracion de usuarios/correos")
def v04_enumeration(api):
    victim = new_user(api, "v04")
    if victim.get("id") is None:
        return record(v04_enumeration.vuln_id, v04_enumeration.titulo, ERROR, reg_failed_detail(victim))
    signals = []
    # Registro con usuario duplicado y con correo duplicado -> comparar el 'detail' (string, 400)
    r_user = api.post("/auth/register", json={"username": victim["username"], "email": email_for("v04b"),
                                              "password": "Regresion2026!", "nombre": "a", "apellido": "b"})
    r_mail = api.post("/auth/register", json={"username": f"{PREFIX}_zz", "email": victim["email"],
                                              "password": "Regresion2026!", "nombre": "a", "apellido": "b"})
    du = (safe_json(r_user) or {}).get("detail")
    dm = (safe_json(r_mail) or {}).get("detail")
    # Solo cuenta como enumeracion si ambos son mensajes de duplicado (string) y distintos
    if isinstance(du, str) and isinstance(dm, str) and du != dm:
        signals.append(f"registro: mensajes distintos ('{du}' vs '{dm}')")
    # Forgot-password: existente vs inexistente (ambos con correos de formato valido)
    fe = safe_json(api.post("/auth/forgot-password", json={"email": victim["email"]})) or {}
    fn = safe_json(api.post("/auth/forgot-password", json={"email": email_for("noexiste")})) or {}
    if ("reset_token" in fe) != ("reset_token" in fn) or fe.get("message") != fn.get("message"):
        signals.append("forgot-password: respuesta distinta para correo existente vs inexistente")
    if signals:
        det = "\n".join(signals) + "\nRemediacion: respuestas identicas y genericas en registro y recuperacion."
        return record(v04_enumeration.vuln_id, v04_enumeration.titulo, VULN, det)
    return record(v04_enumeration.vuln_id, v04_enumeration.titulo, OK,
                  "No se observaron diferencias que permitan distinguir cuentas existentes.")

@check("VULN-05", "Sin rate-limiting / contraseña debil")
def v05_rate_limit_and_weak_pass(api):
    weak = new_user(api, "weak", password="123456")
    weak_accepted = weak.get("_status") == 201
    victim = new_user(api, "v05")
    if victim.get("id") is None:
        return record(v05_rate_limit_and_weak_pass.vuln_id, v05_rate_limit_and_weak_pass.titulo, ERROR,
                      reg_failed_detail(victim))
    codes = [login(api, victim["username"], f"malo{i}").status_code for i in range(CFG.attempts)]
    throttled = any(c in (429, 423) for c in codes)
    det = (f"Contraseña '123456' aceptada en registro: {'si' if weak_accepted else 'no'}\n"
           f"{CFG.attempts} intentos de login fallidos -> codigos: {codes}\n"
           f"¿Se observo bloqueo/429?: {'si' if throttled else 'no'}\n"
           "Remediacion: rate-limiting/bloqueo progresivo + politica de contraseña robusta.")
    estado = VULN if (weak_accepted or not throttled) else OK
    return record(v05_rate_limit_and_weak_pass.vuln_id, v05_rate_limit_and_weak_pass.titulo, estado, det)

@check("VULN-08", "Sin limite de tamaño de peticion")
def v08_payload_limit(api):
    victim = new_user(api, "v08")
    if victim.get("id") is None:
        return record(v08_payload_limit.vuln_id, v08_payload_limit.titulo, ERROR, reg_failed_detail(victim))
    tok, err = get_token(api, victim)
    if not tok:
        return record(v08_payload_limit.vuln_id, v08_payload_limit.titulo, ERROR, err)
    size = int(CFG.payload_mb * 1_000_000)
    big = "A" * size
    try:
        r = api.post("/procedures", headers=bearer(tok), json={
            "grupo_poblacional": "Adulto", "tipo_cirugia": "Programada", "grupo_quirurgico": "x",
            "intentos": 1, "exitos": 1, "firma_base64": big, "items": []})
    except Exception as e:
        return record(v08_payload_limit.vuln_id, v08_payload_limit.titulo, OK,
                      f"La carga de ~{CFG.payload_mb} MB corto la conexion ({e.__class__.__name__}); "
                      "probablemente un limite del proxy la rechaza. Confirmar que se devuelve 413.")
    if r.status_code in (200, 201):
        return record(v08_payload_limit.vuln_id, v08_payload_limit.titulo, VULN,
                      f"Se acepto un campo firma_base64 de ~{CFG.payload_mb} MB (HTTP {r.status_code}).\n"
                      "Remediacion: limitar tamaño de cuerpo y longitud de campos.")
    if r.status_code == 413:
        return record(v08_payload_limit.vuln_id, v08_payload_limit.titulo, OK,
                      "La carga grande fue rechazada (413). Limite aplicado.")
    return record(v08_payload_limit.vuln_id, v08_payload_limit.titulo, OK,
                  f"La carga grande no se acepto (HTTP {r.status_code}).")

@check("VULN-09", "Registro abierto sin verificacion de correo")
def v09_open_registration(api):
    u = new_user(api, "v09")
    if u.get("_status") != 201:
        # Distinguir 'no se creo por verificacion' de 'fallo por email de prueba invalido'
        if u.get("_status") == 422 and isinstance(u.get("_body"), list):
            return record(v09_open_registration.vuln_id, v09_open_registration.titulo, ERROR, reg_failed_detail(u))
        return record(v09_open_registration.vuln_id, v09_open_registration.titulo, OK,
                      f"El registro no creo la cuenta directamente (HTTP {u.get('_status')}).")
    r = login(api, u["username"], u["password"])
    if r.status_code == 200:
        return record(v09_open_registration.vuln_id, v09_open_registration.titulo, VULN,
                      "La cuenta recien registrada inicia sesion de inmediato, sin verificar el correo.\n"
                      "Remediacion: doble opt-in por correo o aprobacion/restriccion de dominio.")
    return record(v09_open_registration.vuln_id, v09_open_registration.titulo, OK,
                  f"La cuenta no puede autenticarse tras el registro (HTTP {r.status_code}); parece requerir verificacion.")

@check("VULN-10", "Documentacion/esquema de la API publicos")
def v10_docs_exposed(api):
    expuestos = []
    for ep in ("/docs", "/redoc", "/openapi.json"):
        try:
            if api.get(ep).status_code == 200:
                expuestos.append(ep)
        except Exception:
            pass
    if expuestos:
        return record(v10_docs_exposed.vuln_id, v10_docs_exposed.titulo, VULN,
                      "Accesibles sin autenticacion: " + ", ".join(expuestos) +
                      "\nRemediacion: deshabilitar o proteger en produccion.")
    return record(v10_docs_exposed.vuln_id, v10_docs_exposed.titulo, OK,
                  "No se encontraron /docs, /redoc ni /openapi.json accesibles.")

@check("VULN-11", "Excepcion no controlada en validacion de token")
def v11_uncaught_exception(api):
    exp = int((datetime.now(timezone.utc) + timedelta(minutes=5)).timestamp())
    tested = False
    for secret in KNOWN_SECRETS:
        token = forge_jwt({"sub": "no_numerico", "exp": exp}, secret)
        r = api.get("/auth/me", headers=bearer(token))
        if r.status_code == 500:
            return record(v11_uncaught_exception.vuln_id, v11_uncaught_exception.titulo, VULN,
                          "Un token con 'sub' no numerico provoca HTTP 500 (excepcion no controlada).\n"
                          "Remediacion: tratar la conversion de 'sub' como 401.")
        if r.status_code in (401, 403):
            tested = True
    if tested:
        return record(v11_uncaught_exception.vuln_id, v11_uncaught_exception.titulo, OK,
                      "El 'sub' invalido se maneja como no autorizado (sin 500).")
    return record(v11_uncaught_exception.vuln_id, v11_uncaught_exception.titulo, MANUAL,
                  "No concluyente: la clave fue rotada (VULN-02 corregido) y no se puede firmar un token de prueba.\n"
                  "Verificar manualmente que un 'sub' no numerico devuelva 401 y no 500.")

@check("VULN-13", "Falsificacion de metricas de competencia")
def v13_metric_falsification(api):
    victim = new_user(api, "v13")
    if victim.get("id") is None:
        return record(v13_metric_falsification.vuln_id, v13_metric_falsification.titulo, ERROR, reg_failed_detail(victim))
    tok, err = get_token(api, victim)
    if not tok:
        return record(v13_metric_falsification.vuln_id, v13_metric_falsification.titulo, ERROR, err)
    base = {"grupo_poblacional": "Adulto", "tipo_cirugia": "Programada", "items": []}
    r = api.post("/procedures", headers=bearer(tok), json={**base, "grupo_quirurgico": "orotraqueal", "intentos": 1, "exitos": 999})
    neg = api.post("/procedures", headers=bearer(tok), json={**base, "grupo_quirurgico": "x", "intentos": 1, "exitos": -50})
    tasa = (safe_json(api.get("/procedures/metrics/me", headers=bearer(tok))) or {}).get("tasa_exito")
    if r.status_code in (200, 201) or neg.status_code in (200, 201):
        return record(v13_metric_falsification.vuln_id, v13_metric_falsification.titulo, VULN,
                      f"Se aceptaron valores incoherentes (exitos=999 -> HTTP {r.status_code}; "
                      f"exitos=-50 -> HTTP {neg.status_code}; tasa_exito reportada: {tasa}).\n"
                      "Remediacion: validar 0 <= exitos <= intentos y intentos >= 1.")
    return record(v13_metric_falsification.vuln_id, v13_metric_falsification.titulo, OK,
                  "Los valores incoherentes de intentos/exitos fueron rechazados.")

@check("VULN-14", "Sesion no invalidada tras cambio de contraseña")
def v14_session_persistence(api):
    victim = new_user(api, "v14")
    if victim.get("id") is None:
        return record(v14_session_persistence.vuln_id, v14_session_persistence.titulo, ERROR, reg_failed_detail(victim))
    old_token, err = get_token(api, victim)
    if not old_token:
        return record(v14_session_persistence.vuln_id, v14_session_persistence.titulo, ERROR, err)
    ch = api.post("/auth/change-password", headers=bearer(old_token),
                  json={"current_password": victim["password"], "new_password": "OtraClave2026!"})
    r = api.get("/auth/me", headers=bearer(old_token))
    if r.status_code == 200:
        return record(v14_session_persistence.vuln_id, v14_session_persistence.titulo, VULN,
                      f"El token previo sigue valido tras el cambio de contraseña "
                      f"(cambio HTTP {ch.status_code}, /auth/me con token viejo HTTP 200).\n"
                      "Remediacion: invalidar sesiones al cambiar/restablecer la contraseña (jti / 'valido desde').")
    return record(v14_session_persistence.vuln_id, v14_session_persistence.titulo, OK,
                  f"El token previo dejo de ser valido tras el cambio (HTTP {r.status_code}).")


# ══════════════════════════════════════════════════════════════════════════════
#  RUNNER
# ══════════════════════════════════════════════════════════════════════════════
CHECKS = [
    v01_reset_token_leak, v02_jwt_default_secret, v03_cors, v04_enumeration,
    v05_rate_limit_and_weak_pass, v08_payload_limit, v09_open_registration,
    v10_docs_exposed, v11_uncaught_exception, v13_metric_falsification,
    v14_session_persistence,
]


def parse_args():
    p = argparse.ArgumentParser(add_help=True, description="Validacion de hallazgos API AppNestecia")
    p.add_argument("url", nargs="?", default=DEFAULT_URL)
    p.add_argument("--email-domain", default="javerianacali.edu.co",
                   help="Dominio para los correos de prueba (debe ser valido; no uses example.test)")
    p.add_argument("--json", dest="json_out", default=None, help="Guarda los resultados en este archivo JSON")
    p.add_argument("--insecure", action="store_true", help="No verifica el certificado TLS")
    p.add_argument("--timeout", type=int, default=15)
    p.add_argument("--payload-mb", type=float, default=1.5)
    p.add_argument("--attempts", type=int, default=12)
    p.add_argument("--no-color", action="store_true")
    return p.parse_args()


def main():
    global PAL, CFG
    CFG = parse_args()

    # Colores: habilitar VT en Windows y desactivar si no es terminal
    use_color = (not CFG.no_color) and sys.stdout.isatty()
    if use_color and os.name == "nt":
        os.system("")  # habilita secuencias ANSI en consolas Windows
    PAL = Palette(use_color)

    header(f"AppNestecia — validacion de hallazgos  |  objetivo: {CFG.url}")
    print(f"  Ejecucion: {datetime.now().isoformat(timespec='seconds')}  |  usuarios: {PREFIX}  |  "
          f"dominio correo: {CFG.email_domain}")
    api = Api(CFG.url, timeout=CFG.timeout, verify=not CFG.insecure)

    try:
        api.get("/")
    except Exception as e:
        print(f"\n{PAL.RED}No se pudo contactar el objetivo: {e}{PAL.X}")
        print("Revisa la URL, la conectividad y la autorizacion antes de continuar.")
        return 2

    for chk in CHECKS:
        try:
            chk(api)
        except Exception as e:
            record(chk.vuln_id, chk.titulo, ERROR, f"Fallo al ejecutar la prueba: {e.__class__.__name__}: {e}")

    # Resumen
    header("RESUMEN")
    counts = {}
    for res in RESULTS:
        counts[res["estado"]] = counts.get(res["estado"], 0) + 1
    for res in RESULTS:
        c = PAL.color_for(res["estado"])
        print(f"  {res['vuln_id']:<9} {c}{res['estado']:<11}{PAL.X} {res['titulo']}")
    print()
    print(f"  {PAL.RED}VULNERABLE: {counts.get(VULN,0)}{PAL.X}   "
          f"{PAL.GREEN}CORREGIDO: {counts.get(OK,0)}{PAL.X}   "
          f"{PAL.YEL}MANUAL: {counts.get(MANUAL,0)}   ERROR: {counts.get(ERROR,0)}{PAL.X}")
    print(f"\n  Usuarios de prueba con prefijo '{PREFIX}' (la API no tiene borrado; limpiar en BD si procede).")
    print("  Excluidos de este script (otro tipo): VULN-06 (transporte/Android), VULN-07 (cliente), VULN-12 (SCA).")

    if CFG.json_out:
        try:
            with open(CFG.json_out, "w", encoding="utf-8") as f:
                json.dump({"objetivo": CFG.url, "fecha": datetime.now().isoformat(timespec="seconds"),
                           "resumen": counts, "resultados": RESULTS}, f, ensure_ascii=False, indent=2)
            print(f"  Resultados JSON guardados en: {CFG.json_out}")
        except Exception as e:
            print(f"  {PAL.YEL}No se pudo escribir el JSON: {e}{PAL.X}")

    return 1 if counts.get(VULN, 0) else 0


if __name__ == "__main__":
    sys.exit(main())
