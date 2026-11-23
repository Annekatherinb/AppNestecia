# Guía de Pruebas Manuales — AppNestecia v2.0
**Pontificia Universidad Javeriana Cali — Especialización en Anestesiología**  
*Fecha: Noviembre 2026*  
*Entorno de Pruebas: Backend en Docker (`http://localhost:8000`) y Frontend Flutter en Emulador Android (`http://10.0.2.2:8000`)*

---

## 1. Requisitos Previos y Levantamiento del Entorno

### 1.1 Iniciar los Contenedores de Base de Datos y Backend
Desde la terminal en el directorio raíz del proyecto (`C:\Users\Anne\Desktop\universidad\AppNestecia`):
```powershell
docker compose up -d
```
Verifica que ambos contenedores estén saludables:
```powershell
docker compose ps
```
Salida esperada:
```
NAME            IMAGE           COMMAND                  SERVICE   STATUS
anestesia_api   appnestecia-api "uvicorn app.main:ap…"   api       Up (healthy)
anestesia_db    mysql:8.0       "docker-entrypoint.s…"   db        Up (healthy)
```

### 1.2 Monitoreo de Logs en Tiempo Real (Para lectura de Tokens)
En desarrollo local sin servidor SMTP activo, los tokens criptográficos de verificación de correo y recuperación de contraseña se emiten por los logs de la API:
```powershell
docker compose logs -f api
```

---

## 2. Flujo 1: Registro de Estudiante y Verificación de Correo (F1 / VULN-09)

1. **Abrir la Aplicación en el Emulador**:
   - En la pantalla de inicio de sesión (`LoginScreen`), presiona el botón **"Registrarse"** o **"Crear cuenta de estudiante"**.
2. **Diligenciar el Formulario de Registro**:
   - **Nombre**: `Carlos`
   - **Apellido**: `Gómez`
   - **Nombre de usuario**: `cgomez_residente`
   - **Correo institucional**: `cgomez@javerianacali.edu.co`
   - **Contraseña**: Ingresa primero `123456` para verificar que el sistema rechaza contraseñas débiles (alerta de política: mínimo 12 caracteres, mayúscula, minúscula y número).
   - Corrige la contraseña ingresando una robusta: `Javeriana2026*!`
3. **Enviar Registro**:
   - Presiona **"Crear Cuenta"**.
   - Aparece un modal indicando: *"Se ha enviado un token de verificación a tu correo institucional"*.
4. **Obtener el Token de Verificación**:
   - Observa la terminal con los logs de Docker (`docker compose logs --tail=20 api`):
     ```
     [DEV EMAIL SIMULATION] Verification token for user cgomez_residente: 7a8f9c2d1e0b...
     ```
   - Alternativamente, si usas la utilidad automatizada:
     ```powershell
     python tools/crear_usuario_prueba.py
     ```
5. **Verificar e Iniciar Sesión**:
   - Pega el token recibido en el campo correspondiente y confirma.
   - La pantalla confirmará la verificación exitosa y redirigirá al inicio de sesión.
   - Ingresa con usuario `cgomez_residente` y contraseña `Javeriana2026*!`.

---

## 3. Flujo 2: Dashboard con 9 Indicadores Dinámicos (F2 / D3)

1. **Verificación Inicial (Cuenta Nueva)**:
   - Al ingresar al Dashboard, observa la cabecera: debe desplegar el saludo con el nombre real: *"Hola, Carlos Gómez"*.
   - Observa la cuadrícula de botones de acceso:
     - Debe contener únicamente: **Cusum**, **Histórico** y **Registro**.
     - El botón de Chatbot debe permanecer **oculto**.
   - En la barra de navegación inferior, solo deben existir las pestañas **Inicio** y **Config**.
2. **Verificación de los 9 Indicadores**:
   - Observa la sección *"Resultados (Tasa de Éxito)"*.
   - Deben desplegarse exactamente 9 indicadores circulares:
     1. *IOT directa*
     2. *IOT indirecta*
     3. *IOT nasotraqueal*
     4. *Máscara laríngea*
     5. *Anestesia raquídea*
     6. *Catéter epidural*
     7. *Línea art. anatómica*
     8. *Línea art. ecoguiada*
     9. *Catéter venoso central*
   - Todos los indicadores deben marcar inicialmente **`0%`**.
   - Presiona el icono de refrescar en la esquina de la sección para confirmar que la recarga dinámica funciona de forma fluida.

---

