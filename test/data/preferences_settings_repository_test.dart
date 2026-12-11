import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/data/services/preferences_settings_store.dart';
import 'package:moviegacha/domain/repositories/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('auto translate defaults to on and the choice survives a restart', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    expect(await PreferencesSettingsRepository().loadAutoTranslate(), isTrue);
    await PreferencesSettingsRepository().saveAutoTranslate(false);
    expect(await PreferencesSettingsRepository().loadAutoTranslate(), isFalse);
    await PreferencesSettingsRepository().saveAutoTranslate(true);
    expect(await PreferencesSettingsRepository().loadAutoTranslate(), isTrue);
  });

  test('theme choice defaults to dark, survives a restart, and ignores broken values', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    expect(await PreferencesSettingsRepository().loadThemeChoice(), ThemeChoice.dark);
    await PreferencesSettingsRepository().saveThemeChoice(ThemeChoice.light);
    expect(await PreferencesSettingsRepository().loadThemeChoice(), ThemeChoice.light);
    await PreferencesSettingsRepository().saveThemeChoice(ThemeChoice.system);
    expect(await PreferencesSettingsRepository().loadThemeChoice(), ThemeChoice.system);
    SharedPreferences.setMockInitialValues(<String, Object>{
      PreferencesSettingsRepository.themeChoiceKey: 'neon',
    });
    expect(await PreferencesSettingsRepository().loadThemeChoice(), ThemeChoice.dark);
  });
}
