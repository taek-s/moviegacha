import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/domain/watch/watch_link_resolver.dart';

void main() {
  const resolver = WatchLinkResolver();
  const tmdbLink = 'https://www.themoviedb.org/movie/496243-gisaengchung/watch?locale=KR';

  test('Netflix search encodes a Korean title', () {
    final uri = resolver.providerSearchUri(providerId: 8, title: '기생충');
    expect(
      uri.toString(),
      'https://www.netflix.com/search?q=%EA%B8%B0%EC%83%9D%EC%B6%A9',
    );
  });

  test('confirmed providers build their own search urls', () {
    expect(
      resolver.providerSearchUri(providerId: 97, title: '기생충').toString(),
      'https://watcha.com/search?query=%EA%B8%B0%EC%83%9D%EC%B6%A9',
    );
    expect(
      resolver.providerSearchUri(providerId: 356, title: '기생충').toString(),
      'https://www.wavve.com/search?searchWord=%EA%B8%B0%EC%83%9D%EC%B6%A9',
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
      resolver.providerSearchUri(providerId: 3, title: '기생충').toString(),
      'https://play.google.com/store/search?q=%EA%B8%B0%EC%83%9D%EC%B6%A9&c=movies',
    );
    expect(
      resolver.providerSearchUri(providerId: 1796, title: 'Parasite').toString(),
      'https://www.netflix.com/search?q=Parasite',
    );
  });

  test('encodes spaces and reserved characters in the query', () {
    final uri = resolver.providerSearchUri(providerId: 8, title: 'A & B');
    expect(uri.toString(), 'https://www.netflix.com/search?q=A+%26+B');
  });

  test('Disney Plus and unknown providers use the TMDB watch link', () {
    final disney = resolver.resolve(
      providerId: 337,
      title: '기생충',
      tmdbWatchLink: tmdbLink,
    );
    final unknown = resolver.resolve(
      providerId: 1882,
      title: '기생충',
      tmdbWatchLink: tmdbLink,
    );

    expect(disney, isNotNull);
    expect(disney!.kind, WatchLinkKind.tmdbWatch);
    expect(disney.uri.toString(), tmdbLink);
    expect(unknown!.kind, WatchLinkKind.tmdbWatch);
    expect(unknown.uri.toString(), tmdbLink);
  });

  test('a blank title skips search and uses the TMDB link', () {
    expect(resolver.providerSearchUri(providerId: 8, title: '  '), isNull);
    final resolved = resolver.resolve(
      providerId: 8,
      title: ' ',
      tmdbWatchLink: tmdbLink,
    );
    expect(resolved!.kind, WatchLinkKind.tmdbWatch);
  });

  test('drops unsafe links and reports no destination', () {
    expect(resolver.tmdbWatchUri('javascript:alert(1)'), isNull);
    expect(
      resolver.resolve(
        providerId: null,
        title: '기생충',
        tmdbWatchLink: 'javascript:alert(1)',
      ),
      isNull,
    );
    expect(resolver.resolve(providerId: 999, title: '기생충'), isNull);
  });

  test('a failed search launch opens the TMDB watch link', () async {
    final calls = <Uri>[];
    final opener = WatchLinkOpener(
      launch: (Uri uri) async {
        calls.add(uri);
        return uri.host != 'www.netflix.com';
      },
    );

    final result = await opener.open(
      providerId: 8,
      title: '기생충',
      tmdbWatchLink: tmdbLink,
    );

    expect(result, WatchOpenResult.openedTmdb);
    expect(calls.map((Uri uri) => uri.host), <String>[
      'www.netflix.com',
      'www.themoviedb.org',
    ]);
  });

  test('an exception from the search launch still falls back', () async {
    final opener = WatchLinkOpener(
      launch: (Uri uri) async {
        if (uri.host.contains('netflix')) {
          throw StateError('no handler');
        }
        return true;
      },
    );

    final result = await opener.open(
      providerId: 8,
      title: '기생충',
      tmdbWatchLink: tmdbLink,
    );

    expect(result, WatchOpenResult.openedTmdb);
  });

  test('a successful search does not open the fallback', () async {
    final calls = <Uri>[];
    final opener = WatchLinkOpener(
      launch: (Uri uri) async {
        calls.add(uri);
        return true;
      },
    );

    final result = await opener.open(
      providerId: 8,
      title: '기생충',
      tmdbWatchLink: tmdbLink,
    );

    expect(result, WatchOpenResult.openedSearch);
    expect(calls, hasLength(1));
  });
}
