#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Herramienta de desarrollo para crear usuarios de prueba pre-verificados.
Prohibido en producción.
"""
import os
import sys
import argparse
import subprocess
from datetime import datetime

# Si pydantic_settings no está en el entorno local de Python del host, delegar en el contenedor docker
try:
    from pydantic_settings import BaseSettings
    has_local_deps = True
except ImportError:
    has_local_deps = False

if not has_local_deps:
    # Delegar directamente en el contenedor Docker anestesia_api
    cmd = ["docker", "exec", "anestesia_api", "python", "tools/crear_usuario_prueba.py"] + sys.argv[1:]
    try:
        proc = subprocess.run(cmd, check=False)
        sys.exit(proc.returncode)
    except Exception as e:
        print(f"Error delegando en contenedor anestesia_api: {e}", file=sys.stderr)
        sys.exit(1)

# Añadir raíz al sys.path para importar app
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

from app.core.config import settings

if settings.ENV.lower() == "production":
    print("FATAL: Esta herramienta solo puede ejecutarse en entornos de desarrollo/pruebas.", file=sys.stderr)
    sys.exit(1)

from app.core.database import SessionLocal
from app.core.security import hash_password
from app.models.user import User

def parse_args():
    parser = argparse.ArgumentParser(description="Crear usuario de prueba verificado en AppNestecia")
    parser.add_argument("--username", required=True, help="Nombre de usuario único")
    parser.add_argument("--email", required=True, help="Correo institucional")
    parser.add_argument("--password", required=True, help="Contraseña (debe cumplir política: min 12 caracteres, mayús, minús, número)")
    parser.add_argument("--nombre", default="Residente", help="Nombre")
    parser.add_argument("--apellido", default="Prueba", help="Apellido")
    parser.add_argument("--rol", default="estudiante", choices=["estudiante", "docente", "admin"], help="Rol asignado")
    parser.add_argument("--codigo", default=None, help="Código de estudiante opcional")
    parser.add_argument("--semestre", type=int, default=1, help="Semestre actual")
    return parser.parse_args()

def main():
    args = parse_args()

    if len(args.password) < 12:
        print("ERROR: La contraseña debe tener al menos 12 caracteres.", file=sys.stderr)
        sys.exit(1)

    db = SessionLocal()
    try:
        existing = db.query(User).filter(
            (User.username == args.username) | (User.email == args.email)
        ).first()

        if existing:
            print(f"El usuario '{args.username}' o correo '{args.email}' ya existe (ID: {existing.id}).")
            existing.email_verified = True
            existing.email_verified_at = datetime.utcnow()
            existing.is_active = True
            existing.password_hash = hash_password(args.password)
            db.commit()
            print(f"Usuario {existing.username} actualizado y verificado con éxito.")
            return

        user = User(
            username        = args.username,
            email           = args.email,
            password_hash   = hash_password(args.password),
            nombre          = args.nombre,
            apellido        = args.apellido,
            codigo          = args.codigo,
            especializacion = "Anestesiología",
            semestre        = args.semestre,
            fecha_ingreso   = datetime.utcnow().date(),
            rol             = args.rol,
            is_active       = True,
            email_verified  = True,
            email_verified_at = datetime.utcnow(),
            token_version   = 0,
            failed_login_attempts = 0,
        )
        db.add(user)
        db.commit()
        db.refresh(user)
        print(f"Usuario de prueba '{user.username}' creado con éxito (ID: {user.id}, Rol: {user.rol}, Verificado: True).")
    finally:
        db.close()

if __name__ == "__main__":
    main()
