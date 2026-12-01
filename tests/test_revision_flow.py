import base64
import hashlib
import io
import os
import re
import secrets
import smtplib
import ssl
import subprocess
import sys
from datetime import datetime, timedelta, timezone

import jwt
import pytest
from fastapi.testclient import TestClient
from PIL import Image
from sqlalchemy import create_engine, event
from sqlalchemy.orm import sessionmaker


@pytest.fixture
def api(tmp_path, monkeypatch):
    test_url = f"sqlite:///{tmp_path / 'review.sqlite'}"
    monkeypatch.setenv("DATABASE_URL", test_url)
    monkeypatch.setenv("SECRET_KEY", secrets.token_hex(32))
    monkeypatch.setenv("ENV", "development")
    monkeypatch.setenv("SMTP_HOST", "")
    monkeypatch.setenv("CORS_ORIGINS", "http://localhost:5000")
    monkeypatch.setenv("ALLOWED_EMAIL_DOMAINS", "")
    from app.core import database, rate_limit, security
    from app.main import app
    from app.models.procedure import ProcedureType
    from passlib.context import CryptContext

    engine = create_engine(test_url)
    session = sessionmaker(bind=engine, autoflush=False)

    def test_db():
        with session() as db:
            yield db

    monkeypatch.setattr(security, "pwd_context", CryptContext(
        schemes=["bcrypt_sha256", "bcrypt"], bcrypt_sha256__rounds=4
    ))
    monkeypatch.setattr(security.settings, "SMTP_HOST", "")
    monkeypatch.setattr(security.settings, "ENV", "development")
    monkeypatch.setattr(security.settings, "ALLOWED_EMAIL_DOMAINS", "")
    monkeypatch.setitem(app.dependency_overrides, database.get_db, test_db)
    rate_limit._attempts.clear()
    database.Base.metadata.create_all(engine)
    with session.begin() as db:
        db.add_all([
            ProcedureType(codigo="iot_directa", nombre="IOT", grupo_ui="IOT",
                          p0=.05, p1=.10, alpha=.10, beta=.10, s=.072358,
                          parametros_validados=True),
            ProcedureType(codigo="cvc", nombre="CVC", grupo_ui="CVC"),
            ProcedureType(codigo="arterial_anatomica", nombre="Arterial anatómica", grupo_ui="Arterial"),
            ProcedureType(codigo="arterial_ecoguiada", nombre="Arterial ecoguiada", grupo_ui="Arterial"),
            ProcedureType(codigo="inactivo", nombre="Inactivo", grupo_ui="Prueba", activo=False),
        ])
    with TestClient(app, raise_server_exceptions=False) as client:
        yield client, session
    engine.dispose()


def credentials():
    return "Prueba9" + secrets.token_hex(12)


def register(client, caplog, username, password, **overrides):
    caplog.clear()
    data = dict(username=username, password=password, email=f"{username}@example.com",
                nombre="Residente", apellido="Prueba", codigo="COMPARTIDO", rol="admin")
    data.update(overrides)
    return client.post("/auth/register", json=data)


def last_code(caplog, purpose):
    matches = re.findall(rf"\[DEV-MAIL\] {purpose} para [^:]+: (\S+)", caplog.text)
    caplog.clear()
    assert len(matches) == 1
    return matches[0]


def verify(client, username, code):
    return client.post("/auth/verify-email", json={"email": f"{username}@example.com", "code": code})


def login(client, username, password):
    return client.post("/auth/login", data={"username": username, "password": password})


def activate(client, caplog, username, password):
    assert register(client, caplog, username, password).status_code == 201
    assert verify(client, username, last_code(caplog, "verificacion_correo")).status_code == 200


def logged_in(client, username, password):
    response = login(client, username, password)
    assert response.status_code == 200, response.status_code
    return {"Authorization": f"Bearer {response.json()['access_token']}"}


