# Informe de Seguridad y Guía de Remediación — AppNestecia v2.0
**Pontificia Universidad Javeriana Cali — Especialización en Anestesiología**  
*Fecha: Noviembre 2026*  
*Auditoría: Pentest y Análisis de Seguridad de la Información*

---

## 1. Estado Consolidado de Vulnerabilidades (VULN-01 a VULN-14)

| ID | Hallazgo | Severidad | Estado | Mecanismo de Remediación |
| :---: | :--- | :---: | :---: | :--- |
| **VULN-01** | Fuga de `reset_token` en respuesta HTTP | **Crítica** | **CORREGIDO** | Eliminado de la respuesta JSON en `POST /auth/forgot-password`. Tokens generados criptográficamente (32 bytes), guardados como hashes SHA-256 en tabla `password_reset_tokens` con expiración de 15 min. Se envían únicamente por correo institucional. |
| **VULN-02** | Clave JWT por defecto / débil (Falsificación de sesión) | **Crítica** | **CORREGIDO** | Se implementó validación estricta de entropía en `app/core/config.py` (mínimo 32 bytes de alta entropía). Se bloquea el arranque del servidor si se detectan secretos conocidos o por defecto. Clave gestionada vía `.env`. |
| **VULN-03** | CORS permisivo con credenciales activas | **Alta** | **CORREGIDO** | Prohibición explícita de `allow_origins=["*"]` con credenciales. Whitelist configurable mediante `CORS_ORIGINS` en `.env`. |
| **VULN-04** | Enumeración de usuarios y correos | **Media** | **CORREGIDO** | Registro y recuperación de contraseña devuelven respuestas genéricas idénticas independientemente de si el correo o usuario existe previamente en la base de datos. |
| **VULN-05** | Ausencia de Rate Limiting y Contraseñas Débiles | **Alta** | **CORREGIDO** | Se exige política de contraseñas (>= 12 caracteres, mayúsculas, minúsculas, dígitos; rechazo de contraseñas comunes). Se implementó bloqueo temporal de cuenta tras 5 intentos fallidos consecutivos (HTTP 429). |
| **VULN-06** | Tráfico HTTP en texto claro en Android | **Alta** | **CORREGIDO** | Se eliminó `android:usesCleartextTraffic="true"` del `AndroidManifest.xml` de producción. Se aisló la configuración de red no segura en `android/app/src/debug/res/xml/network_security_config.xml`, aplicable únicamente a builds debug de desarrollo. |
| **VULN-07** | Almacenamiento de tokens en almacenamiento inseguro | **Alta** | **CORREGIDO** | Migración completa en Flutter de `shared_preferences` a `flutter_secure_storage` (^9.2.2), aprovechando Keychain en iOS y Android Keystore / EncryptedSharedPreferences en Android. |
| **VULN-08** | Falta de límite de tamaño en peticiones (DoS) | **Media** | **CORREGIDO** | Middleware ASGI en `app/main.py` limitando el tamaño máximo del body a 1 MB (HTTP 413 Payload Too Large). Validación adicional del tamaño de la firma en base64 (< 200 KB) con decorador Pydantic. |
| **VULN-09** | Registro abierto sin verificación de correo institucional | **Alta** | **CORREGIDO** | Nuevas cuentas se crean con `email_verified = 0`. Intentos de login son rechazados con HTTP 403 Forbidden hasta que el residente verifique su cuenta mediante el token seguro enviado a su correo. |
| **VULN-10** | Documentación de API y esquemas expuestos públicamente | **Baja** | **CORREGIDO** | `/docs`, `/redoc` y `/openapi.json` se desactivan automáticamente en producción. Solo se exponen si la variable `ENABLE_DOCS=true` está configurada explícitamente en el entorno de desarrollo. |
| **VULN-11** | Excepción 500 no controlada con `sub` no numérico en JWT | **Baja** | **CORREGIDO** | Se capturan conversiones de tipos en `app/core/security.py`, retornando HTTP 401 Unauthorized de forma segura. Manejador global en `app/main.py` para evitar stack traces expuestos. |
| **VULN-12** | Dependencias vulnerables (SCA) | **Alta** | **CORREGIDO** | Reemplazo de librería descontinuada `python-jose` por `PyJWT >= 2.8.0`. Actualización de `cryptography >= 44.0.0` y `python-multipart >= 0.0.20`. Auditoría `pip-audit` reporta **0 vulnerabilidades**. |
| **VULN-13** | Falsificación de métricas de competencia clínica | **Alta** | **CORREGIDO** | Validadores estrictos en Pydantic y base de datos: $0 \le \text{éxitos} \le \text{intentos}$, $\text{intentos} \ge 1$, y máximo 20 intentos por procedimiento. Restricción check a nivel de tabla `procedure_attempts`. |
| **VULN-14** | Sesiones no invalidadas tras cambio de contraseña | **Alta** | **CORREGIDO** | Inclusión de `token_version` en la tabla `users` y claim `tv` en los tokens JWT. Al cambiar contraseña o solicitar reseteo, se incrementa la versión, invalidando de inmediato todos los tokens emitidos previamente. |

---

## 2. Resultado de la Validación Automatizada

La herramienta oficial de comprobación de pentest (`tools/validar_hallazgos.py`) ejecutada contra el entorno en vivo arrojó:

