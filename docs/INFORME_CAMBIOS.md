# Informe de Cambios y Modernización — AppNestecia v2.0
**Pontificia Universidad Javeriana Cali — Especialización en Anestesiología**  
*Fecha: Noviembre 2026*  
*Rama Git: `feature/cusum-seguridad`*

---

## 1. Resumen Ejecutivo

El presente documento detalla la implementación integral de los requerimientos técnicos, clínicos y de seguridad especificados en la auditoría técnica y en la matriz de curvas de aprendizaje CUSUM (`Matriz_CUSUM_PUJC_1.xlsx`).

Las intervenciones cubren:
1. **Seguridad y Pentest**: Remediación total de las 14 vulnerabilidades identificadas (VULN-01 a VULN-14), con validación automatizada mediante `tools/validar_hallazgos.py` (11/11 corregidas en backend, más remediaciones de cliente y transporte).
2. **Base de Datos (MySQL 8)**: Migración estructurada (`scripts/migrations/002_cusum.sql`) sin pérdida de datos preexistentes, agregando soporte relacional para intentos individuales de procedimientos, parámetros CUSUM y tokens criptográficos.
3. **Motor Matemático CUSUM**: Implementación del modelo matemático CUSUM institucional, validado mediante suite de pruebas unitarias (`tests/test_cusum.py`) pasando el 100% de los vectores de prueba oficiales.
4. **Frontend Flutter**: Modernización de pantallas (F1: Registro, F2: Dashboard con 9 indicadores dinámicos, F3: Perfil con datos reales, F4: Registro con intentos y técnicas, F5: Histórico con 3 filtros combinables, F6: Curvas CUSUM interactivas con `fl_chart`).
5. **Configuración de Plataformas**: Configuración de emulador Android (Android Studio / VS Code) con política de seguridad estricta para HTTP en claro únicamente en builds debug, y actualización de configuración iOS 27.0.

---

## 2. Decisiones Clínicas y de Diseño Aplicadas (D1 – D6)

| Código | Decisión | Detalle de Implementación |
| :--- | :--- | :--- |
| **D1** | **Unicidad de Usuario y Correo** | El registro y recuperación de contraseña devuelven respuestas genéricas idénticas ante cuentas existentes o no existentes, mitigando ataques de enumeración (VULN-04). |
| **D2** | **Dominios de Correo Permitidos** | Se implementó la variable de entorno `ALLOWED_EMAIL_DOMAINS`. En desarrollo local se permite cualquier correo válido; en producción se restringe a dominios institucionales (`javerianacali.edu.co`). |
| **D3** | **9 Indicadores Dinámicos en Dashboard** | Se calculan dinámicamente sobre la tabla `procedure_attempts` (excluyendo registros legacy) mediante la fórmula: $\text{Tasa de Éxito} = \frac{\text{Éxitos}}{\text{Total Intentos}} \times 100\%$. Inician en 0% si no hay registros. |
| **D4** | **Técnicas en Línea Arterial e IOT** | La línea arterial soporta selección de técnica (Anatómica $\to$ `arterial_anatomica`, Ecoguiada $\to$ `arterial_ecoguiada`). La intubación orotraqueal soporta Directa $\to$ `iot_directa` e Indirecta $\to$ `iot_indirecta`. |
| **D5** | **Migración de Usuarios Preexistentes** | Los usuarios existentes en la base de datos previa a la migración se marcaron automáticamente con `email_verified = 1` para no interrumpir el acceso a cuentas activas. |
| **D6** | **Campos de Perfil Profesional** | La pantalla de perfil y los modelos backend exponen `especializacion` (por defecto "Anestesiología"), `fecha_ingreso` y rol institucional. |

---

## 3. Detalle de Fases Implementadas

### Fase A — Respaldo y Protección de Datos
- Se creó una copia de seguridad física completa del proyecto en:  
  `C:\Users\Anne\Desktop\universidad\AppNestecia_backup_20261122_232212`
- Se generó el volcado SQL pre-migración:  
  `db_pre_migration_20261123.sql` (28.4 KB).