def test_register_verify_and_resend(api, caplog, monkeypatch):
    from app.core import rate_limit
    from app.models.user import EmailVerificationToken, User

    client, session = api
    password = credentials()
    original = register(client, caplog, "residente", password)
    code = last_code(caplog, "verificacion_correo")
    assert len(code) == 6 and code.isascii() and code.isdigit()
    assert original.status_code == 201
    assert set(original.json()) == {"message"}
    assert code not in original.text
    assert login(client, "residente", password).status_code == 403
    assert login(client, "residente", credentials()).status_code == 401
    for username, email in (("residente", "else@example.com"), ("otro", "residente@example.com")):
        duplicate = register(client, caplog, username, password, email=email)
        assert (duplicate.status_code, duplicate.json()) == (201, original.json())
        assert "[DEV-MAIL]" not in caplog.text

    with session() as db:
        user = db.query(User).one()
        token = db.query(EmailVerificationToken).one()
        assert not user.email_verified and not user.is_active
        assert user.rol == "estudiante"
        assert token.token_hash == hashlib.sha256(code.encode()).hexdigest()

    assert register(client, caplog, "repitecodigo", credentials()).status_code == 201
    assert register(client, caplog, "sincodigo", credentials(), codigo="").status_code == 201
    weak = register(client, caplog, "debil", "123456")
    assert weak.status_code == 422 and "12 caracteres" in weak.text
    assert "123456" not in weak.text

    wrong = "999999" if code != "999999" else "000000"
    for _ in range(5):
        assert verify(client, "residente", wrong).json() == {"detail": "Código inválido o vencido"}
    assert verify(client, "residente", code).status_code == 400

    clock = [5000]
    monkeypatch.setattr(rate_limit, "monotonic", lambda: clock[0])
    address = {"email": "residente@example.com"}
    client.post("/auth/resend-verification", json=address)
    expired_code = last_code(caplog, "verificacion_correo")
    with session.begin() as db:
        token = db.query(EmailVerificationToken).filter_by(used_at=None).order_by(
            EmailVerificationToken.id.desc()).first()
        token.expires_at = datetime.now(timezone.utc) - timedelta(seconds=1)
    assert verify(client, "residente", expired_code).status_code == 400
    assert client.post("/auth/resend-verification", json=address).status_code == 429
    for _ in range(3):
        clock[0] += 61
        assert client.post("/auth/resend-verification", json=address).status_code == 200
        caplog.clear()
    clock[0] += 61
    resent = client.post("/auth/resend-verification", json=address)
    new_code = last_code(caplog, "verificacion_correo")
    assert verify(client, "residente", new_code).status_code == 200
    assert verify(client, "residente", new_code).status_code == 400
    clock[0] += 61
    assert client.post("/auth/resend-verification", json=address).status_code == 429
    clock[0] += 3600
    absent = client.post("/auth/resend-verification", json={"email": "missing@example.com"})
    assert (absent.status_code, absent.json()) == (resent.status_code, resent.json())

    headers = logged_in(client, "residente", password)
    profile = client.get("/auth/me", headers=headers).json()
    assert (profile["nombre"], profile["apellido"], profile["codigo"], profile["rol"]) == (
        "Residente", "Prueba", "COMPARTIDO", "estudiante")
    with session() as db:
        assert db.query(User).filter_by(username="residente").one().failed_login_attempts == 0


def test_reset_revoke_and_rate_limit(api, caplog):
    from app.models.user import PasswordResetToken, User

    client, session = api
    password, new_password = credentials(), credentials()
    activate(client, caplog, "reset", password)
    headers = logged_in(client, "reset", password)
    for attempt in range(5):
        assert login(client, "reset", new_password).status_code == (429 if attempt == 4 else 401)
    reset_request = {"email": "reset@example.com"}
    first = client.post("/auth/forgot-password", json=reset_request)
    first_code = last_code(caplog, "recuperacion_contraseña")
    second = client.post("/auth/forgot-password", json=reset_request)
    second_code = last_code(caplog, "recuperacion_contraseña")
    absent = client.post("/auth/forgot-password", json={"email": "missing@example.com"})
    assert first.json() == second.json() == absent.json()
    assert set(first.json()) == {"message"}
    with session() as db:
        record = db.query(PasswordResetToken).filter_by(used_at=None).one()
        assert record.token_hash == hashlib.sha256(second_code.encode()).hexdigest()
    test_reset = lambda token, password: client.post(
        "/auth/reset-password", json={"token": token, "new_password": password})
    assert test_reset(first_code, new_password).status_code == 400
    assert test_reset(second_code, "123456").status_code == 422
    assert test_reset(second_code, new_password).status_code == 200
    assert test_reset(second_code, new_password).status_code == 400
    assert client.get("/auth/me", headers=headers).status_code == 401
    with session() as db:
        user = db.query(User).filter_by(username="reset").one()
        assert user.failed_login_attempts == 0 and user.locked_until is None

    headers = logged_in(client, "reset", new_password)
    assert client.post("/auth/logout-all", headers=headers).status_code == 200
    assert client.get("/auth/me", headers=headers).status_code == 401
    headers = logged_in(client, "reset", new_password)
    change = client.post("/auth/change-password", headers=headers, json={
        "current_password": new_password, "new_password": password})
    assert change.status_code == 200
    assert client.get("/auth/me", headers=headers).status_code == 401
    for _ in range(30):
        last = login(client, "noexiste", new_password)
    assert last.status_code == 429


