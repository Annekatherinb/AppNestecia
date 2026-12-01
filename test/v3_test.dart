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
