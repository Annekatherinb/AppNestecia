# Informe de revisión de AppNestecia

25 de noviembre de 2026 · Rama `fix/tokens-revision`

## Lista de verificación

Cuando un punto comprende backend e interfaz, el estado indica si se pudo verificar el punto completo. Las pruebas de API aisladas usan FastAPI TestClient y SQLite temporal. La comprobación de registro, activación y sesión también se ejecutó por HTTP contra Docker con MySQL.

| # | Funcionalidad | Resultado | Evidencia |
|---|---|---|---|
| 1 | Registro pendiente y diálogo único | FUNCIONA | Docker devolvió 201 y únicamente `message`. La prueba de widget verifica «Verifica tu correo», el campo de código y el reenvío. |
| 2 | Duplicados, código de estudiante y política de contraseña | FUNCIONA | Docker confirmó respuesta 201 idéntica y dos cuentas con el mismo código. Pytest comprobó usuario/correo duplicados, código vacío y contraseña débil con 422. MySQL conserva los índices únicos de usuario y correo. |
| 3 | Entrega de código | FUNCIONA en desarrollo · NO PROBADO SMTP real | Docker emitió `[DEV-MAIL]` y el código activó la cuenta. La herramienta activó una segunda cuenta y se negó en producción. El diagnóstico sin SMTP indicó «SMTP no configurado». Pytest simuló 535, red y TLS. |
| 4 | Verificación, expiración, reenvío e intentos | FUNCIONA | Pytest comprobó vencimiento, uso único, cinco fallos y 429 por minuto y hora. MySQL aceptó dos aplicaciones consecutivas de la migración 003. |
| 5 | Login, bloqueo y reinicio de contador | FUNCIONA | Docker confirmó 403 antes de verificar y JWT tras activar. Pytest confirmó 401, bloqueo por cuenta, límite por IP y reinicio de intentos. |
| 6 | Recuperación y revocación de sesión | FUNCIONA en API · NO PROBADO en interfaz | Pytest verificó respuesta genérica, recuperación por log, hash, invalidación del token anterior, cambio de contraseña y 401 de la sesión previa. |
| 7 | JWT rechazados y revocación | FUNCIONA | Pytest rechazó firma ajena, expiración, `sub` inválido y versión ausente o distinta. Docker devolvió 401 luego de cerrar todas las sesiones. |
| 8 | Sesión segura, reapertura, 401 y logout en Flutter | FUNCIONA con almacenamiento simulado · NO PROBADO en dispositivo | Flutter verificó que un 401 borra el JWT y el perfil, y que una respuesta tardía de otra cuenta se descarta. Falta la reapertura y el cierre de sesión en un dispositivo. |
| 9 | Perfil y nombre del inicio | FUNCIONA en API · NO PROBADO en interfaz | Dos perfiles de Docker devolvieron datos de la cuenta autenticada. Falta comparar todas las pantallas con un usuario real de prueba. |
| 10 | Chat oculto y navegación de inicio | NO PROBADO | Falta recorrer las pantallas. |
| 11 | Estado independiente de cada procedimiento | NO PROBADO | Falta usar el formulario con varias selecciones y devolver una a «No». |
| 12 | Técnicas de IOT, línea arterial y CVC | FUNCIONA en API · NO PROBADO en interfaz | Pytest guardó las técnicas de IOT, línea arterial y CVC, rechazó técnicas incompatibles y distinguió los indicadores de las dos técnicas arteriales. Falta interactuar con los tres selectores. |
| 13 | Evaluador, firma y atomicidad | FUNCIONA en API | Pytest exigió evaluador y firma. Guardó un caso con tres intentos y verificó cero filas ante un fallo de inserción simulado. |
| 14 | Validación de resultados, tipos, límites y firma | FUNCIONA en API | Pytest comprobó resultados/intentos fuera de rango, tipos desconocidos/inactivos, duplicados, máximo de elementos, comentarios, PNG e HTTP 413 en una carga por fragmentos. |
| 15 | Catálogo de procedimientos | FUNCIONA en API · NO PROBADO en interfaz | TestClient consultó catálogo con sesión y obtuvo solo tipos activos. El formulario consulta ese endpoint. Falta verificar la carga y el reintento en pantalla. |
| 16 | Histórico, detalle y legado | FUNCIONA en API para casos nuevos · NO PROBADO legado e interfaz | Pytest comprobó código PROC, evaluador y elementos del caso. Falta revisar la presentación de un caso legado. |
| 17 | Filtros combinables | FUNCIONA en API · NO PROBADO en interfaz | Pytest combinó grupo, fecha y evaluador parcial con mayúsculas diferentes. |
| 18 | Persistencia y aislamiento | FUNCIONA en API para aislamiento · NO PROBADO reapertura | Pytest devolvió lista vacía y 404 a B al consultar los casos de A. Falta cerrar y reabrir la app y volver a entrar. |
| 19 | Nueve porcentajes por tipo | FUNCIONA en API · NO PROBADO servicio completo en interfaz | Pytest comprobó nueve valores calculados. La prueba existente de Flutter muestra nueve círculos vacíos con datos de prueba. |
| 20 | Métricas y CUSUM desde la misma fuente | FUNCIONA | Pytest comprobó valores nulos sin intentos y listas vacías en CUSUM para B. Ambos endpoints usan la misma consulta base de intentos propios no legados. |
| 21 | Refresco y reintento de métricas | FUNCIONA en API · NO PROBADO en interfaz | Pytest guardó éxito y fallo y observó 100 % y 50 % solo en IOT directa. Falta guardar desde el formulario y simular error de carga en pantalla. |
| 22 | CUSUM por tipo y precisión | FUNCIONA | Los dos vectores coincidieron exactamente a seis decimales. Se comprobó cruce de H1 en n=7, epidural, curva vacía, un punto, parámetros inválidos y aislamiento. |
| 23 | Gráficas y avisos de CUSUM | NO PROBADO | Falta recorrer las gráficas y comprobar las leyendas con el catálogo de MySQL. |
| 24 | Regresión de seguridad | NO PROBADO completo | Pytest verificó controles de autenticación, tamaño, CORS y configuración de producción. El guion histórico del pentest queda sin ejecutar. `pip-audit -r requirements.txt` indicó que no encontró vulnerabilidades conocidas. Git confirmó que .env se ignora. La revisión de secretos fue limitada a patrones de claves. |
| 25 | Sesión por usuario y rol de registro | FUNCIONA para rutas existentes | Las pruebas de procedimientos, métricas y CUSUM aislaron A de B. Enviar rol admin al registrarse produjo estudiante. El código dispone de `require_role` y la API revisada no expone rutas de docente o administración. |
| 26 | Plataformas | FUNCIONA arranque web y Android debug · NO PROBADO iOS | Chrome sirvió HTTP 200 en el puerto 5000. Gradle ejecutó `:app:assembleDebug` para android-x64 con la URL del emulador. El APK de 92 300 610 bytes se instaló mediante ADB. `am start -W` devolvió `Status: ok` y Android registró la actividad en pantalla. iOS 27.0 figura en Podfile, proyecto Xcode y plist. [Guía para Mac](IOS_27.md) |
| 27 | Entorno de desarrollo | FUNCIONA tras reintento | Flutter resolvió dependencias. Un proceso Gradle bloqueó la caché al principio. El reintento sin conexión avanzó al liberarse el bloqueo. El arranque en frío pasó las comprobaciones de disco e hipervisor y ADB devolvió `sys.boot_completed=1`. El emulador reportó RAM por debajo de la recomendación. |

