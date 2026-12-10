import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/core/config/app_config.dart';
import 'package:moviegacha/core/network/proxy_endpoint.dart';

void main() {
  test(
    'builds proxy URLs without keys and with or without a trailing slash',
    () {
      for (final base in <String>[
        'https://proxy.test',
        'https://proxy.test/',
        ' https://proxy.test// ',
      ]) {
        final endpoint = ProxyEndpoint(base);
        expect(
          endpoint.uri('/tmdb/3/discover/movie', <String, String>{
            'page': '2',
          }).toString(),
          'https://proxy.test/tmdb/3/discover/movie?page=2',
        );
        expect(
          endpoint.uri('/omdb', <String, String>{'i': 'tt6751668'}).toString(),
          'https://proxy.test/omdb?i=tt6751668',
        );
      }
    },
  );

  test('keeps a base path prefix', () {
    final endpoint = ProxyEndpoint('https://example.test/api');
    expect(
      endpoint.uri('/tmdb/3/genre/movie/list').toString(),
      'https://example.test/api/tmdb/3/genre/movie/list',
    );
  });

  test('sends the app header and no credentials', () {
    expect(ProxyEndpoint.headers['X-App'], 'moviegacha');
    expect(
      ProxyEndpoint.headers.keys.map((k) => k.toLowerCase()),
      isNot(contains('authorization')),
    );
  });

  test('defaults to the deployed proxy and is not in demo mode', () {
    const config = AppConfig(
      apiBaseUrl: AppConfig.defaultApiBaseUrl,
      forceDemo: false,
    );
    expect(AppConfig.defaultApiBaseUrl, startsWith('https://'));
    expect(config.demoMode, isFalse);
    expect(const AppConfig(apiBaseUrl: '', forceDemo: false).demoMode, isTrue);
    expect(
      const AppConfig(
        apiBaseUrl: AppConfig.defaultApiBaseUrl,
        forceDemo: true,
      ).demoMode,
      isTrue,
    );
  });
}
