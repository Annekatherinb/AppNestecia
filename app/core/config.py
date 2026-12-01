import sys
from pydantic_settings import BaseSettings
from pydantic import field_validator
from typing import List, Optional

KNOWN_INSECURE_SECRETS = {
    "cambia_esto_en_produccion",
    "cambia_esto_por_una_clave_secreta_larga_123",
    "secret",
    "secretkey",
}

class Settings(BaseSettings):
    ENV: str = "development"
    DATABASE_URL: str
    SECRET_KEY: str
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60
    CORS_ORIGINS: str = "http://localhost:8080,http://localhost:8081,http://localhost:3000,http://localhost:5000,http://127.0.0.1:8080,http://10.0.2.2:8000"
    ALLOWED_EMAIL_DOMAINS: str = ""
    SMTP_HOST: str = ""
    SMTP_PORT: Optional[int] = 587
    SMTP_USER: str = ""
    SMTP_PASSWORD: str = ""
    MAIL_FROM: str = "no-reply@javerianacali.edu.co"

    MAIL_FROM_NAME: str = "appNestesia"
    SMTP_SECURITY: str = ""

    @field_validator("SMTP_HOST", "SMTP_USER")
    @classmethod
    def clean_smtp_identity(cls, value: str) -> str:
        return "".join(value.split())

    @field_validator("SMTP_PORT", mode="before")
    @classmethod
    def parse_smtp_port(cls, v):
        if v is None or v == "" or (isinstance(v, str) and not v.strip()):
            return 587
        return int(v)

    @field_validator("SMTP_PASSWORD")
    @classmethod
    def normalize_smtp_password(cls, value: str) -> str:
        return "".join(value.split())

    class Config:
        env_file = ".env"
        extra = "ignore"

    @property
    def cors_origins_list(self) -> List[str]:
        if not self.CORS_ORIGINS:
            return []
        return [origin.strip() for origin in self.CORS_ORIGINS.split(",") if origin.strip()]

    @property
    def allowed_domains_list(self) -> List[str]:
        if not self.ALLOWED_EMAIL_DOMAINS:
            return []
        return [dom.strip().lower() for dom in self.ALLOWED_EMAIL_DOMAINS.split(",") if dom.strip()]

try:
    settings = Settings()
except Exception:
    # Fail fast if required variables are missing
    print("FATAL: Configuración inválida. Revisa las variables del servidor.", file=sys.stderr)
    raise SystemExit(1)

# Validar entropía y seguridad de SECRET_KEY (VULN-02)
if not settings.SECRET_KEY or settings.SECRET_KEY.strip() in KNOWN_INSECURE_SECRETS:
    print("FATAL: SECRET_KEY insegura o conocida. Prohibido arrancar la aplicación.", file=sys.stderr)
    raise SystemExit(1)

if len(settings.SECRET_KEY.strip().encode("utf-8")) < 32:
    print("FATAL: SECRET_KEY tiene menos de 32 bytes de entropía requeridos.", file=sys.stderr)
    raise SystemExit(1)


if settings.ENV.strip().lower() == "production" and not settings.SMTP_HOST.strip():
    print("FATAL: SMTP_HOST es obligatorio en producción.", file=sys.stderr)
    raise SystemExit(1)
