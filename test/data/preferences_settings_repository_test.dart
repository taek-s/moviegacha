import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/data/services/preferences_settings_store.dart';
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
}
