/// 번역을 못 했을 때의 이유. 화면은 어떤 경우에도 원문을 그대로 보여 줍니다.
enum TranslationFailure {
  /// 서버의 하루 무료 번역 한도를 다 썼습니다. 내일(한국 시간 오전 9시 이후) 다시 됩니다.
  quota('오늘 번역 한도를 다 썼어요. 원문을 보여 드려요.'),

  /// 서버 오류, 모델 오류, 입력 오류
  unavailable('지금은 번역하지 못했어요. 원문을 보여 드려요.'),

  /// 네트워크 연결 문제
  network('네트워크에 연결하지 못해 번역하지 못했어요. 원문을 보여 드려요.'),

  /// 번역 기능을 쓸 수 없는 모드(데모 등)
  disabled('이 모드에서는 번역을 쓸 수 없어요.');

  const TranslationFailure(this.messageKo);

  final String messageKo;
}

class TranslationException implements Exception {
  const TranslationException(this.failure);

  final TranslationFailure failure;

  @override
  String toString() => failure.messageKo;
}

/// 영어 텍스트를 한국어로 기계 번역합니다. 실패하면 [TranslationException]을 던집니다.
abstract class TranslationService {
  Future<String> translate(String text);
}

/// 번역할 필요가 있는 글인지: 한글이 거의 없고 영문이 있으면 true.
///
/// 서버의 `needsTranslation`과 같은 규칙입니다(영문 3자 이상, 한글이 영문의 30% 미만).
bool needsKoreanTranslation(String text) {
  var hangul = 0;
  var latin = 0;
  for (final unit in text.runes) {
    if (unit >= 0xAC00 && unit <= 0xD7A3) {
      hangul += 1;
    } else if ((unit >= 0x41 && unit <= 0x5A) || (unit >= 0x61 && unit <= 0x7A)) {
      latin += 1;
    }
  }
  return latin >= 3 && hangul < latin * 0.3;
}

/// 같은 글을 두 번 요청하지 않도록 기억해 두는 번역 서비스.
///
/// 캐시 키는 [cacheKey](앞뒤 공백과 줄바꿈 정리 후의 글)입니다. 진행 중인 같은 요청은 하나로 합치고,
/// 실패한 결과는 저장하지 않아 다음에 다시 시도할 수 있습니다.
class CachedTranslationService implements TranslationService {
  CachedTranslationService(this._inner, {this.maxEntries = 200});

  final TranslationService _inner;
  final int maxEntries;
  final Map<String, String> _done = <String, String>{};
  final Map<String, Future<String>> _running = <String, Future<String>>{};

  static String cacheKey(String text) => text.replaceAll('\r\n', '\n').trim();

  @override
  Future<String> translate(String text) {
    final key = cacheKey(text);
    final hit = _done[key];
    if (hit != null) {
      return Future<String>.value(hit);
    }
    return _running[key] ??= _inner
        .translate(key)
        .then((String value) {
          if (_done.length >= maxEntries) {
            _done.remove(_done.keys.first);
          }
          _done[key] = value;
          return value;
        })
        .whenComplete(() {
          // 값을 돌려주면 whenComplete가 그 Future를 기다려 교착됩니다.
          _running.remove(key);
        });
  }
}

/// 번역을 쓸 수 없을 때(데모 모드)의 구현.
class DisabledTranslationService implements TranslationService {
  const DisabledTranslationService();

  @override
  Future<String> translate(String text) {
    throw const TranslationException(TranslationFailure.disabled);
  }
}
