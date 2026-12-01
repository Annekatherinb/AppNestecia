# Pruebas manuales de AppNestecia

## Preparación

Desde PowerShell, en la raíz del proyecto:

~~~powershell
docker compose up -d --build
docker compose ps
curl.exe --fail http://localhost:8000/
flutter pub get
flutter emulators --launch Medium_Phone_API_37.0
flutter devices
flutter run -d emulator-5554 --dart-define-from-file=config/dev.json
~~~

Sustituye el identificador del emulador si Flutter muestra otro. Si Android Studio indica falta de espacio, libera al menos 12 GB. Si Flutter pide soporte de enlaces simbólicos, abre la configuración con Start-Process ms-settings:developers y activa el Modo para desarrolladores.

Para otra base MySQL que ya tenga el modelo v2, con el respaldo verificado, aplica también la migración idempotente 003. En la base local revisada ya se aplicó.

~~~powershell
Get-Content -Raw scripts/migrations/003_verification_attempts.sql | docker compose exec -T db sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" exec mysql --user=root anestesia_db'
~~~

Para Chrome, incluye http://localhost:5000 en CORS_ORIGINS y ejecuta:

~~~powershell
docker compose up -d --force-recreate api
flutter run -d chrome --web-port 5000 --dart-define=API_BASE_URL=http://localhost:8000
~~~

## Verificación sin correo

1. Con ENV=development y SMTP_HOST vacío, registra una cuenta A. Usa una contraseña nueva de al menos 12 caracteres, con mayúscula, minúscula y número.
2. Comprueba que se abra **Verifica tu correo**, con un campo para el código y el botón **Reenviar código**.
3. Busca el código más reciente para tu dirección en el log local. Mantenlo fuera de capturas e informes.

   ~~~powershell
   docker compose logs --since 15m api | Select-String -SimpleMatch '[DEV-MAIL]'
   ~~~

4. Introduce el código y pulsa **Activar cuenta**. La segunda vez debe rechazarse. Si introduces cinco códigos incorrectos antes de activar una cuenta, solicita un código nuevo. Un segundo reenvío inmediato debe quedar bloqueado.
5. Si necesitas activar una cuenta sin usar el código, ejecuta uno de estos comandos de desarrollo con tu correo o usuario:

   ~~~powershell
   docker compose exec -T api python -m tools.verificar_usuario --usuario residente_prueba
   docker compose exec -T api python -m tools.verificar_usuario --email residente@example.com
   ~~~

6. Repite el registro con el mismo usuario o correo. Debe abrirse el mismo diálogo. Crea una cuenta B con otro usuario y correo. Prueba un código de estudiante vacío y otro que coincida con el de A.

## Gmail cuando tengas acceso

1. Activa la verificación en dos pasos de Google.
2. Genera una contraseña para AppNestecia en **Contraseñas de aplicación**. [Ayuda de Google](https://support.google.com/accounts/answer/185833?hl=es)
3. En el archivo .env del servidor, configura SMTP_HOST=smtp.gmail.com, SMTP_PORT=587, tu remitente en SMTP_USER y MAIL_FROM, y la contraseña de aplicación en SMTP_PASSWORD sin espacios.

~~~powershell
docker compose up -d --force-recreate api
docker compose exec -T api python -m tools.probar_smtp destinatario@example.com
~~~

## Sesión, perfil y actividad clínica

1. Inicia sesión como A. Compara el nombre del inicio con **Perfil**. Verifica nombre, apellido, código, correo, especialización y fecha de ingreso. Los datos ausentes deben mostrarse con un guion.
2. Abre **Registro**. Todos los procedimientos deben empezar en **No**. Marca IOT, línea arterial y CVC. Cada uno debe mostrar su propia técnica, intentos y resultado. Devuelve uno a **No** y comprueba que los demás conservan su selección.
3. Registra una IOT directa exitosa con los datos quirúrgicos, el nombre y la firma del evaluador. Registra otra fallida. Si A no tenía registros, el indicador debe pasar de 0 % a 100 % y luego a 50 %. Los demás indicadores deben mantener sus valores.
4. En **Histórico**, revisa el identificador PROC, los datos quirúrgicos, la técnica, los intentos y el resultado. Combina grupo, fecha y un fragmento del evaluador con otro uso de mayúsculas. Si tienes un caso previo a la migración, revisa su etiqueta de legado.
5. En **CUSUM**, verifica que la curva de IOT acumule los puntos con H0 y H1 visibles. Revisa el aviso de parámetros pendientes en CVC y de criterios por definir en máscara laríngea.
6. Cierra y abre la app. Comprueba que la sesión válida se restaure. Cierra sesión desde Perfil y confirma que Atrás no permite volver al inicio. Entra como B y comprueba que no vea los casos, indicadores ni curvas de A. Vuelve a A y confirma que sus casos persistan.
7. Desde el login, pulsa **Olvidé mi contraseña**. Usa el token recibido por correo o el log local [DEV-MAIL] de recuperación. Cambia la contraseña. La anterior debe dejar de funcionar y una sesión previa debe volver al login al hacer una consulta.

## Comandos de verificación

~~~powershell
python -m pip install -r requirements.txt pytest httpx
python -m pytest -q --show-capture=no
flutter test --dart-define=API_BASE_URL=https://example.invalid
flutter analyze --no-fatal-infos
flutter build apk --debug --dart-define-from-file=config/dev.json
~~~

Para iOS usa un Mac con Xcode y el SDK requerido por el proyecto. [Guía de iOS](IOS_27.md)

## Revisión V3

1. Ejecuta `docker compose exec api python tools/probar_smtp.py --to TU_DIRECCION`. Comprueba en Outlook la bandeja principal, correo no deseado y el nombre visible appNestesia. Este correo de prueba no activa una cuenta.
2. Registra una cuenta nueva y escribe en la app el código recibido antes de 15 minutos. Un correo ya verificado puede recibir una respuesta genérica al reenviar sin que se genere otro código.
3. En Configuración cambia el idioma a English y el tema a Oscuro. Abre Inicio y Perfil y comprueba la persistencia tras cerrar y abrir la app.
4. Pulsa Instrucciones de uso. Prueba «¿Cómo registro un caso?», «¿Cómo voy en epidural?», «what is CUSUM?» y «why is my indicator 0?». Repite sin red y revisa Reintentar.