La API respondió HTTP 200 y MySQL quedó en estado healthy. La suite final de Python pasó 14 pruebas. Flutter pasó 5 pruebas con `flutter test --dart-define=API_BASE_URL=https://example.invalid`. El análisis con `flutter analyze --no-fatal-infos` terminó sin errores ni advertencias y registró 37 avisos informativos.

## Defectos corregidos

| Síntoma | Causa y solución | Prueba |
|---|---|---|
| El registro permitía distinguir cuentas y mostraba fallos internos | Los duplicados devolvían un estado diferente y el cuerpo de éxito incluía datos de entrega. Ahora ambos caminos devuelven el mismo 201 y muestran el mismo diálogo. | Docker y widget. |
| Sin Gmail no se podía activar una cuenta | La verificación usaba un token largo, válido 24 h, y mezclaba entrega con la respuesta. Ahora usa un código de 15 min, contador persistente y registro local solo en desarrollo con SMTP apagado. La herramienta se bloquea en producción. | Docker, MySQL y pytest. |
| El diagnóstico SMTP podía exponer datos de autenticación | El diagnóstico anterior mostraba el diálogo SMTP. El nuevo usa TLS con validación, 10 segundos de espera y errores por categoría. | Ejecución sin SMTP y simulación de 535/red/TLS en pytest. |
| El código de estudiante podía bloquear el registro | MySQL y ORM lo declaraban único. La migración 003 quita ese índice y añade el contador. La 002 solo activa cuentas existentes cuando añade la columna de verificación por primera vez. | Migración 003 ejecutada dos veces y comprobación de índices. |
| Recuperación y sesiones anteriores podían persistir | Existía una ruta de compatibilidad para tokens históricos en plano y la versión del JWT podía faltar. Se usa exclusivamente el hash de la tabla, revocación y validación de todas las reclamaciones. | Pytest y Docker. |
| Flutter seguía en pantallas autenticadas después de un 401 | El cliente de API trataba el 401 como cualquier error. Ahora limpia la sesión y quita las rutas autenticadas cuando expira el token de la sesión actual. | Compilación y análisis. Falta verificación manual de la navegación. |
| Registro inconsistente y CUSUM con acumulación de redondeo | El formulario mantenía una lista fija y el servidor admitía nuevas cabeceras de legado y firmas inválidas. El flujo usa catálogo, técnica validada y PNG obligatorio. CUSUM calcula los límites con precisión completa desde p0, p1, alpha y beta. | Pruebas de catálogo, validación, atomicidad y vectores. |

