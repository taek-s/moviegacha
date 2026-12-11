/// 화면 테마 선택. 기본은 다크("심야 극장")이고, 라이트나 기기 설정을 따르게 바꿀 수 있습니다.
enum ThemeChoice {
  dark('다크'),
  light('라이트'),
  system('기기 설정');

  const ThemeChoice(this.label);

  final String label;

  static ThemeChoice fromName(String? name) {
    for (final choice in ThemeChoice.values) {
      if (choice.name == name) {
        return choice;
      }
    }
    return ThemeChoice.dark;
  }
}

/// 기기에 저장하는 앱 설정.
abstract class SettingsRepository {
  /// 영어 줄거리·한줄 문구·리뷰를 자동으로 번역할지. 기본값은 켜짐.
  Future<bool> loadAutoTranslate();

  Future<void> saveAutoTranslate(bool value);

  /// 화면 테마. 기본값은 다크.
  Future<ThemeChoice> loadThemeChoice();

  Future<void> saveThemeChoice(ThemeChoice value);
}

class MemorySettingsRepository implements SettingsRepository {
  MemorySettingsRepository({this.autoTranslate = true, this.themeChoice = ThemeChoice.dark});

  bool autoTranslate;
  ThemeChoice themeChoice;

  @override
  Future<bool> loadAutoTranslate() async => autoTranslate;

  @override
  Future<void> saveAutoTranslate(bool value) async {
    autoTranslate = value;
  }

  @override
  Future<ThemeChoice> loadThemeChoice() async => themeChoice;

  @override
  Future<void> saveThemeChoice(ThemeChoice value) async {
    themeChoice = value;
  }
}