```
==============================================================================
 AppNestecia — validación de hallazgos  |  objetivo: http://localhost:8000
==============================================================================
  [CORREGIDO] VULN-01 — Fuga de reset_token (toma de cuenta)
  [CORREGIDO] VULN-02 — Clave JWT por defecto (falsificación de sesión)
  [CORREGIDO] VULN-03 — CORS permisivo con credenciales
  [CORREGIDO] VULN-04 — Enumeración de usuarios/correos
  [CORREGIDO] VULN-05 — Sin rate-limiting / contraseña débil
  [CORREGIDO] VULN-08 — Sin límite de tamaño de petición
  [CORREGIDO] VULN-09 — Registro abierto sin verificación de correo
  [CORREGIDO] VULN-10 — Documentación/esquema de la API públicos
  [CORREGIDO] VULN-11 — Excepción no controlada en validación de token
  [CORREGIDO] VULN-13 — Falsificación de métricas de competencia
  [CORREGIDO] VULN-14 — Sesión no invalidada tras cambio de contraseña

==============================================================================
 RESUMEN: VULNERABLE: 0   CORREGIDO: 11   MANUAL: 0   ERROR: 0
==============================================================================
```
*(Nota: VULN-06 fue verificada a nivel de configuración de plataforma Android, VULN-07 mediante el uso de `flutter_secure_storage` en código cliente Flutter, y VULN-12 mediante `pip-audit`).*

---

## 3. Guía de Rotación de Secretos

### 3.1 Rotación de la Clave Criptográfica JWT (`SECRET_KEY`)
1. Genera una clave aleatoria criptográficamente segura de 48 bytes (base64 URL-safe):
   ```powershell
   python -c "import secrets; print(secrets.token_urlsafe(48))"
   ```
2. Abre el archivo `.env` en la raíz del backend:
   ```env
   SECRET_KEY=<NUEVA_CLAVE_GENERADA>
   ```
3. Reinicia el contenedor de la API:
   ```powershell
   docker compose restart api
   ```
4. *Efecto inmediato*: Todas las sesiones activas quedarán automáticamente invalidadas, requiriendo que los residentes inicien sesión nuevamente.

### 3.2 Rotación de Credenciales de Base de Datos MySQL
1. Conéctate al contenedor MySQL con permisos de root:
   ```powershell
   docker compose exec -it db mysql -u root -p
   ```
2. Ejecuta la sentencia de cambio de contraseña:
   ```sql
   ALTER USER 'anestesia_user'@'%' IDENTIFIED BY 'NuevaContrasenaSegura2026*!';
   FLUSH PRIVILEGES;
   ```
3. Actualiza el archivo `.env`:
   ```env
   DATABASE_URL=mysql+pymysql://anestesia_user:NuevaContrasenaSegura2026*!@db:3306/anestesia_db
   MYSQL_PASSWORD=NuevaContrasenaSegura2026*!
   ```
4. Reinicia los servicios:
   ```powershell
   docker compose restart
   ```

---

## 4. Guía de Saneamiento del Historial Git (`git-filter-repo`)

> [!WARNING]
> La rama de trabajo `feature/cusum-seguridad` se ha mantenido libre de claves comprometidas. Sin embargo, en commits históricos previos en la rama `master`, existían referencias a contraseñas y claves por defecto. Si el repositorio va a publicarse en un servidor remoto institucional o público (GitHub / GitLab), debe sanearse el historial.

### Procedimiento Recomendado con `git-filter-repo`:
1. **Instalar la herramienta**:
   ```bash
   pip install git-filter-repo
   ```
2. **Crear archivo de expresiones a reemplazar (`replace.txt`)**:
   ```text
   secreto_anterior_1==>REDACTED_SECRET
   supersecretkey==>REDACTED_SECRET
   ```
3. **Ejecutar el saneamiento sobre una copia limpia del repositorio**:
   ```bash
   git filter-repo --replace-text replace.txt
   ```
4. **Verificar que no queden referencias**:
   ```bash
   git log -S "supersecretkey"
   ```
5. Tras validar que el historial está limpio, realizar un push forzado a la rama remota con autorización del equipo de infraestructura:
   ```bash
   git push origin --force --all
   ```
# Rotación antes de producción

El archivo de configuración local estuvo versionado. La rama actual lo ignora y conserva el archivo local. El historial de Git y los respaldos anteriores conservan lo que ya contenían.

- Genera un SECRET_KEY independiente para producción, de al menos 32 bytes aleatorios. Rotarlo invalida los JWT existentes.
- Rota las contraseñas de MySQL de la aplicación y de administración. Actualiza MYSQL_PASSWORD, MYSQL_ROOT_PASSWORD y las credenciales de DATABASE_URL junto con las cuentas correspondientes de MySQL.
- Revoca cualquier contraseña de aplicación SMTP usada anteriormente. Genera una nueva y guárdala en SMTP_PASSWORD en el entorno del servidor.
- Si se usaron credenciales de servicios adicionales en un archivo versionado, rótalas en sus respectivos sistemas. Limita el acceso a los respaldos.
- Configura HTTPS para la API y la web, la lista explícita de orígenes y los dominios institucionales confirmados. Cierra el acceso público a MySQL en producción.
- Los límites HTTP se mantienen en memoria por proceso. Para varias instancias, usa límites compartidos mediante el proxy o un almacén común.
