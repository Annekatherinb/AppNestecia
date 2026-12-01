import 'package:appnestesia/l10n/app_localizations.dart';
import 'package:appnestesia/verify_email_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Registro muestra un único diálogo con código y reenvío',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('es'), supportedLocales: AppLocalizations.supportedLocales, localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: VerifyEmailDialog(email: 'residente@example.com')),
    ));

    expect(find.text('Verifica tu correo'), findsOneWidget);
    expect(find.text('Reenviar código'), findsOneWidget);
    expect(find.text('Correo electrónico'), findsNothing);
    final code = find.byType(TextField);
    await tester.enterText(code, 'a12');
    expect(tester.widget<TextField>(code).controller!.text, '12');
    await tester.tap(find.text('Activar cuenta'));
    await tester.pump();
    expect(find.text('Revisa el correo y el código de seis dígitos.'), findsOneWidget);
  });

  testWidgets('Login permite escribir el correo de una cuenta sin verificar',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('es'), supportedLocales: AppLocalizations.supportedLocales, localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: VerifyEmailDialog()),
    ));

    expect(find.text('Correo electrónico'), findsOneWidget);
    expect(find.text('Activar cuenta'), findsOneWidget);
    expect(find.text('Reenviar código'), findsOneWidget);
  });
}