- Se preservó íntegro el volumen Docker de MySQL (`anestesia_db_data`), sin ejecutar comandos destructivos (`docker compose down -v`).

### Fase B & C — Remediación de Vulnerabilidades (VULN-01 a VULN-14)
- **VULN-01**: Eliminación de `reset_token` de la respuesta JSON de `POST /auth/forgot-password`. Los tokens se generan criptográficamente (32 bytes), se almacenan como hashes SHA-256 en `password_reset_tokens` con expiración de 15 minutos.
- **VULN-02**: Generación forzosa de `SECRET_KEY` de alta entropía (>= 32 bytes) en `.env`. Validación estricta en `app/core/config.py` que bloquea el arranque si se usa una clave débil conocida.
- **VULN-03**: Restricción de CORS mediante lista blanca explícita (`CORS_ORIGINS`). Prohibición de comodines (`*`) combinados con `allow_credentials=True`.
- **VULN-04**: Respuestas genéricas y tiempos uniformes en autenticación, registro y recuperación de contraseña.
- **VULN-05**: Política de contraseñas robusta (>= 12 caracteres, mayúscula, minúscula, número) y rate limiting con bloqueo temporal de cuenta tras 5 intentos fallidos (HTTP 429).
- **VULN-06**: Restricción de tráfico HTTP en claro (`usesCleartextTraffic`) exclusivamente a compilaciones debug de Android mediante `android/app/src/debug/res/xml/network_security_config.xml`.
- **VULN-07**: Migración de `shared_preferences` a `flutter_secure_storage` con cifrado en Keychain (iOS) y EncryptedSharedPreferences (Android).
- **VULN-08**: Middleware de limitación de tamaño de petición HTTP (1 MB máximo, respuesta HTTP 413) y validación de firma digital base64 (< 200 KB).
- **VULN-09**: Verificación de correo electrónico obligatoria (`email_verified = 0` por defecto en nuevos registros, token hash en tabla `email_verification_tokens`, endpoint `GET /auth/verify-email`).
- **VULN-10**: Deshabilitación de Swagger UI (`/docs`), ReDoc (`/redoc`) y OpenAPI JSON (`/openapi.json`) salvo que `ENABLE_DOCS=true` esté explícitamente configurado.
- **VULN-11**: Manejo controlado de excepciones en tokens JWT (rechazo de `sub` no numérico con HTTP 401 en lugar de 500) y manejador global de excepciones no controladas.
- **VULN-12**: Reemplazo de librería desactualizada `python-jose` por `PyJWT >= 2.8.0`, y actualización de `cryptography` y `python-multipart`. Auditoría `pip-audit` con 0 vulnerabilidades.
- **VULN-13**: Validación semántica de registros clínicos ($0 \le \text{éxitos} \le \text{intentos}$, $\text{intentos} \ge 1$, máximo 20 intentos por procedimiento).
- **VULN-14**: Invalidación de sesiones activas al cambiar contraseña mediante el campo `token_version` en `users` y claim `tv` en el JWT. Se habilitó el endpoint `POST /auth/logout-all`.

### Fase D — Base de Datos MySQL 8
- Creación de tabla `procedure_types` para catalogar los 12 procedimientos de la matriz institucional con sus parámetros matemáticos ($p_0, p_1, \alpha, \beta, s, H_0, H_1$), criterios de éxito, fallo y definición.
- Creación de tabla `procedure_attempts` para modelar de forma relacional cada intento realizado por un residente en un caso quirúrgico.
- Creación de tablas de seguridad: `password_reset_tokens` y `email_verification_tokens`.
- Adaptación de tabla `procedures`: campos `firma_nombre` (obligatorio), `legacy` (booleano), `intentos` y `exitos` ahora nulables para permitir casos desglosados.
- Vistas actualizadas: `v_procedure_history` y `v_procedure_full`.

