import 'package:appnestesia/assistant/panel.dart';
import 'package:appnestesia/services/api_service.dart';
import 'package:appnestesia/l10n/app_localizations.dart';
import 'package:appnestesia/assistant/engine.dart';
import 'package:appnestesia/l10n/app_localizations_en.dart';
import 'package:appnestesia/preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Las preferencias se recuperan en otra instancia', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = AppPreferences();
    await prefs.setLanguage('en');
    await prefs.setTheme(ThemeMode.dark);
    final restored = AppPreferences()..load(await SharedPreferences.getInstance());
    expect(restored.locale, const Locale('en'));
    expect(restored.mode, ThemeMode.dark);
  });
  testWidgets('Preferencias y ayuda en inglés oscuro', (tester) async {
    SharedPreferences.setMockInitialValues({});
    preferences.load(await SharedPreferences.getInstance());
    await tester.pumpWidget(ListenableBuilder(
      listenable: preferences,
      builder: (context, _) => MaterialApp(
        locale: preferences.locale ?? const Locale('es'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        darkTheme: ThemeData.dark(),
        themeMode: preferences.mode,
        home: const Scaffold(body: Column(children:[PreferenceControls(),AssistantButton()])),
      ),
    ));
    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);
    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark').last);
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.byType(AssistantButton))).brightness, Brightness.dark);
    await tester.tap(find.byType(AssistantButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Register a case'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Select the procedure'), findsOneWidget);
    ApiService().sessionGeneration.value++;
    await tester.pump();
    expect(find.textContaining('Select the procedure'), findsNothing);
  });
  for (final (n, value, state) in [(12,1.131699,'en_formacion'),(13,4.059341,'alerta')]) {
    test('Curva autenticada con $n casos', () async {
      final l = AppLocalizationsEn();
      final result = await RuleBasedAssistantEngine().reply('¿CÓMO voy en IOT directa?',(
        strings:l,curves:() async=>[{'codigo':'iot_directa','nombre':'IOT','h0':-3,'h1':3,'estado':state,'puntos':[{'cusum':value}]}],
        metrics:() async=>{'indicadores':[{'codigo':'iot_directa','total':n,'exitos':8}]}
      ));
      expect(result.text,contains(value.toStringAsFixed(2)));
      expect(result.text,contains('$n cases'));
      expect(result.text,contains(state=='alerta'?l.alert:l.training));
    });
  }
}
