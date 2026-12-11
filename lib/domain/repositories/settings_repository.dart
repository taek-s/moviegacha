/// 기기에 저장하는 앱 설정.
abstract class SettingsRepository {
  /// 영어 줄거리·한줄 문구·리뷰를 자동으로 번역할지. 기본값은 켜짐.
  Future<bool> loadAutoTranslate();

  Future<void> saveAutoTranslate(bool value);
}

class MemorySettingsRepository implements SettingsRepository {
  MemorySettingsRepository({this.autoTranslate = true});

  bool autoTranslate;

  @override
  Future<bool> loadAutoTranslate() async => autoTranslate;

  @override
  Future<void> saveAutoTranslate(bool value) async {
    autoTranslate = value;
  }
}