### Fase E — Motor Matemático CUSUM y Endpoints
- Módulo `app/core/cusum.py`:
  - $P = \ln(p_1 / p_0)$
  - $Q = \ln((1 - p_0) / (1 - p_1))$
  - $s = \frac{Q}{P + Q}$
  - $a = \ln((1 - \beta) / \alpha)$, $b = \ln((1 - \alpha) / \beta)$
  - $H_1 = \frac{a}{P + Q}$, $H_0 = -\frac{b}{P + Q}$
  - Para cada intento $i$: $X_i = 1 - \text{éxito}_i$, $\text{CUSUM}_i = \text{CUSUM}_{i-1} + (X_i - s)$
  - Detección de primer cruce: $n_{\text{cruce } H_0}$ (competencia) y $n_{\text{cruce } H_1}$ (alerta).
- Endpoints implementados en `app/routers/procedures.py`:
  - `GET /procedure-types`: Catálogo completo de procedimientos con indicadores de validez analítica.
  - `POST /procedures`: Creación de registros quirúrgicos con items/intentos desglosados y validación de evaluador.
  - `GET /procedures`: Listado histórico con filtros combinables (`procedure_type`, `grupo_quirurgico`, `evaluador`, `fecha`).
  - `GET /cusum/me` (y `/procedures/cusum/data`): Trayectorias CUSUM por procedimiento para el residente autenticado.
  - `GET /procedures/metrics/me`: Métricas dinámicas para los 9 indicadores del Dashboard.

### Fase F — Frontend Flutter
- **F1 (Registro de Estudiante)**: Validación en tiempo real de política de contraseñas y flujo de verificación de correo electrónico.
- **F2 (Dashboard)**: Nombre y apellido real del residente autenticado en cabecera, ocultación de botón y pestaña de chat, 9 indicadores circulares dinámicos (`percent_indicator`) con valores iniciales en 0% y recarga automática.
- **F3 (Perfil)**: Despliegue de datos reales obtenidos de `GET /auth/me`, edición de perfil con `PATCH /auth/me`, y cierre de sesión seguro.
- **F4 (Registro de Procedimientos)**: Formulario con selector de intentos individuales (stepper 1 a 20), switches de éxito/fallo por intento, técnica quirúrgica (directa/indirecta, anatómica/ecoguiada), y campo obligatorio de docente evaluador (`firma_nombre`).
- **F5 (Histórico de Procedimientos)**: 3 filtros combinables (Grupo de intervención mediante bottom sheet, Evaluador mediante búsqueda por texto, Fecha mediante DatePicker), ordenamiento cronológico reversible, soporte de badges para registros legacy y visualización completa del desglose de intentos.
- **F6 (Pantalla CUSUM)**: Selector dinámico de procedimientos activos, gráfica interactiva con `fl_chart`, líneas horizontales de control $H_0$ y $H_1$, badges de estado (Competente, Alerta, En formación, Parámetros pendientes), notificación del procedimiento en que ocurrió el cruce, y gestión de excepciones clínicas ("Criterios por definir" para máscara laríngea, "Parámetros pendientes de definición" para CVC y bloqueo regional).

### Fase G — Plataformas y Entorno de Desarrollo
- **G1 (Android Studio / Emulador)**: Configuración en `config/dev.json` con `API_BASE_URL=http://10.0.2.2:8000`, script automatizado `tools/run_emulador.ps1`, configuración de lanzamiento `.vscode/launch.json`, y aislamiento de tráfico claro en `android/app/src/debug/`.
- **G2 (iOS 27)**: Actualización de deployment target a 27.0 en `ios/Podfile`, `project.pbxproj` y `AppFrameworkInfo.plist`, con documentación exhaustiva en `docs/IOS_27.md`.

---

## 4. Matriz de Archivos Modificados y Creados

