import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart' show AssetBundle, rootBundle;

/// 번들 폰트(Pretendard, SIL OFL 1.1)의 저작권 표기와 라이선스 전문 파일.
const String pretendardLicenseAsset = 'assets/fonts/LICENSE-Pretendard.txt';

bool _registered = false;

/// 앱의 "오픈소스 라이선스" 화면(`showLicensePage`)에 폰트 라이선스를 올립니다.
/// OFL은 앱에 폰트를 넣어 배포할 때 저작권 표기와 라이선스 문구를 함께 두라고 요구합니다.
/// [main]에서 한 번만 부르면 되고, 여러 번 불러도 한 번만 등록됩니다.
void registerFontLicenses({AssetBundle? bundle}) {
  if (_registered) {
    return;
  }
  _registered = true;
  final source = bundle ?? rootBundle;
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(<String>[
      'Pretendard',
    ], await source.loadString(pretendardLicenseAsset));
  });
}
