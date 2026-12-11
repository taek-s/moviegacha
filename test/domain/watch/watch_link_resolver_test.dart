import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/domain/watch/watch_link_resolver.dart';

void main() {
  const resolver = WatchLinkResolver();
  const tmdbLink = 'https://www.themoviedb.org/movie/496243-gisaengchung/watch?locale=KR';

  test('verified web searches encode a Korean title', () {
    expect(
      resolver.providerSearchUri(providerId: 97, title: '기생충').toString(),
      'https://watcha.com/search?query=%EA%B8%B0%EC%83%9D%EC%B6%A9',
    );
    expect(
      resolver.providerSearchUri(providerId: 2, title: '기생충').toString(),
      'https://tv.apple.com/kr/search?term=%EA%B8%B0%EC%83%9D%EC%B6%A9',
    );
    expect(
      resolver.providerSearchUri(providerId: 350, title: '기생충').toString(),
      'https://tv.apple.com/kr/search?term=%EA%B8%B0%EC%83%9D%EC%B6%A9',
    );
    expect(
      resolver.providerSearchUri(providerId: 119, title: '기생충').toString(),
      'https://www.primevideo.com/region/fe/search/ref=atv_nb_sug?ie=UTF8&phrase=%EA%B8%B0%EC%83%9D%EC%B6%A9',
    );
    expect(
      resolver.providerSearchUri(providerId: 3, title: '기생충').toString(),
      'https://play.google.com/store/search?q=%EA%B8%B0%EC%83%9D%EC%B6%A9&c=movies',
    );
  });

  test('login-walled or unverified searches are not used', () {
    for (final id in const <int>[8, 175, 1796, 337, 356, 1883, 97000]) {
      expect(
        resolver.providerSearchUri(providerId: id, title: '기생충'),
        isNull,
        reason: '$id',
      );
    }
  });

  test('encodes spaces and reserved characters in the query', () {
    final uri = resolver.providerSearchUri(providerId: 97, title: 'A & B');
    expect(uri.toString(), 'https://watcha.com/search?query=A+%26+B');
    expect(uri!.queryParameters['query'], 'A & B');
  });

  test('the TMDB watch page comes first, with the verified search as fallback', () {
    final watcha = resolver.resolve(providerId: 97, title: '기생충', tmdbWatchLink: tmdbLink)!;
    expect(watcha.kind, WatchLinkKind.tmdbWatch);
    expect(watcha.uri.toString(), tmdbLink);
    expect(watcha.fallback?.host, 'watcha.com');

    final netflix = resolver.resolve(providerId: 8, title: '기생충', tmdbWatchLink: tmdbLink)!;
    expect(netflix.kind, WatchLinkKind.tmdbWatch);
    expect(netflix.fallback, isNull);
  });

  test('without a TMDB link a verified search is used', () {
    final resolved = resolver.resolve(providerId: 2, title: '기생충')!;
    expect(resolved.kind, WatchLinkKind.providerSearch);
    expect(resolved.uri.host, 'tv.apple.com');
  });

  test('drops unsafe links and reports no destination', () {
    expect(resolver.tmdbWatchUri('javascript:alert(1)'), isNull);
    expect(
      resolver.resolve(providerId: null, title: '기생충', tmdbWatchLink: 'javascript:alert(1)'),
      isNull,
    );
    expect(resolver.resolve(providerId: 8, title: '기생충'), isNull);
  });

  test('a failed TMDB launch falls back to the verified search', () async {
    final calls = <Uri>[];
    final opener = WatchLinkOpener(
      launch: (Uri uri) async {
        calls.add(uri);
        return uri.host != 'www.themoviedb.org';
      },
    );
    final result = await opener.open(providerId: 97, title: '기생충', tmdbWatchLink: tmdbLink);
    expect(result, WatchOpenResult.openedSearch);
    expect(calls.map((Uri uri) => uri.host), <String>['www.themoviedb.org', 'watcha.com']);
  });

  test('an exception from the launch still falls back', () async {
    final opener = WatchLinkOpener(
      launch: (Uri uri) async {
        if (uri.host.contains('themoviedb')) {
          throw StateError('no handler');
        }
        return true;
      },
    );
    final result = await opener.open(providerId: 2, title: '기생충', tmdbWatchLink: tmdbLink);
    expect(result, WatchOpenResult.openedSearch);
  });

  test('a successful TMDB launch does not open the fallback', () async {
    final calls = <Uri>[];
    final opener = WatchLinkOpener(
      launch: (Uri uri) async {
        calls.add(uri);
        return true;
      },
    );
    final result = await opener.open(providerId: 97, title: '기생충', tmdbWatchLink: tmdbLink);
    expect(result, WatchOpenResult.openedTmdb);
    expect(calls, hasLength(1));
  });
}
