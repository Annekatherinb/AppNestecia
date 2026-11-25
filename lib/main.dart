import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'splash_screen.dart';
import 'dashboard.dart';
import 'login.dart';
import 'services/api_service.dart';

final _navigator = GlobalKey<NavigatorState>();
final _messenger = GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final bool seenOnboarding = prefs.getBool('seenOnboarding') ?? false;

  // VULN-07: Cargar y validar token seguro al inicio
  await ApiService().loadToken();
  final bool isLoggedIn = ApiService().isLoggedIn;

  ApiService().onSessionExpired = () {
    _navigator.currentState?.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
    _messenger.currentState?.showSnackBar(
      const SnackBar(content: Text('Tu sesión terminó. Inicia sesión nuevamente.')),
    );
  };

  runApp(MyApp(
    showOnboarding: !seenOnboarding && !isLoggedIn,
    isLoggedIn: isLoggedIn,
  ));
}

class MyApp extends StatelessWidget {
  final bool showOnboarding;
  final bool isLoggedIn;

  const MyApp({
    super.key,
    required this.showOnboarding,
    this.isLoggedIn = false,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigator,
      scaffoldMessengerKey: _messenger,
      title: 'App de Anestesiología',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue),
      home: isLoggedIn
          ? const DashboardPage()
          : SplashScreenApp(showOnboarding: showOnboarding),
    );
  }
}
