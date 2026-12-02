from contextlib import contextmanager
import logging
import smtplib
import ssl
from email.message import EmailMessage
from email.utils import formataddr, formatdate, make_msgid
from html import escape

from app.core.config import settings

logger = logging.getLogger("appnestecia.email")


def is_smtp_configured() -> bool:
    return bool(settings.SMTP_HOST.strip())


@contextmanager
def smtp_session():
    port = settings.SMTP_PORT
    security = settings.SMTP_SECURITY.strip().lower() or ("ssl" if port == 465 else "starttls")
    if security not in {"ssl", "starttls"}:
        raise ValueError("Configuración TLS inválida.")
    context = ssl.create_default_context()
    connection = (
        smtplib.SMTP_SSL(settings.SMTP_HOST, port, timeout=10, context=context)
        if security == "ssl"
        else smtplib.SMTP(settings.SMTP_HOST, port, timeout=10)
    )
    with connection as server:
        if security == "starttls":
            server.starttls(context=context)
        if settings.SMTP_USER:
            server.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
        yield server


def check_production_smtp():
    if settings.ENV.strip().lower() != "production":
        return
    if (not settings.SMTP_HOST or not (settings.MAIL_FROM or settings.SMTP_USER)
            or bool(settings.SMTP_USER) != bool(settings.SMTP_PASSWORD)):
        raise RuntimeError("Falta configuración SMTP de producción.")
    try:
        with smtp_session() as server:
            status, _ = server.noop()
            if status != 250:
                raise ValueError()
    except Exception:
        raise RuntimeError("Falló la conexión SMTP de producción.") from None


def send_smtp_email(
    to_email: str,
    subject: str,
    plain_content: str,
    html_content: str | None = None,
) -> tuple[bool, str]:
    if not is_smtp_configured():
        return False, "SMTP no configurado."

    try:
        message = EmailMessage()
        message["Subject"] = subject
        sender = (settings.MAIL_FROM or settings.SMTP_USER).strip()
        message["From"] = formataddr((settings.MAIL_FROM_NAME, sender))
        message["Date"] = formatdate(localtime=False, usegmt=True)
        message["Message-ID"] = make_msgid(domain=sender.rsplit("@", 1)[-1])
        message["To"] = to_email
        message.set_content(plain_content)
        if html_content:
            message.add_alternative(html_content, subtype="html")

        with smtp_session() as server:
            server.send_message(message)
        return True, "Correo enviado."
    except smtplib.SMTPSenderRefused:
        error = "SMTP: remitente rechazado."
    except smtplib.SMTPAuthenticationError as exc:
        error = "SMTP: credenciales inválidas (535)." if exc.smtp_code == 535 else "SMTP: error de autenticación."
    except (ssl.SSLError, smtplib.SMTPNotSupportedError):
        error = "SMTP: error TLS."
    except (OSError, smtplib.SMTPServerDisconnected, smtplib.SMTPConnectError):
        error = "SMTP: error de red o tiempo de espera."
    except (smtplib.SMTPException, ValueError):
        error = "SMTP: error de entrega."

    logger.error("%s", error)
    return False, error


