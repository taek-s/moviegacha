import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/settings_repository.dart';

class PreferencesSettingsRepository implements SettingsRepository {
  PreferencesSettingsRepository({this._preferences});

  static const String autoTranslateKey = 'moviegacha_auto_translate_v1';

  final SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async => _preferences ?? SharedPreferences.getInstance();

  @override
  Future<bool> loadAutoTranslate() async {
    final prefs = await _prefs();
    return prefs.getBool(autoTranslateKey) ?? true;
  }

  @override
  Future<void> saveAutoTranslate(bool value) async {
    final prefs = await _prefs();
    await prefs.setBool(autoTranslateKey, value);
  }
}