## 4. Flujo 3: Registro de Procedimientos Quirúrgicos (F4 / D4)

1. **Acceder a la Pantalla de Registro**:
   - Desde el Dashboard, pulsa el botón **"Registro"** (o desde Histórico pulsa *"Nuevo registro"*).
2. **Completar Datos Generales del Caso**:
   - **Grupo poblacional**: Selecciona *"Adulto"*.
   - **Tipo de cirugía**: Selecciona *"Cirugía Programada"*.
   - **Grupo quirúrgico**: Selecciona *"Cirugía general"*.
3. **Registrar Intentos y Técnicas**:
   - **Procedimiento 1 (Intubación Orotraqueal)**:
     - Marca el switch de *"Intubación Orotraqueal"*.
     - En el selector de técnica, escoge *"Laringoscopia Directa"*.
     - En el contador de intentos, ajusta a `2` intentos.
     - Marca el resultado como *"Éxito"*.
   - **Procedimiento 2 (Línea Arterial)**:
     - Marca el switch de *"Línea Arterial"*.
     - En el selector de técnica, escoge *"Ecoguiada"*.
     - Ajusta intentos a `1`.
     - Marca resultado como *"Éxito"*.
   - **Procedimiento 3 (Catéter Venoso Central)**:
     - Marca el switch de *"Catéter Venoso Central"*.
     - Ajusta intentos a `1`.
     - Marca resultado como *"Éxito"*.
4. **Validación de Docente Evaluador y Firma**:
   - Intenta presionar *"Guardar Registro"* dejando vacío el nombre del evaluador.
   - Verifica que el sistema bloquea el guardado exigiendo el nombre del docente evaluador.
   - En el campo *"Nombre del Evaluador"*, escribe: `Dra. Patricia Ortiz`.
   - Agrega un comentario opcional: *"Excelente técnica ecoguiada y control hemodinámico"*.
   - Dibuja un trazo en el recuadro de firma digital.
5. **Guardar y Verificar**:
   - Pulsa **"Guardar Registro"**.
   - El sistema guardará el caso y regresará al Dashboard.
   - Observa que los indicadores de *IOT directa*, *Línea art. ecoguiada* y *Catéter venoso central* se actualizan inmediatamente reflejando **`100%`** de éxito.

---

## 5. Flujo 4: Histórico de Procedimientos con Filtros Combinables (F5)

1. **Acceder a Histórico**:
   - Desde el Dashboard, pulsa el botón **"Histórico"**.
2. **Inspección de Registros**:
   - El procedimiento recién guardado aparecerá de primero con su código asignado (ej: `PROC001`), grupo quirúrgico *"Cirugía general"*, tipo de cirugía, evaluador `Dra. Patricia Ortiz` y fecha/hora.
   - Toca la tarjeta para desplegar el acordeón de detalle:
     - Verifica que se visualizan los 3 intentos con sus nombres, técnica, intentos y badge verde *"Éxito"*.
     - Si hay procedimientos previos de versiones anteriores, verifica que portan el badge discreto `[Legacy]`.
3. **Prueba de Filtro 1 (Grupo de Intervención)**:
   - Pulsa el botón *"Grupo intervención"*.
   - En la lista modal emergente busca y selecciona *"Cirugía general"*.
   - La lista se actualiza mostrando solo los registros de este grupo. Aparece un chip *"Grupo: Cirugía general"* con icono de cerrar.
4. **Prueba de Filtro 2 (Búsqueda por Evaluador)**:
   - En el campo de texto superior *"Buscar por evaluador (docente)..."*, escribe `Patricia`.
   - La lista mantendrá únicamente el registro evaluado por la Dra. Patricia Ortiz.
   - Escribe un nombre inexistente (ej: `Inexistente`) y comprueba que la pantalla muestra el estado vacío: *"No hay procedimientos que coincidan con los filtros"*.
5. **Prueba de Filtro 3 (Fecha Específica)**:
   - Pulsa el botón *"Fecha específica"*.
   - Selecciona en el calendario la fecha de hoy.
   - Comprueba que los 3 filtros funcionan simultáneamente (Grupo + Evaluador + Fecha).
6. **Limpieza de Filtros**:
   - Pulsa el botón *"Limpiar todo"*.
   - Todos los filtros se restablecen y se despliegan nuevamente todos los registros del usuario.
7. **Orden Cronológico**:
   - Pulsa el botón de ordenamiento en la AppBar ($\downarrow / \uparrow$) para alternar entre orden descendente (más recientes primero) y ascendente.

