// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get theme => 'Theme';

  @override
  String get language => 'Language';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get system => 'System';

  @override
  String get settings => 'Settings';

  @override
  String get login => 'Sign in';

  @override
  String get profile => 'Profile';

  @override
  String get home => 'Home';

  @override
  String get instructions => 'How to use the app';

  @override
  String get account => 'Account';

  @override
  String get application => 'Application';

  @override
  String get support => 'Support';

  @override
  String get logout => 'Sign out';

  @override
  String get help => 'AppNestecia assistant';

  @override
  String get welcome =>
      'Hello, I am the AppNestecia assistant. What would you like to know?';

  @override
  String get registerCase => 'Register a case';

  @override
  String get registerHelp =>
      'Select the procedure and technique, record attempts and outcomes, add the evaluator, comments and signature, then save.';

  @override
  String get curves => 'How am I doing?';

  @override
  String get cusumHelp =>
      'Each curve accumulates outcomes against the expected rate. H0 and H1 mark the limits. The curve continues after a crossing.';

  @override
  String get unknown =>
      'I can explain registration, indicators and your curves. Choose a question.';

  @override
  String get disclaimer =>
      'The CUSUM curve is a monitoring tool, not an assessment or diagnosis.';

  @override
  String get retry => 'Retry';

  @override
  String get offline => 'Could not load your curves. Check your connection.';

  @override
  String get emailHelp =>
      'The six-digit code expires in 15 minutes. Check junk mail and use Resend code.';

  @override
  String get metricsHelp =>
      'Each indicator shows successful outcomes divided by completed procedures. With no cases it shows 0%.';

  @override
  String get historyHelp =>
      'Combine surgical group, evaluator and date filters in History.';

  @override
  String get ask => 'Enter your question';

  @override
  String get reset => 'Reset conversation';

  @override
  String get noCases => 'You have no cases for this procedure yet.';

  @override
  String get noParams => 'Parameters pending definition.';

  @override
  String get noCriteria => 'Criteria pending definition.';

  @override
  String get training => 'In training';

  @override
  String get competent => 'Competent';

  @override
  String get alert => 'Alert. Review the curve with your tutor.';

  @override
  String distance(Object value) {
    return 'Distance to nearest limit: $value';
  }

  @override
  String counts(Object losses, Object rate, Object total, Object wins) {
    return '$total cases · $wins successes · $losses failures · $rate%';
  }

  @override
  String get send => 'Send';

  @override
  String get credentials => 'Enter your credentials';

  @override
  String get username => 'Username';

  @override
  String get password => 'Password';

  @override
  String get forgot => 'Forgot your password?';

  @override
  String get newUser => 'New here? Create an account';

  @override
  String get completeFields => 'Complete all fields';

  @override
  String get welcomeHome => 'Welcome, Doctor';

  @override
  String get resident => 'Anesthesiology resident';

  @override
  String get viewProfile => 'View profile';

  @override
  String get history => 'History';

  @override
  String get record => 'Record a case';

  @override
  String get results => 'Results (success rate)';

  @override
  String get reloadMetrics => 'Refresh indicators';

  @override
  String get cancel => 'Cancel';

  @override
  String get exitPrompt => 'Sign out?';

  @override
  String get exitMessage => 'Your session on this device will end.';

  @override
  String get exitYes => 'Yes, sign out';

  @override
  String get firstName => 'First name';

  @override
  String get lastName => 'Last name';

  @override
  String get email => 'Email address';

  @override
  String get verifyTitle => 'Verify your email';

  @override
  String get code => 'Verification code';

  @override
  String get later => 'Do this later';

  @override
  String get resend => 'Resend code';

  @override
  String get activate => 'Activate account';

  @override
  String get notifications => 'Notifications';

  @override
  String get reminders => 'Reminders and alerts';

  @override
  String get vibration => 'Touch feedback';

  @override
  String get supportHelp => 'Help';

  @override
  String get about => 'About';

  @override
  String get profileDetails => 'View and edit personal information';

  @override
  String get faq => 'FAQs and CUSUM protocol';

  @override
  String get needHelp => 'Need help?';

  @override
  String get preferencesHelp =>
      'In Settings you can change the language, choose a light, dark or system theme, and sign out.';

  @override
  String get contactHelp =>
      'The institution has yet to confirm a support contact.';

  @override
  String get studentSignup => 'Student registration';

  @override
  String get requiredField => 'Required field';

  @override
  String get studentId => 'Student ID (optional)';

  @override
  String get semester => 'Semester';

  @override
  String get invalidSemester => 'Invalid semester';

  @override
  String get invalidEmail => 'Invalid email';

  @override
  String get minFour => 'At least four characters';

  @override
  String get signup => 'Register';

  @override
  String get backLogin => 'Already have an account? Back to sign in';

  @override
  String get resetPage => 'Recover password';

  @override
  String get enterRegistered => 'Enter your registered email';

  @override
  String get enterToken => 'Enter your recovery token';

  @override
  String get requestToken => 'Request token';

  @override
  String get resetToken => 'Recovery token';

  @override
  String get newPassword => 'New password';

  @override
  String get resetPassword => 'Reset password';

  @override
  String get requestAgain => 'Request again';

  @override
  String get passwordPolicy =>
      'At least 12 characters including uppercase, lowercase and a number';

  @override
  String get resetIntro =>
      'Enter your registered institutional email to request a recovery token.';

  @override
  String get resetNext => 'Enter the recovery token and your new password.';

  @override
  String get procedureForm => 'Procedure record';

  @override
  String get population => 'Population group';

  @override
  String get surgery => 'Surgery characteristics';

  @override
  String get surgicalGroup => 'Surgical group';

  @override
  String get chooseGroup => 'Select surgical group';

  @override
  String get performed => 'Procedures performed';

  @override
  String get evaluation => 'Faculty evaluation';

  @override
  String get evaluatorName => 'Evaluator name (required) *';

  @override
  String get evaluatorComment => 'Evaluator comments (optional)';

  @override
  String get signature => 'Evaluator signature *';

  @override
  String get clear => 'Clear';

  @override
  String get saveCase => 'Save record';

  @override
  String get technique => 'Technique:';

  @override
  String get attempts => 'Attempts: ';

  @override
  String get outcome => 'Outcome: ';

  @override
  String get success => 'Success';

  @override
  String get failure => 'Failure';

  @override
  String get refresh => 'Refresh';

  @override
  String get searchEvaluator => 'Search by evaluator...';

  @override
  String get clearAll => 'Clear all';

  @override
  String get resetFilters => 'Reset filters';

  @override
  String get newRecord => 'New record';

  @override
  String get noAttempts => 'No attempts recorded.';

  @override
  String get selectGroup => 'Select intervention group';

  @override
  String get searchGroup => 'Search group...';

  @override
  String get verifyHint => 'Check the email address and six-digit code.';

  @override
  String get connectionFailed => 'Connection failed. Try again.';

  @override
  String get genericResend =>
      'If applicable, you will receive a verification code.';

  @override
  String get verified => 'Email verified. You can now sign in.';

  @override
  String get onboarding0 => 'Organize your procedures';

  @override
  String get onboarding1 => 'Keep track of your procedures in one place.';

  @override
  String get onboarding2 => 'Quick access';

  @override
  String get onboarding3 => 'Browse histories and clinical records.';

  @override
  String get onboarding4 => 'Security first';

  @override
  String get onboarding5 => 'Protect your data with secure authentication.';

  @override
  String get skip => 'Skip';

  @override
  String get invalidInput => 'Check the information you entered.';

  @override
  String get authError => 'Check your credentials or sign in again.';

  @override
  String get limitError => 'Too many attempts. Try again later.';

  @override
  String get serviceError => 'We could not complete your request. Try again.';

  @override
  String get procedureIotDirecta => 'Direct orotracheal intubation';

  @override
  String get procedureIotIndirecta => 'Indirect orotracheal intubation';

  @override
  String get procedureIotNasotraqueal => 'Nasotracheal intubation';

  @override
  String get procedureMascaraLaringea => 'Laryngeal mask';

  @override
  String get procedureRaquidea => 'Spinal anesthesia';

  @override
  String get procedureEpidural => 'Epidural catheter';

  @override
  String get procedureArterialAnatomica => 'Landmark arterial line';

  @override
  String get procedureArterialEcoguiada => 'Ultrasound-guided arterial line';

  @override
  String get procedureCvc => 'Central venous catheter';

  @override
  String get procedureBloqueoRegional => 'Regional block';

  @override
  String get curveTitle => 'Learning curves (CUSUM)';

  @override
  String get refreshData => 'Refresh data';

  @override
  String get emptyCusum => 'No CUSUM data available';

  @override
  String get pendingParams => 'Parameters pending definition';

  @override
  String get performanceAlert => 'Performance alert';

  @override
  String get observations => 'No observations recorded';

  @override
  String get trajectory => 'Cumulative CUSUM trajectory';

  @override
  String get axes => 'X: procedure number (n)  •  Y: CUSUM score';

  @override
  String get hZero => 'H₀ (Competence)';

  @override
  String get hOne => 'H₁ (Alert)';

  @override
  String get cumulative => 'Cumulative CUSUM';

  @override
  String get criteriaHeader => 'Institutional parameters and criteria';

  @override
  String get clinicalDefinition => 'Clinical definition:';

  @override
  String get successCriteria => 'Success criteria:';

  @override
  String get failureCriteria => 'Failure criteria:';

  @override
  String get pendingCriteria => 'Criteria pending definition';

  @override
  String get oralIntubation => 'Orotracheal intubation';

  @override
  String get arterialLine => 'Arterial line';
}
