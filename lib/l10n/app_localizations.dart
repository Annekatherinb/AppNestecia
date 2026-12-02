import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @theme.
  ///
  /// In es, this message translates to:
  /// **'Tema'**
  String get theme;

  /// No description provided for @language.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get language;

  /// No description provided for @light.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get dark;

  /// No description provided for @system.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get system;

  /// No description provided for @settings.
  ///
  /// In es, this message translates to:
  /// **'Configuración'**
  String get settings;

  /// No description provided for @login.
  ///
  /// In es, this message translates to:
  /// **'Entrar'**
  String get login;

  /// No description provided for @profile.
  ///
  /// In es, this message translates to:
  /// **'Perfil'**
  String get profile;

  /// No description provided for @home.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get home;

  /// No description provided for @instructions.
  ///
  /// In es, this message translates to:
  /// **'Instrucciones de uso'**
  String get instructions;

  /// No description provided for @account.
  ///
  /// In es, this message translates to:
  /// **'Cuenta'**
  String get account;

  /// No description provided for @application.
  ///
  /// In es, this message translates to:
  /// **'Aplicación'**
  String get application;

  /// No description provided for @support.
  ///
  /// In es, this message translates to:
  /// **'Soporte'**
  String get support;

  /// No description provided for @logout.
  ///
  /// In es, this message translates to:
  /// **'Cerrar sesión'**
  String get logout;

  /// No description provided for @help.
  ///
  /// In es, this message translates to:
  /// **'Asistente AppNestecia'**
  String get help;

  /// No description provided for @welcome.
  ///
  /// In es, this message translates to:
  /// **'Hola, soy el asistente de AppNestecia. ¿Qué quieres consultar?'**
  String get welcome;

  /// No description provided for @registerCase.
  ///
  /// In es, this message translates to:
  /// **'Registrar un caso'**
  String get registerCase;

  /// No description provided for @registerHelp.
  ///
  /// In es, this message translates to:
  /// **'Selecciona el procedimiento y la técnica, registra los intentos y su resultado, añade el evaluador, los comentarios y la firma, y pulsa Guardar Registro.'**
  String get registerHelp;

  /// No description provided for @curves.
  ///
  /// In es, this message translates to:
  /// **'¿Cómo voy?'**
  String get curves;

  /// No description provided for @cusumHelp.
  ///
  /// In es, this message translates to:
  /// **'Cada curva acumula resultados frente a la tasa esperada. H0 y H1 marcan los límites. La curva continúa al cruzarlos.'**
  String get cusumHelp;

  /// No description provided for @unknown.
  ///
  /// In es, this message translates to:
  /// **'Puedo explicar el registro, los indicadores y tus curvas. Elige una pregunta.'**
  String get unknown;

  /// No description provided for @disclaimer.
  ///
  /// In es, this message translates to:
  /// **'La curva CUSUM es una herramienta de seguimiento, no una evaluación ni un diagnóstico.'**
  String get disclaimer;

  /// No description provided for @retry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get retry;

  /// No description provided for @offline.
  ///
  /// In es, this message translates to:
  /// **'No pude consultar tus curvas. Revisa la conexión.'**
  String get offline;

  /// No description provided for @emailHelp.
  ///
  /// In es, this message translates to:
  /// **'El código tiene seis dígitos y vence en 15 minutos. Revisa el correo no deseado y usa Reenviar código.'**
  String get emailHelp;

  /// No description provided for @metricsHelp.
  ///
  /// In es, this message translates to:
  /// **'Cada indicador muestra éxitos divididos entre procedimientos realizados. Sin casos aparece 0 %.'**
  String get metricsHelp;

  /// No description provided for @historyHelp.
  ///
  /// In es, this message translates to:
  /// **'Puedes combinar los filtros de grupo quirúrgico, evaluador y fecha en Histórico.'**
  String get historyHelp;

  /// No description provided for @ask.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu pregunta'**
  String get ask;

  /// No description provided for @reset.
  ///
  /// In es, this message translates to:
  /// **'Reiniciar conversación'**
  String get reset;

  /// No description provided for @noCases.
  ///
  /// In es, this message translates to:
  /// **'Aún no tienes casos de este procedimiento.'**
  String get noCases;

  /// No description provided for @noParams.
  ///
  /// In es, this message translates to:
  /// **'Parámetros pendientes de definición.'**
  String get noParams;

  /// No description provided for @noCriteria.
  ///
  /// In es, this message translates to:
  /// **'Criterios por definir.'**
  String get noCriteria;

  /// No description provided for @training.
  ///
  /// In es, this message translates to:
  /// **'En formación'**
  String get training;

  /// No description provided for @competent.
  ///
  /// In es, this message translates to:
  /// **'Competente'**
  String get competent;

  /// No description provided for @alert.
  ///
  /// In es, this message translates to:
  /// **'Alerta. Revisa la curva con tu tutor.'**
  String get alert;

  /// No description provided for @distance.
  ///
  /// In es, this message translates to:
  /// **'Distancia al límite más cercano: {value}'**
  String distance(Object value);

  /// No description provided for @counts.
  ///
  /// In es, this message translates to:
  /// **'{total} casos · {wins} éxitos · {losses} fallos · {rate} %'**
  String counts(Object losses, Object rate, Object total, Object wins);

  /// No description provided for @send.
  ///
  /// In es, this message translates to:
  /// **'Enviar'**
  String get send;

  /// No description provided for @credentials.
  ///
  /// In es, this message translates to:
  /// **'Ingresa tus credenciales'**
  String get credentials;

  /// No description provided for @username.
  ///
  /// In es, this message translates to:
  /// **'Usuario'**
  String get username;

  /// No description provided for @password.
  ///
  /// In es, this message translates to:
  /// **'Contraseña'**
  String get password;

  /// No description provided for @forgot.
  ///
  /// In es, this message translates to:
  /// **'¿Olvidaste tu contraseña?'**
  String get forgot;

  /// No description provided for @newUser.
  ///
  /// In es, this message translates to:
  /// **'¿Eres nuevo? Regístrate aquí'**
  String get newUser;

  /// No description provided for @completeFields.
  ///
  /// In es, this message translates to:
  /// **'Completa todos los campos'**
  String get completeFields;

  /// No description provided for @welcomeHome.
  ///
  /// In es, this message translates to:
  /// **'Bienvenido, Doc'**
  String get welcomeHome;

  /// No description provided for @resident.
  ///
  /// In es, this message translates to:
  /// **'Residente de Anestesiología'**
  String get resident;

  /// No description provided for @viewProfile.
  ///
  /// In es, this message translates to:
  /// **'Ver perfil'**
  String get viewProfile;

  /// No description provided for @history.
  ///
  /// In es, this message translates to:
  /// **'Histórico'**
  String get history;

  /// No description provided for @record.
  ///
  /// In es, this message translates to:
  /// **'Registro'**
  String get record;

  /// No description provided for @results.
  ///
  /// In es, this message translates to:
  /// **'Resultados (Tasa de Éxito)'**
  String get results;

  /// No description provided for @reloadMetrics.
  ///
  /// In es, this message translates to:
  /// **'Recargar indicadores'**
  String get reloadMetrics;

  /// No description provided for @cancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// No description provided for @exitPrompt.
  ///
  /// In es, this message translates to:
  /// **'¿Cerrar sesión?'**
  String get exitPrompt;

  /// No description provided for @exitMessage.
  ///
  /// In es, this message translates to:
  /// **'Se cerrará la sesión actual en este dispositivo.'**
  String get exitMessage;

  /// No description provided for @exitYes.
  ///
  /// In es, this message translates to:
  /// **'Sí, salir'**
  String get exitYes;

  /// No description provided for @firstName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get firstName;

  /// No description provided for @lastName.
  ///
  /// In es, this message translates to:
  /// **'Apellido'**
  String get lastName;

  /// No description provided for @email.
  ///
  /// In es, this message translates to:
  /// **'Correo electrónico'**
  String get email;

  /// No description provided for @verifyTitle.
  ///
  /// In es, this message translates to:
  /// **'Verifica tu correo'**
  String get verifyTitle;

  /// No description provided for @code.
  ///
  /// In es, this message translates to:
  /// **'Código de verificación'**
  String get code;

  /// No description provided for @later.
  ///
  /// In es, this message translates to:
  /// **'Lo haré después'**
  String get later;

  /// No description provided for @resend.
  ///
  /// In es, this message translates to:
  /// **'Reenviar código'**
  String get resend;

  /// No description provided for @activate.
  ///
  /// In es, this message translates to:
  /// **'Activar cuenta'**
  String get activate;

  /// No description provided for @notifications.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones'**
  String get notifications;

  /// No description provided for @reminders.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios y alertas'**
  String get reminders;

  /// No description provided for @vibration.
  ///
  /// In es, this message translates to:
  /// **'Vibración al tocar'**
  String get vibration;

  /// No description provided for @supportHelp.
  ///
  /// In es, this message translates to:
  /// **'Ayuda'**
  String get supportHelp;

  /// No description provided for @about.
  ///
  /// In es, this message translates to:
  /// **'Acerca de'**
  String get about;

  /// No description provided for @profileDetails.
  ///
  /// In es, this message translates to:
  /// **'Ver y editar información personal'**
  String get profileDetails;

  /// No description provided for @faq.
  ///
  /// In es, this message translates to:
  /// **'Preguntas frecuentes y protocolo CUSUM'**
  String get faq;

  /// No description provided for @needHelp.
  ///
  /// In es, this message translates to:
  /// **'¿Necesitas ayuda?'**
  String get needHelp;

  /// No description provided for @preferencesHelp.
  ///
  /// In es, this message translates to:
  /// **'En Configuración puedes cambiar el idioma, elegir tema claro, oscuro o del sistema y cerrar sesión.'**
  String get preferencesHelp;

  /// No description provided for @contactHelp.
  ///
  /// In es, this message translates to:
  /// **'El contacto de soporte está pendiente de confirmación institucional.'**
  String get contactHelp;

  /// No description provided for @studentSignup.
  ///
  /// In es, this message translates to:
  /// **'Registro de Estudiante'**
  String get studentSignup;

  /// No description provided for @requiredField.
  ///
  /// In es, this message translates to:
  /// **'Campo obligatorio'**
  String get requiredField;

  /// No description provided for @studentId.
  ///
  /// In es, this message translates to:
  /// **'Código de estudiante (opcional)'**
  String get studentId;

  /// No description provided for @semester.
  ///
  /// In es, this message translates to:
  /// **'Semestre'**
  String get semester;

  /// No description provided for @invalidSemester.
  ///
  /// In es, this message translates to:
  /// **'Semestre inválido'**
  String get invalidSemester;

  /// No description provided for @invalidEmail.
  ///
  /// In es, this message translates to:
  /// **'Correo inválido'**
  String get invalidEmail;

  /// No description provided for @minFour.
  ///
  /// In es, this message translates to:
  /// **'Mínimo 4 caracteres'**
  String get minFour;

  /// No description provided for @signup.
  ///
  /// In es, this message translates to:
  /// **'Registrar'**
  String get signup;

  /// No description provided for @backLogin.
  ///
  /// In es, this message translates to:
  /// **'¿Ya tienes cuenta? Volver al inicio de sesión'**
  String get backLogin;

  /// No description provided for @resetPage.
  ///
  /// In es, this message translates to:
  /// **'Recuperar contraseña'**
  String get resetPage;

  /// No description provided for @enterRegistered.
  ///
  /// In es, this message translates to:
  /// **'Ingresa tu correo electrónico registrado'**
  String get enterRegistered;

  /// No description provided for @enterToken.
  ///
  /// In es, this message translates to:
  /// **'Ingresa el token de recuperación'**
  String get enterToken;

  /// No description provided for @requestToken.
  ///
  /// In es, this message translates to:
  /// **'Solicitar token'**
  String get requestToken;

  /// No description provided for @resetToken.
  ///
  /// In es, this message translates to:
  /// **'Token de recuperación'**
  String get resetToken;

  /// No description provided for @newPassword.
  ///
  /// In es, this message translates to:
  /// **'Nueva contraseña'**
  String get newPassword;

  /// No description provided for @resetPassword.
  ///
  /// In es, this message translates to:
  /// **'Restablecer contraseña'**
  String get resetPassword;

  /// No description provided for @requestAgain.
  ///
  /// In es, this message translates to:
  /// **'← Volver a solicitar'**
  String get requestAgain;

  /// No description provided for @passwordPolicy.
  ///
  /// In es, this message translates to:
  /// **'Mínimo 12 caracteres, mayúscula, minúscula y número'**
  String get passwordPolicy;

  /// No description provided for @resetIntro.
  ///
  /// In es, this message translates to:
  /// **'Ingresa tu correo institucional registrado y te enviaremos un token seguro de recuperación.'**
  String get resetIntro;

  /// No description provided for @resetNext.
  ///
  /// In es, this message translates to:
  /// **'Ingresa el token recibido (por correo o registro institucional) y tu nueva contraseña segura.'**
  String get resetNext;

  /// No description provided for @procedureForm.
  ///
  /// In es, this message translates to:
  /// **'Registro de Procedimiento'**
  String get procedureForm;

  /// No description provided for @population.
  ///
  /// In es, this message translates to:
  /// **'Grupo Poblacional'**
  String get population;

  /// No description provided for @surgery.
  ///
  /// In es, this message translates to:
  /// **'Características de la Cirugía'**
  String get surgery;

  /// No description provided for @surgicalGroup.
  ///
  /// In es, this message translates to:
  /// **'Grupo Quirúrgico'**
  String get surgicalGroup;

  /// No description provided for @chooseGroup.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar grupo quirúrgico'**
  String get chooseGroup;

  /// No description provided for @performed.
  ///
  /// In es, this message translates to:
  /// **'Procedimientos Realizados'**
  String get performed;

  /// No description provided for @evaluation.
  ///
  /// In es, this message translates to:
  /// **'Evaluación Docente'**
  String get evaluation;

  /// No description provided for @evaluatorName.
  ///
  /// In es, this message translates to:
  /// **'Nombre del evaluador (obligatorio) *'**
  String get evaluatorName;

  /// No description provided for @evaluatorComment.
  ///
  /// In es, this message translates to:
  /// **'Comentarios del evaluador (opcional)'**
  String get evaluatorComment;

  /// No description provided for @signature.
  ///
  /// In es, this message translates to:
  /// **'Firma digital del docente *'**
  String get signature;

  /// No description provided for @clear.
  ///
  /// In es, this message translates to:
  /// **'Limpiar'**
  String get clear;

  /// No description provided for @saveCase.
  ///
  /// In es, this message translates to:
  /// **'Guardar Registro'**
  String get saveCase;

  /// No description provided for @technique.
  ///
  /// In es, this message translates to:
  /// **'Técnica:'**
  String get technique;

  /// No description provided for @attempts.
  ///
  /// In es, this message translates to:
  /// **'Intentos: '**
  String get attempts;

  /// No description provided for @outcome.
  ///
  /// In es, this message translates to:
  /// **'Resultado: '**
  String get outcome;

  /// No description provided for @success.
  ///
  /// In es, this message translates to:
  /// **'Éxito'**
  String get success;

  /// No description provided for @failure.
  ///
  /// In es, this message translates to:
  /// **'Fallo'**
  String get failure;

  /// No description provided for @refresh.
  ///
  /// In es, this message translates to:
  /// **'Refrescar'**
  String get refresh;

  /// No description provided for @searchEvaluator.
  ///
  /// In es, this message translates to:
  /// **'Buscar por evaluador (docente)...'**
  String get searchEvaluator;

  /// No description provided for @clearAll.
  ///
  /// In es, this message translates to:
  /// **'Limpiar todo'**
  String get clearAll;

  /// No description provided for @resetFilters.
  ///
  /// In es, this message translates to:
  /// **'Restablecer filtros'**
  String get resetFilters;

  /// No description provided for @newRecord.
  ///
  /// In es, this message translates to:
  /// **'Nuevo registro'**
  String get newRecord;

  /// No description provided for @noAttempts.
  ///
  /// In es, this message translates to:
  /// **'Sin intentos registrados.'**
  String get noAttempts;

  /// No description provided for @selectGroup.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar Grupo de Intervención'**
  String get selectGroup;

  /// No description provided for @searchGroup.
  ///
  /// In es, this message translates to:
  /// **'Buscar grupo...'**
  String get searchGroup;

  /// No description provided for @verifyHint.
  ///
  /// In es, this message translates to:
  /// **'Revisa el correo y el código de seis dígitos.'**
  String get verifyHint;

  /// No description provided for @connectionFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo conectar. Intenta de nuevo.'**
  String get connectionFailed;

  /// No description provided for @genericResend.
  ///
  /// In es, this message translates to:
  /// **'Si corresponde, recibirás un código de verificación.'**
  String get genericResend;

  /// No description provided for @verified.
  ///
  /// In es, this message translates to:
  /// **'Correo verificado. Ya puedes iniciar sesión.'**
  String get verified;

  /// No description provided for @onboarding0.
  ///
  /// In es, this message translates to:
  /// **'Organiza tus anestesias'**
  String get onboarding0;

  /// No description provided for @onboarding1.
  ///
  /// In es, this message translates to:
  /// **'Lleva el control de tus procedimientos de manera clara y eficiente.'**
  String get onboarding1;

  /// No description provided for @onboarding2.
  ///
  /// In es, this message translates to:
  /// **'Acceso rápido'**
  String get onboarding2;

  /// No description provided for @onboarding3.
  ///
  /// In es, this message translates to:
  /// **'Consulta rápidamente historiales y fichas clínicas.'**
  String get onboarding3;

  /// No description provided for @onboarding4.
  ///
  /// In es, this message translates to:
  /// **'Seguridad primero'**
  String get onboarding4;

  /// No description provided for @onboarding5.
  ///
  /// In es, this message translates to:
  /// **'Mantén tus datos protegidos con autenticación segura.'**
  String get onboarding5;

  /// No description provided for @skip.
  ///
  /// In es, this message translates to:
  /// **'Saltar'**
  String get skip;

  /// No description provided for @invalidInput.
  ///
  /// In es, this message translates to:
  /// **'Revisa los datos ingresados.'**
  String get invalidInput;

  /// No description provided for @authError.
  ///
  /// In es, this message translates to:
  /// **'Revisa tus credenciales o inicia sesión de nuevo.'**
  String get authError;

  /// No description provided for @limitError.
  ///
  /// In es, this message translates to:
  /// **'Demasiados intentos. Intenta más tarde.'**
  String get limitError;

  /// No description provided for @serviceError.
  ///
  /// In es, this message translates to:
  /// **'No pudimos completar la solicitud. Intenta de nuevo.'**
  String get serviceError;

  /// No description provided for @procedureIotDirecta.
  ///
  /// In es, this message translates to:
  /// **'IOT directa'**
  String get procedureIotDirecta;

  /// No description provided for @procedureIotIndirecta.
  ///
  /// In es, this message translates to:
  /// **'IOT indirecta'**
  String get procedureIotIndirecta;

  /// No description provided for @procedureIotNasotraqueal.
  ///
  /// In es, this message translates to:
  /// **'IOT nasotraqueal'**
  String get procedureIotNasotraqueal;

  /// No description provided for @procedureMascaraLaringea.
  ///
  /// In es, this message translates to:
  /// **'Máscara laríngea'**
  String get procedureMascaraLaringea;

  /// No description provided for @procedureRaquidea.
  ///
  /// In es, this message translates to:
  /// **'Anestesia raquídea'**
  String get procedureRaquidea;

  /// No description provided for @procedureEpidural.
  ///
  /// In es, this message translates to:
  /// **'Catéter epidural'**
  String get procedureEpidural;

  /// No description provided for @procedureArterialAnatomica.
  ///
  /// In es, this message translates to:
  /// **'Línea arterial anatómica'**
  String get procedureArterialAnatomica;

  /// No description provided for @procedureArterialEcoguiada.
  ///
  /// In es, this message translates to:
  /// **'Línea arterial ecoguiada'**
  String get procedureArterialEcoguiada;

  /// No description provided for @procedureCvc.
  ///
  /// In es, this message translates to:
  /// **'Catéter venoso central'**
  String get procedureCvc;

  /// No description provided for @procedureBloqueoRegional.
  ///
  /// In es, this message translates to:
  /// **'Bloqueo regional'**
  String get procedureBloqueoRegional;

  /// No description provided for @curveTitle.
  ///
  /// In es, this message translates to:
  /// **'Curvas de Aprendizaje (CUSUM)'**
  String get curveTitle;

  /// No description provided for @refreshData.
  ///
  /// In es, this message translates to:
  /// **'Refrescar datos'**
  String get refreshData;

  /// No description provided for @emptyCusum.
  ///
  /// In es, this message translates to:
  /// **'No hay datos de CUSUM disponibles'**
  String get emptyCusum;

  /// No description provided for @pendingParams.
  ///
  /// In es, this message translates to:
  /// **'Parámetros pendientes de definición'**
  String get pendingParams;

  /// No description provided for @performanceAlert.
  ///
  /// In es, this message translates to:
  /// **'Alerta de desempeño'**
  String get performanceAlert;

  /// No description provided for @observations.
  ///
  /// In es, this message translates to:
  /// **'Sin observaciones registradas'**
  String get observations;

  /// No description provided for @trajectory.
  ///
  /// In es, this message translates to:
  /// **'Trayectoria Acumulada CUSUM'**
  String get trajectory;

  /// No description provided for @axes.
  ///
  /// In es, this message translates to:
  /// **'Eje X: Procedimiento # (n)  •  Eje Y: Puntuación CUSUM'**
  String get axes;

  /// No description provided for @hZero.
  ///
  /// In es, this message translates to:
  /// **'H₀ (Competencia)'**
  String get hZero;

  /// No description provided for @hOne.
  ///
  /// In es, this message translates to:
  /// **'H₁ (Alerta)'**
  String get hOne;

  /// No description provided for @cumulative.
  ///
  /// In es, this message translates to:
  /// **'CUSUM acumulado'**
  String get cumulative;

  /// No description provided for @criteriaHeader.
  ///
  /// In es, this message translates to:
  /// **'Parámetros y Criterios Institucionales'**
  String get criteriaHeader;

  /// No description provided for @clinicalDefinition.
  ///
  /// In es, this message translates to:
  /// **'Definición clínica:'**
  String get clinicalDefinition;

  /// No description provided for @successCriteria.
  ///
  /// In es, this message translates to:
  /// **'Criterios de éxito:'**
  String get successCriteria;

  /// No description provided for @failureCriteria.
  ///
  /// In es, this message translates to:
  /// **'Criterios de fallo:'**
  String get failureCriteria;

  /// No description provided for @pendingCriteria.
  ///
  /// In es, this message translates to:
  /// **'Criterios por definir'**
  String get pendingCriteria;

  /// No description provided for @oralIntubation.
  ///
  /// In es, this message translates to:
  /// **'Intubación orotraqueal'**
  String get oralIntubation;

  /// No description provided for @arterialLine.
  ///
  /// In es, this message translates to:
  /// **'Línea arterial'**
  String get arterialLine;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