| Archivo | Tipo | Descripción del Cambio |
| :--- | :---: | :--- |
| `app/core/config.py` | Modificado | Validación de entropía de `SECRET_KEY`, configuración CORS, SMTP, docs. |
| `app/core/security.py` | Modificado | Migración a PyJWT, hash de tokens de reseteo y verificación de correo. |
| `app/core/cusum.py` | **Creado** | Motor analítico CUSUM, cálculo de $s, H_0, H_1$, trayectorias y estados. |
| `app/models/user.py` | Modificado | Columnas de verificación de correo, control de intentos fallidos y bloqueo. |
| `app/models/procedure.py` | Modificado | Tablas `procedure_types`, `procedure_attempts`, `password_reset_tokens`, etc. |
| `app/routers/auth.py` | Modificado | Remediación VULN-01, 04, 05, 09, 14; endpoints de verificación y reseteo. |
| `app/routers/procedures.py` | Modificado | Endpoints `/procedure-types`, `/procedures`, `/cusum/me`, `/metrics/me`. |
| `app/schemas/user.py` | Modificado | Esquemas de validación de contraseña robusta y perfil de usuario. |
| `app/schemas/procedure.py` | Modificado | Esquemas CUSUM, creación desglosada y validación VULN-13. |
| `app/main.py` | Modificado | Middleware de límite de tamaño (VULN-08), CORS estricto y rutas. |
| `scripts/migrations/002_cusum.sql` | **Creado** | Script SQL idempotente de migración y semilla de parámetros institucionales. |
| `scripts/init.sql/init.sql` | Modificado | Esquema inicial completo alineado a v2.0. |
| `tests/test_cusum.py` | **Creado** | Pruebas unitarias de vectores matemáticos CUSUM (8 tests pasando). |
| `tools/validar_hallazgos.py` | Modificado | Suite de validación de seguridad (11/11 verificaciones aprobadas). |
| `tools/crear_usuario_prueba.py` | **Creado** | Utilidad para creación y verificación rápida de usuarios de desarrollo. |
| `tools/run_emulador.ps1` | **Creado** | Script PowerShell para arranque y ejecución en emulador Android. |
| `config/dev.json` | **Creado** | Configuración de variables de entorno para emulador Android (`10.0.2.2`). |
| `.vscode/launch.json` | **Creado** | Perfil de depuración para Android Studio y VS Code. |
| `lib/services/api_service.dart` | Modificado | Migración a `flutter_secure_storage`, nuevos métodos API y soporte de entorno. |
| `lib/main.dart` | Modificado | Inicialización segura y validación de token en arranque. |
| `lib/student_registration_screen.dart` | Modificado | Validación de política de contraseñas y modal de verificación de correo. |
| `lib/dashboard.dart` | Modificado | 9 indicadores dinámicos, nombre real, chat deshabilitado. |
| `lib/profile.dart` | Modificado | Carga y edición de perfil real, logout seguro. |
| `lib/Register.dart` | Modificado | Registro de intentos individuales (1-20), técnicas y firma de evaluador. |
| `lib/history.dart` | Modificado | 3 filtros combinables (grupo, evaluador, fecha), detalle expandible. |
| `lib/cusum.dart` | Modificado | Gráficas interactivas con `fl_chart`, líneas $H_0/H_1$, estados y cruces. |
| `lib/settings_page.dart` | Modificado | Cierre de sesión real con redirección a login, perfil dinámico. |
| `lib/forgot_password.dart` | Modificado | Eliminación de fuga de token, política de contraseñas. |
| `test/widget_test.dart` | Modificado | Prueba de widgets verificando inicialización de los 9 indicadores en 0%. |
| `android/app/src/debug/...` | **Creado** | Reglas de seguridad de red para permitir HTTP en emulador solo en debug. |
| `ios/Podfile` | **Creado** | Configuración iOS con platform 27.0. |
| `docs/INFORME_CAMBIOS.md` | **Creado** | Informe general de cambios y decisiones técnicas. |
| `docs/PRUEBAS_MANUALES.md` | **Creado** | Guía de verificación paso a paso para pruebas funcionales y de QA. |
| `docs/SEGURIDAD.md` | **Creado** | Matriz de vulnerabilidades, guía de rotación y saneamiento de historial. |
| `docs/IOS_27.md` | **Creado** | Instrucciones de compilación y compatibilidad para iOS 27 en entorno macOS. |