## Flujos y variables

~~~text
Registro válido o duplicado -> 201 genérico -> Verifica tu correo
Cuenta nueva -> código de 6 dígitos -> SHA-256 en MySQL -> SMTP o DEV-MAIL local
Correo y código -> vigencia de 15 min y hasta 5 fallos -> activar y consumir
Reenvío -> límite por correo e IP -> consumir códigos previos -> emitir otro

Recuperación -> respuesta genérica -> token de 30 min por SMTP o DEV-MAIL local
Restablecimiento -> validar hash y contraseña -> consumir token -> limpiar bloqueo
Cambio, restablecimiento o logout-all -> incrementar versión -> rechazar JWT anteriores
Login -> emitir JWT HS256 de hasta 60 min -> validar sesión con /auth/me
~~~

El servidor lee `SECRET_KEY`, `DATABASE_URL`, `ENV` y `ACCESS_TOKEN_EXPIRE_MINUTES`. Configure `CORS_ORIGINS`, `ALLOWED_EMAIL_DOMAINS`, `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASSWORD` y `MAIL_FROM` según el entorno. Vea [.env.example](../.env.example) y [SEGURIDAD.md](SEGURIDAD.md). En Chrome debug y el emulador, la URL se pasa con `API_BASE_URL`.

## Pendientes y comandos

- SMTP real. Configura la contraseña de aplicación de Gmail y ejecuta `docker compose exec -T api python -m tools.probar_smtp destinatario@example.com`. [Creación de contraseña de aplicación](https://support.google.com/accounts/answer/185833?hl=es)
- Recorrido de interfaz. Usa `flutter run -d emulator-5554 --dart-define-from-file=config/dev.json` o `flutter run -d chrome --web-port 5000 --dart-define=API_BASE_URL=http://localhost:8000` y sigue [PRUEBAS_MANUALES.md](PRUEBAS_MANUALES.md).
- APK debug del emulador. Para repetir la compilación desde Flutter usa `flutter build apk --debug --target-platform android-x64 --dart-define-from-file=config/dev.json`.
- iOS. Ejecuta `flutter build ios --no-codesign --dart-define=API_BASE_URL=https://api.example.com` en Mac con Xcode y el SDK de iOS 27.0. Sustituye la URL de ejemplo. [IOS_27.md](IOS_27.md)
- Producción. Confirma dominios institucionales, rota los secretos y configura HTTPS. Los límites HTTP de autenticación son por proceso.
- Definiciones docentes. Faltan p0/p1 válidos de CVC, parámetros de bloqueo regional y canalización venosa, y criterio de éxito de máscara laríngea.

El respaldo está en `C:\Users\Anne\Desktop\universidad\AppNestecia_backup_20261125_162227`. Se verificó la copia del proyecto y la terminación del volcado `anestesia_db.sql` de 67 829 bytes.
