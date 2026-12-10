import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:moviegacha/core/network/json_http.dart';
import 'package:moviegacha/core/network/proxy_endpoint.dart';
import 'package:moviegacha/data/services/omdb_ratings_cache.dart';
import 'package:moviegacha/data/services/omdb_service.dart';

void main() {
  final endpoint = ProxyEndpoint('https://proxy.test');

  const imdb = <String, dynamic>{
    'Response': 'True',
    'Ratings': <Map<String, dynamic>>[
      <String, dynamic>{'Source': 'Internet Movie Database', 'Value': '8.5/10'},
      <String, dynamic>{'Source': 'Rotten Tomatoes', 'Value': '99%'},
      <String, dynamic>{'Source': 'Metacritic', 'Value': '96/100'},
    ],
  };

  test('stores ratings per movie and does not call OMDb again', () async {
    var calls = 0;
    final client = MockClient((http.Request request) async {
      calls += 1;
      expect(request.url.toString(), 'https://proxy.test/omdb?i=tt6751668');
      expect(request.headers['X-App'], 'moviegacha');
      return _json(imdb);
    });
    final cache = MemoryOmdbRatingsCache();
    final service = OmdbService(
      http: JsonHttp(client),
      endpoint: endpoint,
      cache: cache,
    );

    final first = await service.lookup('tt6751668');
    final second = await service.lookup('TT6751668');

    expect(first.fromCache, isFalse);
    expect(first.ratings.map((rating) => rating.source), <String>[
      'IMDb',
      'Rotten Tomatoes',
      'Metacritic',
    ]);
    expect(second.fromCache, isTrue);
    expect(second.ratings, first.ratings);
    expect(calls, 1);
    expect(await cache.read('tt6751668'), isNotNull);
  });

  test('a quota response keeps the movie path and serves a later cached title', () async {
    final calls = <String>[];
    final cache = MemoryOmdbRatingsCache();
    await cache.write('tt0000001', const []);
    final client = MockClient((http.Request request) async {
      final id = request.url.queryParameters['i'] ?? '';
      calls.add(id);
      if (id == 'tt0000002') {
        return _json(<String, dynamic>{
          'Response': 'False',
          'Error': 'Request limit reached!',
        });
      }
      return _json(imdb);
    });
    final service = OmdbService(
      http: JsonHttp(client),
      endpoint: endpoint,
      cache: cache,
    );

    final limited = await service.lookup('tt0000002');
    final cached = await service.lookup('tt0000001');
    final skipped = await service.lookup('tt0000003');

    expect(limited.quotaExceeded, isTrue);
    expect(limited.ratings, isEmpty);
    expect(cached.fromCache, isTrue);
    expect(skipped.quotaExceeded, isTrue);
    expect(skipped.ratings, isEmpty);
    expect(calls, <String>['tt0000002']);
    expect(service.quotaExceeded, isTrue);
  });

  test('HTTP 401 is treated as a quota limit', () async {
    final client = MockClient((http.Request request) async {
      return http.Response.bytes(
        utf8.encode(
          jsonEncode(<String, dynamic>{
            'Response': 'False',
            'Error': 'Request limit reached!',
          }),
        ),
        401,
        headers: const <String, String>{'content-type': 'application/json; charset=utf-8'},
      );
    });
    final service = OmdbService(http: JsonHttp(client), endpoint: endpoint);

    final lookup = await service.lookup('tt9');

    expect(lookup.quotaExceeded, isTrue);
    expect(lookup.ratings, isEmpty);
  });

  test('a proxy 429 is treated as a quota limit', () async {
    final client = MockClient((http.Request request) async {
      return http.Response('{"error":"rate limited"}', 429);
    });
    final service = OmdbService(http: JsonHttp(client), endpoint: endpoint);

    final lookup = await service.lookup('tt6751668');

    expect(lookup.quotaExceeded, isTrue);
  });

  test('disabled service never calls the proxy', () async {
    var calls = 0;
    final client = MockClient((http.Request request) async {
      calls += 1;
      return _json(imdb);
    });
    final service = OmdbService(http: JsonHttp(client), endpoint: endpoint, enabled: false);

    final lookup = await service.lookup('tt6751668');

    expect(lookup.ratings, isEmpty);
    expect(calls, 0);
  });
}

http.Response _json(Map<String, dynamic> json) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(json)),
    200,
    headers: const <String, String>{'content-type': 'application/json; charset=utf-8'},
  );
}