def signature():
    image = io.BytesIO()
    Image.new("RGB", (2, 2)).save(image, format="PNG")
    return base64.b64encode(image.getvalue()).decode()


def test_procedures_history_metrics_and_cusum(api, caplog):
    from app.models.procedure import Procedure, ProcedureAttempt

    client, session = api
    password = credentials()
    activate(client, caplog, "residentea", password)
    activate(client, caplog, "residenteb", password)
    a = logged_in(client, "residentea", password)
    b = logged_in(client, "residenteb", password)
    catalog = client.get("/procedure-types", headers=a).json()
    assert {row["codigo"] for row in catalog} == {
        "iot_directa", "cvc", "arterial_anatomica", "arterial_ecoguiada"
    }
    item = dict(procedure_type="iot_directa", exito=1, num_intentos=1, tecnica="directa")
    cvc = dict(procedure_type="cvc", exito=0, num_intentos=2, tecnica="ecoguiada")
    arterial = dict(
        procedure_type="arterial_ecoguiada", exito=1, num_intentos=1, tecnica="ecoguiada"
    )
    case = dict(grupo_poblacional="Adulto", tipo_cirugia="Programada",
                grupo_quirurgico="Cirugía general", firma_nombre="Docente Revisora",
                firma_base64=signature(), items=[item, cvc, arterial])

    def write(**overrides):
        return client.post("/procedures", headers=a, json=case | overrides)

    for overrides in (
        {"items": []}, {"firma_base64": None}, {"firma_nombre": " "},
        {"firma_base64": "YWJj"}, {"comentario_evaluador": "x" * 2001},
        {"firma_base64": "A" * 280000},
        {"items": [arterial | {"tecnica": "anatomica"}]},
        {"items": [item, item]}, {"items": [item] * 21},
        *({"items": [item | {key: value}]} for key, value in (
            ("exito", 2), ("num_intentos", 21), ("tecnica", "indirecta"),
            ("procedure_type", "inactivo"), ("procedure_type", "desconocido"),
        )),
    ):
        assert write(**overrides).status_code in {400, 422}

    def fail_attempt(*args):
        raise RuntimeError("Fallo transaccional simulado")

    event.listen(ProcedureAttempt, "before_insert", fail_attempt)
    try:
        assert write().status_code == 500
    finally:
        event.remove(ProcedureAttempt, "before_insert", fail_attempt)
    with session() as db:
        assert db.query(Procedure).count() == db.query(ProcedureAttempt).count() == 0

    created = write()
    assert created.status_code == 201, created.status_code
    saved = created.json()
    assert saved["codigo_caso"].startswith("PROC") and len(saved["items"]) == 3
    assert saved["firma_nombre"] == case["firma_nombre"]

    def metrics(headers):
        response = client.get("/procedures/metrics/me", headers=headers)
        assert response.status_code == 200
        return {row["codigo"]: row["tasa_exito"] for row in response.json()["indicadores"]}

    initial = metrics(a)
    assert len(initial) == 9 and initial["iot_directa"] == 100
    assert initial["arterial_ecoguiada"] == 100 and initial["arterial_anatomica"] is None
    assert write(items=[item | {"exito": 0}]).status_code == 201
    assert metrics(a) == initial | {"iot_directa": 50}
    assert all(value is None for value in metrics(b).values())
    query = dict(evaluador="reVIS", fecha=saved["fecha"][:10],
                 grupo_quirurgico=case["grupo_quirurgico"])
    assert len(client.get("/procedures", params=query, headers=a).json()) == 2
    assert client.get("/procedures", params=query, headers=b).json() == []
    assert client.get(f"/procedures/{saved['id']}", headers=b).status_code == 404
    curves = {row["codigo"]: row for row in client.get("/cusum/me", headers=a).json()}
    assert curves["cvc"]["puntos"] == []
    assert [p["cusum"] for p in curves["iot_directa"]["puntos"]] == [-.072358, .855283]
    assert all(not row["puntos"] for row in client.get("/cusum/me", headers=b).json())
    assert client.post("/procedures", headers=a, content=iter((b"x" * 1048576, b"x"))).status_code == 413