def build_verification_html(nombre: str, token: str) -> str:
    """Plantilla HTML institucional para activación de cuenta."""
    return f"""<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <style>
    body {{ font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; background-color: #f4f6f9; margin: 0; padding: 20px; }}
    .container {{ max-width: 600px; margin: 0 auto; background-color: #ffffff; border-radius: 12px; overflow: hidden; box-shadow: 0 4px 12px rgba(0,0,0,0.08); }}
    .header {{ background-color: #00205B; color: #ffffff; padding: 24px; text-align: center; }}
    .header h1 {{ margin: 0; font-size: 22px; font-weight: 600; }}
    .content {{ padding: 30px; color: #333333; line-height: 1.6; }}
    .code-box {{ background-color: #f0f4fa; border: 2px dashed #00205B; border-radius: 8px; padding: 18px; text-align: center; margin: 24px 0; word-break: break-all; }}
    .code {{ font-size: 18px; font-weight: bold; color: #00205B; letter-spacing: 1px; }}
    .footer {{ background-color: #f8f9fa; padding: 16px; text-align: center; font-size: 12px; color: #6c757d; border-top: 1px solid #eeeeee; }}
    .warning {{ font-size: 13px; color: #856404; background-color: #fff3cd; padding: 10px; border-radius: 6px; margin-top: 20px; }}
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1>Pontificia Universidad Javeriana Cali</h1>
      <p style="margin: 6px 0 0 0; font-size: 14px; opacity: 0.9;">Especialización en Anestesiología — AppNestecia</p>
    </div>
    <div class="content">
      <p>Estimado(a) <strong>{escape(nombre)}</strong>,</p>
      <p>Gracias por registrarte en <strong>AppNestecia</strong>. Para completar el registro y activar tu cuenta de residente, utiliza el siguiente código de verificación:</p>
      
      <div class="code-box">
        <span class="code">{token}</span>
      </div>
      
      <p>Ingresa este código en la aplicación móvil o web para verificar tu correo institucional.</p>
      <div class="warning">
        Este código es personal e intransferible. Es válido por <strong>15 minutos</strong>. Si no solicitaste este registro, puedes ignorar este mensaje.
      </div>
    </div>
    <div class="footer">
      <p>© Pontificia Universidad Javeriana Cali — Todos los derechos reservados.</p>
    </div>
  </div>
</body>
</html>"""


def build_password_reset_html(nombre: str, token: str) -> str:
    """Plantilla HTML institucional para recuperación de contraseña."""
    return f"""<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <style>
    body {{ font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; background-color: #f4f6f9; margin: 0; padding: 20px; }}
    .container {{ max-width: 600px; margin: 0 auto; background-color: #ffffff; border-radius: 12px; overflow: hidden; box-shadow: 0 4px 12px rgba(0,0,0,0.08); }}
    .header {{ background-color: #00205B; color: #ffffff; padding: 24px; text-align: center; }}
    .header h1 {{ margin: 0; font-size: 22px; font-weight: 600; }}
    .content {{ padding: 30px; color: #333333; line-height: 1.6; }}
    .code-box {{ background-color: #f0f4fa; border: 2px dashed #00205B; border-radius: 8px; padding: 18px; text-align: center; margin: 24px 0; word-break: break-all; }}
    .code {{ font-size: 18px; font-weight: bold; color: #00205B; letter-spacing: 1px; }}
    .footer {{ background-color: #f8f9fa; padding: 16px; text-align: center; font-size: 12px; color: #6c757d; border-top: 1px solid #eeeeee; }}
    .warning {{ font-size: 13px; color: #721c24; background-color: #f8d7da; padding: 10px; border-radius: 6px; margin-top: 20px; }}
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1>Pontificia Universidad Javeriana Cali</h1>
      <p style="margin: 6px 0 0 0; font-size: 14px; opacity: 0.9;">Recuperación de Contraseña — AppNestecia</p>
    </div>
    <div class="content">
      <p>Hola <strong>{escape(nombre)}</strong>,</p>
      <p>Hemos recibido una solicitud para restablecer la contraseña de tu cuenta en <strong>AppNestecia</strong>.</p>
      
      <div class="code-box">
        <span class="code">{token}</span>
      </div>
      
      <p>Ingresa este código en la pantalla de recuperación de contraseña de la aplicación.</p>
      <div class="warning">
        Este token es válido únicamente por <strong>30 minutos</strong> y expira tras su primer uso. Si no solicitaste el restablecimiento, ignora este correo y tus credenciales permanecerán seguras.
      </div>
    </div>
    <div class="footer">
      <p>© Pontificia Universidad Javeriana Cali — Todos los derechos reservados.</p>
    </div>
  </div>
</body>
</html>"""
