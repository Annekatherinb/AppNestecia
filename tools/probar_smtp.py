"""Envía un correo de prueba usando la configuración SMTP del servidor."""
import argparse
import sys
from pathlib import Path

if __package__ in (None, ""):
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.core.email import send_smtp_email


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destinatario", nargs="?")
    parser.add_argument("--to")
    args = parser.parse_args()
    if not (args.to or args.destinatario):
        parser.error("Indica un destinatario con --to")
    success, message = send_smtp_email(
        args.to or args.destinatario, "Prueba SMTP de AppNestecia", "Mensaje de prueba."
    )
    print(message)
    raise SystemExit(0 if success else 1)


if __name__ == "__main__":
    main()