def test_jwt_validation_and_cors(api, caplog):
    from app.core.config import settings

    client, _ = api
    password = credentials()
    activate(client, caplog, "session", password)
    headers = logged_in(client, "session", password)
    payload = jwt.decode(headers["Authorization"].split()[1], settings.SECRET_KEY, algorithms=["HS256"])
    assert payload["exp"] - payload["iat"] <= 3600
    cases = [
        (payload, secrets.token_hex(32)),
        (payload | {"exp": payload["iat"] - 1}, settings.SECRET_KEY),
        (payload | {"sub": "incorrecto"}, settings.SECRET_KEY),
        (payload | {"tv": payload["tv"] + 1}, settings.SECRET_KEY),
        ({k: v for k, v in payload.items() if k != "tv"}, settings.SECRET_KEY),
    ]
    for claims, secret in cases:
        invalid = jwt.encode(claims, secret, algorithm="HS256")
        assert client.get("/auth/me", headers={"Authorization": f"Bearer {invalid}"}).status_code == 401
    route = client.get("/", headers={"Origin": "http://localhost:5000"})
    assert route.headers["access-control-allow-origin"] == "http://localhost:5000"
    forbidden = client.get("/", headers={"Origin": "http://localhost:5001"})
    assert "access-control-allow-origin" not in forbidden.headers


def test_production_settings(tmp_path):
    environment = os.environ | {
        "ENV": "production",
        "SMTP_HOST": "example.invalid",
        "ENABLE_DOCS": "true",
        "DATABASE_URL": f"sqlite:///{tmp_path / 'prod.sqlite'}",
        "SECRET_KEY": secrets.token_hex(32),
    }
    no_docs = subprocess.run(
        [sys.executable, "-c",
         "from app.main import app; assert app.docs_url is app.redoc_url is app.openapi_url is None"],
        env=environment, capture_output=True,
    )
    assert no_docs.returncode == 0
    for overrides in ({"SMTP_HOST": ""}, {"SECRET_KEY": ""}, {"SECRET_KEY": "secret"}):
        denied = subprocess.run(
            [sys.executable, "-c", "import app.core.config"],
            env=environment | overrides, capture_output=True,
        )
        assert denied.returncode == 1


def test_smtp_diagnostic_reports_only_error_category(api, caplog, monkeypatch):
    from app.core import email

    monkeypatch.setattr(email.settings, "SMTP_HOST", "example.invalid")
    monkeypatch.setattr(email.settings, "SMTP_PORT", 587)
    marker = "internal-provider-detail"
    cases = (
        (smtplib.SMTPAuthenticationError(535, marker.encode()), "credenciales inválidas (535)"),
        (TimeoutError(marker), "red o tiempo de espera"),
        (ssl.SSLError(marker), "error TLS"),
    )
    for exception, expected in cases:
        def unavailable(host, port, timeout):
            assert timeout == 10
            raise exception

        monkeypatch.setattr(email.smtplib, "SMTP", unavailable)
        success, message = email.send_smtp_email("demo@example.com", "Prueba", "Mensaje")
        assert not success and expected in message
    assert marker not in caplog.text

def test_real_smtp_registration(api, caplog, monkeypatch, tmp_path):
    import socket
    from email import policy
    from email.parser import BytesParser
    from queue import Queue
    import trustme
    from aiosmtpd.controller import Controller
    from app.core import email

    messages = Queue()

    class Capture:
        async def handle_DATA(self, server, session, envelope):
            messages.put(BytesParser(policy=policy.default).parsebytes(envelope.content))
            return "250 captured"

    ca = trustme.CA()
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ca.issue_cert("127.0.0.1").configure_cert(context)
    cafile = tmp_path / "ca.pem"
    ca.cert_pem.write_to_path(cafile)
    monkeypatch.setenv("SSL_CERT_FILE", str(cafile))
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    capture = Controller(Capture(), hostname="127.0.0.1", port=port, tls_context=context)
    capture.start()
    try:
        for key, value in dict(SMTP_HOST="127.0.0.1", SMTP_PORT=port, SMTP_SECURITY="starttls",
                               SMTP_USER="", SMTP_PASSWORD="", MAIL_FROM="app@example.com",
                               ENV="production").items():
            monkeypatch.setattr(email.settings, key, value)
        email.check_production_smtp()
        client, _ = api
        password = credentials()
        response = register(client, caplog, "captura", password)
        assert response.status_code == 201
        message = messages.get(timeout=2)
        code = re.search(r"\b\d{6}\b", message.get_body(preferencelist=("plain",)).get_content())[0]
        assert code in message.get_body(preferencelist=("html",)).get_content()
        assert message["From"].addresses[0].display_name == "appNestesia"
        assert message["Message-ID"] and message["Date"]
        assert code not in response.text and code not in caplog.text
        assert verify(client, "captura", code).status_code == 200
        assert login(client, "captura", password).status_code == 200
        assert "[DEV-MAIL]" not in caplog.text
    finally:
        capture.stop()
    with pytest.raises(RuntimeError):
        email.check_production_smtp()
