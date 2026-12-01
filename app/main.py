from contextlib import asynccontextmanager
from app.core.email import check_production_smtp
import logging
import os
from fastapi import FastAPI, Request, status
from fastapi.exceptions import RequestValidationError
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
enable_docs = (
    os.getenv("ENABLE_DOCS", "false").strip().lower() == "true"
    and settings.ENV.strip().lower() != "production"
)

docs_url = "/docs" if enable_docs else None
redoc_url = "/redoc" if enable_docs else None
openapi_url = "/openapi.json" if enable_docs else None

@asynccontextmanager
async def lifespan(app):
    check_production_smtp()
    yield


app = FastAPI(
    lifespan=lifespan,
    title="API Anestesiología - PUJ Cali",
    description="Backend para el sistema de registro de procedimientos anestésicos y curvas CUSUM",
    version="2.0.0",
    docs_url=docs_url,
    redoc_url=redoc_url,
    openapi_url=openapi_url,
)

# ─── MIDDLEWARE: Límite de tamaño de petición (VULN-08) ────────
MAX_BODY_BYTES = 1_048_576  # 1 MB

class RequestBodyLimit:
    def __init__(self, app):
        self.app = app

    async def __call__(self, scope, receive, send):
        if scope["type"] != "http" or scope["method"] == "OPTIONS":
            await self.app(scope, receive, send)
            return

        response = JSONResponse(
            status_code=413, content={"detail": "La petición excede el límite de 1 MB."}
        )
        declared_size = dict(scope["headers"]).get(b"content-length", b"")
        if len(declared_size) <= 20 and declared_size.isdigit() and int(declared_size) > MAX_BODY_BYTES:
            await response(scope, receive, send)
            return

        body = bytearray()
        while True:
            message = await receive()
            if message["type"] == "http.disconnect":
                return
            body.extend(message.get("body", b""))
            if len(body) > MAX_BODY_BYTES:
                await response(scope, receive, send)
                return
            if not message.get("more_body"):
                break

        pending = True

        async def replay():
            nonlocal pending
            if pending:
                pending = False
                return {"type": "http.request", "body": bytes(body)}
            return await receive()

        await self.app(scope, replay, send)


app.add_middleware(RequestBodyLimit)


# ─── CORS (VULN-03) ───────────────────────────────────────────
# Whitelist estricta desde configuración; prohibido usar "*" con allow_credentials=True
allowed_origins = [origin for origin in settings.cors_origins_list if origin != "*"]

app.add_middleware(
    CORSMiddleware,
    allow_origins=allowed_origins,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["*"],
)

# ─── MANEJADOR GLOBAL DE EXCEPCIONES (VULN-11) ────────────────
@app.exception_handler(RequestValidationError)
async def validation_error(request: Request, exc: RequestValidationError):
    # Avoid reflecting passwords, codes, or reset tokens received in invalid requests.
    errors = [{key: error[key] for key in ("loc", "msg", "type")} for error in exc.errors()]
    return JSONResponse(status_code=422, content={"detail": errors})


@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error("Error no controlado en %s: %s", request.method, type(exc).__name__)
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
