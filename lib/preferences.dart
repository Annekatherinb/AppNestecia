import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'l10n/app_localizations.dart';

final preferences = AppPreferences();

class AppPreferences extends ChangeNotifier {
  Locale? locale;
  ThemeMode mode = ThemeMode.system;

  void load(SharedPreferences prefs) {
    final saved = prefs.getString('language');
    locale = saved == null ? null : Locale(saved);
    mode = ThemeMode.values.byName(prefs.getString('theme') ?? 'system');
  }

  Future<void> setLanguage(String value) async {
    locale = Locale(value);
    notifyListeners();
    await (await SharedPreferences.getInstance()).setString('language', value);
  }

  Future<void> setTheme(ThemeMode value) async {
    mode = value;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setString(
      'theme',
      value.name,
    );
  }
}

class PreferenceControls extends StatelessWidget {
  const PreferenceControls({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      children: [
        ListTile(
          title: Text(l.language),
          trailing: DropdownButton<String>(
            value: Localizations.localeOf(context).languageCode,
            items: const [
              DropdownMenuItem(value: 'es', child: Text('Español')),
              DropdownMenuItem(value: 'en', child: Text('English')),
            ],
            onChanged: (v) {
              if (v != null) preferences.setLanguage(v);
            },
          ),
        ),
        ListTile(
          title: Text(l.theme),
          trailing: DropdownButton<ThemeMode>(
            value: preferences.mode,
            items: [
              for (final entry in {
                ThemeMode.light: l.light,
                ThemeMode.dark: l.dark,
                ThemeMode.system: l.system,
              }.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: (v) {
              if (v != null) preferences.setTheme(v);
            },
          ),
        ),
      ],
    );
  }
}