---

## 6. Flujo 5: Curvas de Aprendizaje CUSUM (F6)

1. **Acceder a la Pantalla CUSUM**:
   - Desde el Dashboard, pulsa el botón **"Cusum"**.
2. **Navegación entre Procedimientos**:
   - En la barra horizontal superior, desliza entre los chips de procedimientos:
     - *Intubación orotraqueal – Directa*
     - *Intubación orotraqueal – Indirecta*
     - *Intubación nasotraqueal*
     - *Máscara laríngea*
     - *Anestesia subaracnoidea (raquídea)*
     - *Catéter epidural*
     - *Línea arterial – Anatómica*
     - *Línea arterial – Ecoguiada*
     - *Catéter venoso central*
     - *Bloqueo regional*
3. **Inspección de Gráfica y Líneas Horizontales**:
   - Selecciona *Intubación orotraqueal – Directa*.
   - Comprueba que la gráfica despliega:
     - Puntos acumulados en la trayectoria.
     - Línea discontinua verde inferior correspondiente al límite institucional $H_0$ (Competencia).
     - Línea discontinua roja superior correspondiente al límite institucional $H_1$ (Alerta).
     - Badge de estado superior: *"En formación"*, *"Competente"* o *"Alerta"*.
     - Leyenda explicativa en la parte inferior.
4. **Verificación de Excepciones Clínicas Institucionales**:
   - **Catéter venoso central (CVC)**:
     - Selecciona *Catéter venoso central*.
     - Verifica que la pantalla **NO** dibuja una curva inválida, sino que muestra una tarjeta informativa clara:
       > **"Parámetros pendientes de definición"**  
       > *"Este procedimiento no cuenta con parámetros analíticos validados en el protocolo institucional actual (p₀ ≥ p₁)..."*
   - **Bloqueo regional**:
     - Selecciona *Bloqueo regional*.
     - Verifica que muestra igualmente *"Parámetros pendientes de definición"*.
   - **Máscara laríngea**:
     - Selecciona *Máscara laríngea*.
     - En la sección inferior de criterios institucionales, verifica que el campo de criterios de éxito muestra en cursiva:
       > **"Criterios por definir"**
5. **Verificación del Parámetro $s$ y Cruce de Límites**:
   - Verifica en la tarjeta de parámetros que los valores de $p_0, p_1, s, H_0, H_1$ coinciden con la matriz oficial (para IOT directa: $s = 0.0724, H_0 = -2.941, H_1 = +2.941$).

---

## 7. Flujo 6: Perfil de Usuario y Cierre de Sesión Seguro (F3 / Settings)

1. **Acceder a la Pantalla de Perfil**:
   - Toca el avatar de usuario en la cabecera del Dashboard o pulsa la pestaña **Config** $\to$ **Perfil**.
2. **Visualizar y Editar Datos**:
   - Comprueba que se despliegan: Nombre, Apellido, Correo electrónico, Especialización (*"Anestesiología"*) y Fecha de ingreso.
   - Pulsa el botón de editar, modifica el apellido o teléfono y pulsa guardar.
   - Verifica que los cambios persisten mediante `PATCH /auth/me`.
3. **Cierre de Sesión**:
   - En la pantalla de Configuración, pulsa el botón rojo **"Cerrar sesión"**.
   - Confirma el diálogo de seguridad.
   - Verifica que el token de `flutter_secure_storage` se destruye y la app redirige limpiamente a la pantalla de Login.
   - Intenta presionar el botón *"Atrás"* del sistema Android: comprueba que no es posible regresar al Dashboard sin autenticarse nuevamente.

---

## 8. Procedimiento de Verificación y Restauración de Respaldo

En caso de requerir volver la base de datos a su estado original previo a las migraciones:
1. Asegúrate de tener los contenedores corriendo:
   ```powershell
   docker compose ps
   ```
2. Ejecuta la restauración del dump SQL generado durante la Fase A:
   ```powershell
   Get-Content "C:\Users\Anne\Desktop\universidad\AppNestecia\db_pre_migration_20261123.sql" | docker compose exec -T db mysql -u root -p"AppNesteciaRoot2026*" anestesia_db
   ```
3. Verifica la integridad de las tablas originales:
   ```powershell
   docker compose exec -T db mysql -u root -p"AppNesteciaRoot2026*" -e "USE anestesia_db; SHOW TABLES;"
   ```
