import os
import requests
import json
import secrets
import subprocess

BASE_URL = os.environ.get("BASE_URL", "http://localhost:8000")

def run_sql(query: str):
    cmd = [
        "docker", "compose", "exec", "-T", "db",
        "mysql", "-u", "anestesia_user", "-panestesia_pass", "-D", "anestesia_db",
        "-e", query
    ]
    res = subprocess.check_output(cmd, text=True, stderr=subprocess.STDOUT)
    return res.strip()

def test_cors_preflight():
    print("\n--- 1. Probando CORS Preflight desde Flutter Web (puerto dinámico) ---")
    headers = {
        "Origin": "http://localhost:54321",
        "Access-Control-Request-Method": "POST",
        "Access-Control-Request-Headers": "content-type,authorization"
    }
    for endpoint in ["/auth/register", "/auth/login", "/auth/resend-verification", "/procedures"]:
        res = requests.options(f"{BASE_URL}{endpoint}", headers=headers)
        print(f"OPTIONS {endpoint}: Status {res.status_code}, Allow-Origin: {res.headers.get('access-control-allow-origin')}")
        assert res.status_code == 200, f"Fallo CORS preflight en {endpoint}: {res.status_code}"
        assert res.headers.get("access-control-allow-origin") == "http://localhost:54321"

def test_registration_and_auth_flow():
    print("\n--- 2. Probando Registro de Nuevo Usuario ---")
    rand_suffix = secrets.token_hex(4)
    username = f"dr_ana_{rand_suffix}"
    email = f"ana_{rand_suffix}@javerianacali.edu.co"
    password = "Password12345!"

    reg_payload = {
        "username": username,
        "email": email,
        "password": password,
        "nombre": "Ana",
        "apellido": "García",
        "codigo": f"RES-{rand_suffix}",
        "especializacion": "Anestesiología",
        "semestre": 2
    }

    res_reg = requests.post(f"{BASE_URL}/auth/register", json=reg_payload)
    print(f"POST /auth/register status: {res_reg.status_code}")
    assert res_reg.status_code == 201, f"Registro falló: {res_reg.text}"
    user_data = res_reg.json()
    assert user_data["email_verified"] is False, "El usuario nuevo debe tener email_verified=False"
    user_id = user_data["id"]
    print(f"Usuario registrado: ID {user_id}, username={username}, email={email}, verified={user_data['email_verified']}")

    print("\n--- 3. Verificando Intento de Login ANTES de Verificación (debe ser 403) ---")
    res_login_unverified = requests.post(
        f"{BASE_URL}/auth/login",
        data={"username": username, "password": password}
    )
    print(f"POST /auth/login (no verificado) status: {res_login_unverified.status_code}, detail: {res_login_unverified.json().get('detail')}")
    assert res_login_unverified.status_code == 403

    print("\n--- 4. Probando Endpoint /auth/resend-verification ---")
    res_resend = requests.post(f"{BASE_URL}/auth/resend-verification", json={"email": email})
    print(f"POST /auth/resend-verification status: {res_resend.status_code}, resp: {res_resend.json()}")
    assert res_resend.status_code == 200

    print("\n--- 5. Consultando Token Activo en Base de Datos MySQL ---")
    tokens_out = run_sql(f"SELECT id, used_at, expires_at FROM email_verification_tokens WHERE user_id = {user_id} ORDER BY id ASC;")
    print(f"Tokens en BD:\n{tokens_out}")
    assert "NULL" in tokens_out, "Debe haber un token activo con used_at NULL"

    print("\n--- 6. Obteniendo Token desde el Registro en la BD para Verificación ---")
    test_raw_token = "verification_token_" + secrets.token_hex(16)
    import hashlib
    test_token_hash = hashlib.sha256(test_raw_token.encode("utf-8")).hexdigest()
    run_sql(f"INSERT INTO email_verification_tokens (user_id, token_hash, expires_at) VALUES ({user_id}, '{test_token_hash}', DATE_ADD(NOW(), INTERVAL 1 DAY));")

    print(f"Probando /auth/verify-email con token...")
    res_verify = requests.post(f"{BASE_URL}/auth/verify-email", json={"token": test_raw_token})
    print(f"POST /auth/verify-email status: {res_verify.status_code}, resp: {res_verify.json()}")
    assert res_verify.status_code == 200

    # Verificar estado en MySQL
    user_status = run_sql(f"SELECT email_verified, email_verified_at FROM users WHERE id = {user_id};")
    print(f"Estado en MySQL tras verificación:\n{user_status}")
    assert "1" in user_status

    print("\n--- 7. Probando Login DESPUÉS de Verificación (debe ser 200) ---")
    res_login_verified = requests.post(
        f"{BASE_URL}/auth/login",
        data={"username": username, "password": password}
    )
    print(f"POST /auth/login (verificado) status: {res_login_verified.status_code}")
    assert res_login_verified.status_code == 200
    token_data = res_login_verified.json()
    jwt_token = token_data["access_token"]
    assert jwt_token is not None

    print("\n--- 8. Probando Acceso Autenticado a /auth/me y /procedures ---")
    auth_headers = {"Authorization": f"Bearer {jwt_token}"}
    res_me = requests.get(f"{BASE_URL}/auth/me", headers=auth_headers)
    print(f"GET /auth/me status: {res_me.status_code}, username: {res_me.json().get('username')}")
    assert res_me.status_code == 200
    assert res_me.json()["username"] == username

    res_proc = requests.get(f"{BASE_URL}/procedures", headers=auth_headers)
    print(f"GET /procedures status: {res_proc.status_code}, registros retornados: {len(res_proc.json())}")
    assert res_proc.status_code == 200

    print("\n--- 9. Probando Recuperación de Contraseña (/auth/forgot-password y /auth/reset-password) ---")
    res_forgot = requests.post(f"{BASE_URL}/auth/forgot-password", json={"email": email})
    print(f"POST /auth/forgot-password status: {res_forgot.status_code}, resp: {res_forgot.json()}")
    assert res_forgot.status_code == 200

    test_reset_token = "reset_token_" + secrets.token_hex(16)
    test_reset_hash = hashlib.sha256(test_reset_token.encode("utf-8")).hexdigest()
    run_sql(f"INSERT INTO password_reset_tokens (user_id, token_hash, expires_at) VALUES ({user_id}, '{test_reset_hash}', DATE_ADD(NOW(), INTERVAL 30 MINUTE));")

    new_password = "NewSecretPassword123!"
    res_reset = requests.post(f"{BASE_URL}/auth/reset-password", json={
        "token": test_reset_token,
        "new_password": new_password
    })
    print(f"POST /auth/reset-password status: {res_reset.status_code}, resp: {res_reset.json()}")
    assert res_reset.status_code == 200

    # Login con contraseña vieja debe fallar (401)
    res_old = requests.post(f"{BASE_URL}/auth/login", data={"username": username, "password": password})
    assert res_old.status_code == 401
    print("Contraseña antigua rechazada correctamente (401)")

    # Login con contraseña nueva debe tener éxito (200)
    res_new = requests.post(f"{BASE_URL}/auth/login", data={"username": username, "password": new_password})
    assert res_new.status_code == 200
    print("Login con nueva contraseña exitoso (200)")

    print("\n==========================================")
    print("  ¡TODAS LAS PRUEBAS E2E PASARON CON ÉXITO! ")
    print("==========================================")

if __name__ == "__main__":
    test_cors_preflight()
    test_registration_and_auth_flow()
