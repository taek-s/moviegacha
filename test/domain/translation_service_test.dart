import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/domain/translation/translation_service.dart';

class _Counting implements TranslationService {
  _Counting({this.failFirst = false});

  final bool failFirst;
  final List<String> calls = <String>[];

  @override
  Future<String> translate(String text) async {
    calls.add(text);
    if (failFirst && calls.length == 1) {
      throw const TranslationException(TranslationFailure.unavailable);
    }
    return '번역:$text';
  }
}

void main() {
  test('only English text needs translation', () {
    expect(needsKoreanTranslation('A thief who steals corporate secrets.'), isTrue);
    expect(needsKoreanTranslation('여운이 오래 남는 영화입니다.'), isFalse);
    expect(needsKoreanTranslation('기생충 (Parasite) 은 정말 좋은 영화'), isFalse);
    expect(needsKoreanTranslation('2019'), isFalse);
    expect(needsKoreanTranslation(''), isFalse);
  });

  test('the cache key ignores surrounding whitespace and CRLF', () {
    expect(CachedTranslationService.cacheKey('  Hello\r\nworld \n'), 'Hello\nworld');
    expect(
      CachedTranslationService.cacheKey('Hello'),
      isNot(CachedTranslationService.cacheKey('hello')),
    );
  });

  test('the same text is translated once, also when asked at the same time', () async {
    final inner = _Counting();
    final service = CachedTranslationService(inner);
    final results = await Future.wait(<Future<String>>[
      service.translate('Hello world'),
      service.translate('  Hello world  '),
    ]);
    expect(results, <String>['번역:Hello world', '번역:Hello world']);
    expect(await service.translate('Hello world'), '번역:Hello world');
    expect(inner.calls, <String>['Hello world']);
    await service.translate('Another text');
    expect(inner.calls, hasLength(2));
  });

  test('a failed translation is not cached, so a retry can succeed', () async {
    final inner = _Counting(failFirst: true);
    final service = CachedTranslationService(inner);
    await expectLater(
      service.translate('Hello world'),
      throwsA(
        isA<TranslationException>().having(
          (TranslationException e) => e.failure,
          'failure',
          TranslationFailure.unavailable,
        ),
      ),
    );
    expect(await service.translate('Hello world'), '번역:Hello world');
    expect(inner.calls, hasLength(2));
  });

  test('the oldest entry is dropped beyond maxEntries', () async {
    final inner = _Counting();
    final service = CachedTranslationService(inner, maxEntries: 2);
    await service.translate('one one');
    await service.translate('two two');
    await service.translate('three three');
    await service.translate('one one');
    expect(inner.calls, <String>['one one', 'two two', 'three three', 'one one']);
  });
}
