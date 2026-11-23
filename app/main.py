import logging
import os
from fastapi import FastAPI, Request, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.core.config import settings
from app.core.database import engine, Base
from app.routers import auth, procedures

logger = logging.getLogger("appnestecia.main")

# Crear tablas faltantes si aplica
Base.metadata.create_all(bind=engine)

# VULN-10: Deshabilitar /docs, /redoc, /openapi.json en producción o si no está habilitado explícitamente
# En desarrollo se habilita solo si ENABLE_DOCS=true
enable_docs = os.getenv("ENABLE_DOCS", "false").lower() == "true" and settings.ENV.lower() != "production"

docs_url = "/docs" if enable_docs else None
redoc_url = "/redoc" if enable_docs else None
openapi_url = "/openapi.json" if enable_docs else None

app = FastAPI(
    title="API Anestesiología - PUJ Cali",
    description="Backend para el sistema de registro de procedimientos anestésicos y curvas CUSUM",
    version="2.0.0",
    docs_url=docs_url,
    redoc_url=redoc_url,
    openapi_url=openapi_url,
)

# ─── MIDDLEWARE: Límite de tamaño de petición (VULN-08) ────────
MAX_BODY_BYTES = 1_048_576  # 1 MB

@app.middleware("http")
async def limit_request_body_size(request: Request, call_next):
    content_length = request.headers.get("content-length")
    if content_length:
        try:
            if int(content_length) > MAX_BODY_BYTES:
                return JSONResponse(
                    status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
                    content={"detail": "El tamaño de la petición excede el límite permitido de 1 MB."},
                )
        except ValueError:
            pass
    return await call_next(request)


# ─── CORS (VULN-03) ───────────────────────────────────────────
# Whitelist estricta desde configuración; prohibido usar "*" con allow_credentials=True
allowed_origins = settings.cors_origins_list
if not allowed_origins:
    allowed_origins = [
        "http://localhost:8080",
        "http://localhost:8081",
        "http://localhost:3000",
        "http://localhost:5000",
        "http://127.0.0.1:8080",
        "http://10.0.2.2:8000",
    ]

app.add_middleware(
    CORSMiddleware,
    allow_origins=allowed_origins,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type", "Accept"],
)

# ─── MANEJADOR GLOBAL DE EXCEPCIONES (VULN-11) ────────────────
@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Error no controlado en {request.method} {request.url.path}: {exc}", exc_info=True)
    return JSONResponse(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        content={"detail": "Ha ocurrido un error interno en el servidor. Por favor intenta más tarde."},
    )


# ─── RUTAS ─────────────────────────────────────────────────────
app.include_router(auth.router)
app.include_router(procedures.router)

@app.get("/", tags=["Estado"])
def health():
    return {
        "status": "ok",
        "message": "API de Anestesiología funcionando",
        "version": "2.0.0",
        "env": settings.ENV,
    }
