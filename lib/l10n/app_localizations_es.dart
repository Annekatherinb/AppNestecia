// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get theme => 'Tema';

  @override
  String get language => 'Idioma';

  @override
  String get light => 'Claro';

  @override
  String get dark => 'Oscuro';

  @override
  String get system => 'Sistema';

  @override
  String get settings => 'Configuración';

  @override
  String get login => 'Entrar';

  @override
  String get profile => 'Perfil';

  @override
  String get home => 'Inicio';

  @override
  String get instructions => 'Instrucciones de uso';

  @override
  String get account => 'Cuenta';

  @override
  String get application => 'Aplicación';

  @override
  String get support => 'Soporte';

  @override
  String get logout => 'Cerrar sesión';

  @override
  String get help => 'Asistente AppNestecia';

  @override
  String get welcome =>
      'Hola, soy el asistente de AppNestecia. ¿Qué quieres consultar?';

  @override
  String get registerCase => 'Registrar un caso';

  @override
  String get registerHelp =>
      'Selecciona el procedimiento y la técnica, registra los intentos y su resultado, añade el evaluador, los comentarios y la firma, y pulsa Guardar Registro.';

  @override
  String get curves => '¿Cómo voy?';

  @override
  String get cusumHelp =>
      'Cada curva acumula resultados frente a la tasa esperada. H0 y H1 marcan los límites. La curva continúa al cruzarlos.';

  @override
  String get unknown =>
      'Puedo explicar el registro, los indicadores y tus curvas. Elige una pregunta.';

  @override
  String get disclaimer =>
      'La curva CUSUM es una herramienta de seguimiento, no una evaluación ni un diagnóstico.';

  @override
  String get retry => 'Reintentar';

  @override
  String get offline => 'No pude consultar tus curvas. Revisa la conexión.';

  @override
  String get emailHelp =>
      'El código tiene seis dígitos y vence en 15 minutos. Revisa el correo no deseado y usa Reenviar código.';

  @override
  String get metricsHelp =>
      'Cada indicador muestra éxitos divididos entre procedimientos realizados. Sin casos aparece 0 %.';

  @override
  String get historyHelp =>
      'Puedes combinar los filtros de grupo quirúrgico, evaluador y fecha en Histórico.';

  @override
  String get ask => 'Escribe tu pregunta';

  @override
  String get reset => 'Reiniciar conversación';

  @override
  String get noCases => 'Aún no tienes casos de este procedimiento.';

  @override
  String get noParams => 'Parámetros pendientes de definición.';

  @override
  String get noCriteria => 'Criterios por definir.';

  @override
  String get training => 'En formación';

  @override
  String get competent => 'Competente';

  @override
  String get alert => 'Alerta. Revisa la curva con tu tutor.';

  @override
  String distance(Object value) {
    return 'Distancia al límite más cercano: $value';
  }

  @override
  String counts(Object losses, Object rate, Object total, Object wins) {
    return '$total casos · $wins éxitos · $losses fallos · $rate %';
  }

  @override
  String get send => 'Enviar';

  @override
  String get credentials => 'Ingresa tus credenciales';

  @override
  String get username => 'Usuario';

  @override
  String get password => 'Contraseña';

  @override
  String get forgot => '¿Olvidaste tu contraseña?';

  @override
  String get newUser => '¿Eres nuevo? Regístrate aquí';

  @override
  String get completeFields => 'Completa todos los campos';

  @override
  String get welcomeHome => 'Bienvenido, Doc';

  @override
  String get resident => 'Residente de Anestesiología';

  @override
  String get viewProfile => 'Ver perfil';

  @override
  String get history => 'Histórico';

  @override
  String get record => 'Registro';

  @override
  String get results => 'Resultados (Tasa de Éxito)';

  @override
  String get reloadMetrics => 'Recargar indicadores';

  @override
  String get cancel => 'Cancelar';

  @override
  String get exitPrompt => '¿Cerrar sesión?';

  @override
  String get exitMessage => 'Se cerrará la sesión actual en este dispositivo.';

  @override
  String get exitYes => 'Sí, salir';

  @override
  String get firstName => 'Nombre';

  @override
  String get lastName => 'Apellido';

  @override
  String get email => 'Correo electrónico';

  @override
  String get verifyTitle => 'Verifica tu correo';

  @override
  String get code => 'Código de verificación';

  @override
  String get later => 'Lo haré después';

  @override
  String get resend => 'Reenviar código';

  @override
  String get activate => 'Activar cuenta';

  @override
  String get notifications => 'Notificaciones';

  @override
  String get reminders => 'Recordatorios y alertas';

  @override
  String get vibration => 'Vibración al tocar';

  @override
  String get supportHelp => 'Ayuda';

  @override
  String get about => 'Acerca de';

  @override
  String get profileDetails => 'Ver y editar información personal';

  @override
  String get faq => 'Preguntas frecuentes y protocolo CUSUM';

  @override
  String get needHelp => '¿Necesitas ayuda?';

  @override
  String get preferencesHelp =>
      'En Configuración puedes cambiar el idioma, elegir tema claro, oscuro o del sistema y cerrar sesión.';

  @override
  String get contactHelp =>
      'El contacto de soporte está pendiente de confirmación institucional.';

  @override
  String get studentSignup => 'Registro de Estudiante';

  @override
  String get requiredField => 'Campo obligatorio';

  @override
  String get studentId => 'Código de estudiante (opcional)';

  @override
  String get semester => 'Semestre';

  @override
  String get invalidSemester => 'Semestre inválido';

  @override
  String get invalidEmail => 'Correo inválido';

  @override
  String get minFour => 'Mínimo 4 caracteres';

  @override
  String get signup => 'Registrar';

  @override
  String get backLogin => '¿Ya tienes cuenta? Volver al inicio de sesión';

  @override
  String get resetPage => 'Recuperar contraseña';

  @override
  String get enterRegistered => 'Ingresa tu correo electrónico registrado';

  @override
  String get enterToken => 'Ingresa el token de recuperación';

  @override
  String get requestToken => 'Solicitar token';

  @override
  String get resetToken => 'Token de recuperación';

  @override
  String get newPassword => 'Nueva contraseña';

  @override
  String get resetPassword => 'Restablecer contraseña';

  @override
  String get requestAgain => '← Volver a solicitar';

  @override
  String get passwordPolicy =>
      'Mínimo 12 caracteres, mayúscula, minúscula y número';

  @override
  String get resetIntro =>
      'Ingresa tu correo institucional registrado y te enviaremos un token seguro de recuperación.';

  @override
  String get resetNext =>
      'Ingresa el token recibido (por correo o registro institucional) y tu nueva contraseña segura.';

  @override
  String get procedureForm => 'Registro de Procedimiento';

  @override
  String get population => 'Grupo Poblacional';

  @override
  String get surgery => 'Características de la Cirugía';

  @override
  String get surgicalGroup => 'Grupo Quirúrgico';

  @override
  String get chooseGroup => 'Seleccionar grupo quirúrgico';

  @override
  String get performed => 'Procedimientos Realizados';

  @override
  String get evaluation => 'Evaluación Docente';

  @override
  String get evaluatorName => 'Nombre del evaluador (obligatorio) *';

  @override
  String get evaluatorComment => 'Comentarios del evaluador (opcional)';

  @override
  String get signature => 'Firma digital del docente *';

  @override
  String get clear => 'Limpiar';

  @override
  String get saveCase => 'Guardar Registro';

  @override
  String get technique => 'Técnica:';

  @override
  String get attempts => 'Intentos: ';

  @override
  String get outcome => 'Resultado: ';

  @override
  String get success => 'Éxito';

  @override
  String get failure => 'Fallo';

  @override
  String get refresh => 'Refrescar';

  @override
  String get searchEvaluator => 'Buscar por evaluador (docente)...';

  @override
  String get clearAll => 'Limpiar todo';

  @override
  String get resetFilters => 'Restablecer filtros';

  @override
  String get newRecord => 'Nuevo registro';

  @override
  String get noAttempts => 'Sin intentos registrados.';

  @override
  String get selectGroup => 'Seleccionar Grupo de Intervención';

  @override
  String get searchGroup => 'Buscar grupo...';

  @override
  String get verifyHint => 'Revisa el correo y el código de seis dígitos.';

  @override
  String get connectionFailed => 'No se pudo conectar. Intenta de nuevo.';

  @override
  String get genericResend =>
      'Si corresponde, recibirás un código de verificación.';

  @override
  String get verified => 'Correo verificado. Ya puedes iniciar sesión.';

  @override
  String get onboarding0 => 'Organiza tus anestesias';

  @override
  String get onboarding1 =>
      'Lleva el control de tus procedimientos de manera clara y eficiente.';

  @override
  String get onboarding2 => 'Acceso rápido';

  @override
  String get onboarding3 =>
      'Consulta rápidamente historiales y fichas clínicas.';

  @override
  String get onboarding4 => 'Seguridad primero';

  @override
  String get onboarding5 =>
      'Mantén tus datos protegidos con autenticación segura.';

  @override
  String get skip => 'Saltar';

  @override
  String get invalidInput => 'Revisa los datos ingresados.';

  @override
  String get authError => 'Revisa tus credenciales o inicia sesión de nuevo.';

  @override
  String get limitError => 'Demasiados intentos. Intenta más tarde.';

  @override
  String get serviceError =>
      'No pudimos completar la solicitud. Intenta de nuevo.';

  @override
  String get procedureIotDirecta => 'IOT directa';

  @override
  String get procedureIotIndirecta => 'IOT indirecta';

  @override
  String get procedureIotNasotraqueal => 'IOT nasotraqueal';

  @override
  String get procedureMascaraLaringea => 'Máscara laríngea';

  @override
  String get procedureRaquidea => 'Anestesia raquídea';

  @override
  String get procedureEpidural => 'Catéter epidural';

  @override
  String get procedureArterialAnatomica => 'Línea arterial anatómica';

  @override
  String get procedureArterialEcoguiada => 'Línea arterial ecoguiada';

  @override
  String get procedureCvc => 'Catéter venoso central';

  @override
  String get procedureBloqueoRegional => 'Bloqueo regional';

  @override
  String get curveTitle => 'Curvas de Aprendizaje (CUSUM)';

  @override
  String get refreshData => 'Refrescar datos';

  @override
  String get emptyCusum => 'No hay datos de CUSUM disponibles';

  @override
  String get pendingParams => 'Parámetros pendientes de definición';

  @override
  String get performanceAlert => 'Alerta de desempeño';

  @override
  String get observations => 'Sin observaciones registradas';

  @override
  String get trajectory => 'Trayectoria Acumulada CUSUM';

  @override
  String get axes => 'Eje X: Procedimiento # (n)  •  Eje Y: Puntuación CUSUM';

  @override
  String get hZero => 'H₀ (Competencia)';

  @override
  String get hOne => 'H₁ (Alerta)';

  @override
  String get cumulative => 'CUSUM acumulado';

  @override
  String get criteriaHeader => 'Parámetros y Criterios Institucionales';

  @override
  String get clinicalDefinition => 'Definición clínica:';

  @override
  String get successCriteria => 'Criterios de éxito:';

  @override
  String get failureCriteria => 'Criterios de fallo:';

  @override
  String get pendingCriteria => 'Criterios por definir';

  @override
  String get oralIntubation => 'Intubación orotraqueal';

  @override
  String get arterialLine => 'Línea arterial';
}
