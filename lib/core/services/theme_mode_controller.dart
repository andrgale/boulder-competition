import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Tema in uso nell'app. Il MaterialApp lo ascolta e si ricostruisce quando
/// cambia (stesso schema di localeOverrideNotifier).
final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier(
  ThemeMode.light,
);

/// Tema effettivo = scelta personale dell'utente (salvata sul dispositivo),
/// altrimenti il tema predefinito del team (parametri_team.tema).
class ThemeModeController {
  ThemeModeController._();

  static const _prefsKey = 'user_theme_mode';

  static ThemeMode _teamDefault = ThemeMode.light;
  static ThemeMode? _userChoice;

  /// Tema predefinito del team.
  static ThemeMode get teamDefault => _teamDefault;

  /// Scelta personale; null = segue il tema del team.
  static ThemeMode? get userChoice => _userChoice;

  static void _apply() {
    themeModeNotifier.value = _userChoice ?? _teamDefault;
  }

  /// Valore salvato in parametri_team.tema.
  static ThemeMode fromDb(String? value) => switch (value) {
    'dark' => ThemeMode.dark,
    'system' => ThemeMode.system,
    _ => ThemeMode.light,
  };

  static String toDb(ThemeMode mode) => switch (mode) {
    ThemeMode.dark => 'dark',
    ThemeMode.system => 'system',
    ThemeMode.light => 'light',
  };

  /// Da chiamare in main() prima di runApp: ripristina la scelta personale.
  static Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefsKey);
    _userChoice = saved == null ? null : fromDb(saved);
    _apply();
  }

  /// Legge il tema del team (funzione SQL tema_predefinito, disponibile anche
  /// prima del login). Da chiamare dopo l'inizializzazione di Supabase; in
  /// caso di errore resta il tema corrente.
  static Future<void> loadTeamDefault() async {
    try {
      final value = await Supabase.instance.client.rpc('tema_predefinito');
      _teamDefault = fromDb(value as String?);
      _apply();
    } catch (error) {
      debugPrint('Lettura tema predefinito non riuscita: $error');
    }
  }

  /// Aggiorna il tema del team dopo il salvataggio dei parametri.
  static void setTeamDefault(ThemeMode mode) {
    _teamDefault = mode;
    _apply();
  }

  /// Imposta (o rimuove, passando null) la scelta personale e la salva.
  static Future<void> setUserChoice(ThemeMode? mode) async {
    _userChoice = mode;
    _apply();
    final prefs = await SharedPreferences.getInstance();
    if (mode == null) {
      await prefs.remove(_prefsKey);
    } else {
      await prefs.setString(_prefsKey, toDb(mode));
    }
  }
}
