"""Activa una cuenta local. Ejecutar como módulo desde la raíz del proyecto."""
import argparse
from datetime import datetime, timezone

from app.core.config import settings


def main() -> None:
    if settings.ENV.strip().lower() == "production":
        raise SystemExit("Esta herramienta se permite únicamente en desarrollo.")

    from app.core.database import SessionLocal
    from app.models.user import EmailVerificationToken, User

    parser = argparse.ArgumentParser(description=__doc__)
    identity = parser.add_mutually_exclusive_group(required=True)
    identity.add_argument("--email")
    identity.add_argument("--usuario")
    args = parser.parse_args()

    with SessionLocal.begin() as db:
        query = db.query(User).with_for_update()
        user = (
            query.filter_by(email=args.email).one_or_none()
            if args.email else query.filter_by(username=args.usuario).one_or_none()
        )
        if user is None:
            raise SystemExit("No se encontró la cuenta.")
        now = datetime.now(timezone.utc)
        user.email_verified = True
        user.email_verified_at = user.email_verified_at or now
        user.is_active = True
        db.query(EmailVerificationToken).filter_by(
            user_id=user.id, used_at=None
        ).update({"used_at": now})
    print("Cuenta activada.")


if __name__ == "__main__":
    main()
