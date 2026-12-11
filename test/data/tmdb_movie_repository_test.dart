import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:moviegacha/core/network/json_http.dart';
import 'package:moviegacha/core/network/proxy_endpoint.dart';
import 'package:moviegacha/data/providers/default_critic_quotes.dart';
import 'package:moviegacha/data/repositories/tmdb_movie_repository.dart';
import 'package:moviegacha/data/services/omdb_service.dart';
import 'package:moviegacha/data/services/tmdb_service.dart';
import 'package:moviegacha/domain/services/critic_quote_provider.dart';

void main() {
  test('fills empty Korean text from English and keeps KR providers', () async {
    final client = MockClient((http.Request request) async {
      expect(request.url.host, 'proxy.test');
      expect(request.headers['X-App'], 'moviegacha');
      expect(request.headers.containsKey('Authorization'), isFalse);
      expect(request.url.queryParameters.containsKey('apikey'), isFalse);
      expect(request.url.queryParameters.containsKey('api_key'), isFalse);
      if (request.url.path == '/tmdb/3/movie/101' &&
          request.url.queryParameters['language'] == 'ko-KR') {
        expect(
          request.url.queryParameters['append_to_response'],
          'credits,reviews,external_ids,watch/providers',
        );
        return _jsonResponse(<String, dynamic>{
          'id': 101,
          'title': '기생충',
          'original_title': '기생충',
          'overview': '',
          'poster_path': '/poster.jpg',
          'backdrop_path': '/back.jpg',
          'release_date': '2019-05-30',
          'runtime': 132,
          'vote_average': 8.5,
          'vote_count': 10,
          'original_language': 'ko',
          'origin_country': <String>['KR'],
          'genres': <Map<String, dynamic>>[
            <String, dynamic>{'id': 18, 'name': '드라마'},
          ],
          'credits': <String, dynamic>{
            'cast': <Map<String, dynamic>>[],
            'crew': <Map<String, dynamic>>[
              <String, dynamic>{'name': '봉준호', 'job': 'Director'},
            ],
          },
          'reviews': <String, dynamic>{'results': <Object>[]},
          'external_ids': <String, dynamic>{'imdb_id': 'tt6751668'},
          'watch/providers': <String, dynamic>{
            'results': <String, dynamic>{
              'KR': <String, dynamic>{
                'link': 'https://www.justwatch.com/kr/movie/parasite',
                'flatrate': <Map<String, dynamic>>[
                  <String, dynamic>{'provider_name': 'TVING', 'display_priority': 1},
                ],
              },
            },
          },
        });
      }
      if (request.url.path == '/tmdb/3/movie/101' &&
          request.url.queryParameters['language'] == 'en-US') {
        return _jsonResponse(<String, dynamic>{
          'id': 101,
          'title': 'Parasite',
          'original_title': '기생충',
          'overview': 'A family scheme.',
          'tagline': 'Act like you own the place.',
        });
      }
      if (request.url.path == '/tmdb/3/movie/101/reviews') {
        return _jsonResponse(<String, dynamic>{
          'results': <Map<String, dynamic>>[
            <String, dynamic>{
              'author': 'ada',
              'content': 'Sharp and funny.',
              'author_details': <String, dynamic>{'rating': 8},
            },
          ],
        });
      }
      if (request.url.path == '/omdb') {
        expect(request.url.queryParameters['i'], 'tt6751668');
        return _jsonResponse(<String, dynamic>{
          'Response': 'True',
          'Ratings': <Map<String, dynamic>>[
            <String, dynamic>{
              'Source': 'Internet Movie Database',
              'Value': '8.5/10',
            },
            <String, dynamic>{'Source': 'Metacritic', 'Value': '96/100'},
          ],
        });
      }
      return http.Response('unexpected ${request.url}', 404);
    });

    final httpClient = JsonHttp(client);
    final endpoint = ProxyEndpoint('https://proxy.test/');
    final repository = TmdbMovieRepository(
      tmdb: TmdbService(http: httpClient, endpoint: endpoint),
      omdb: OmdbService(http: httpClient, endpoint: endpoint),
      criticQuotes: const CompositeCriticQuoteProvider(<CriticQuoteProvider>[
        MetacriticScoreQuoteProvider(),
        TmdbReviewExcerptProvider(),
      ]),
    );

    final detail = await repository.movieDetail(101);

    expect(detail.title, '기생충');
    expect(detail.backdropUrl, endsWith('/w780/back.jpg'));
    expect(detail.posterUrl, endsWith('/w500/poster.jpg'));
    expect(detail.overview, 'A family scheme.');
    expect(detail.tagline, 'Act like you own the place.');
    expect(detail.directors, <String>['봉준호']);
    expect(detail.flatrate.single.providerName, 'TVING');
    expect(detail.justWatchLink, contains('justwatch.com'));
    expect(
      detail.ratings.map((rating) => rating.source),
      containsAll(<String>[
        'TMDB',
        'IMDb',
        'Metacritic',
      ]),
    );
    expect(detail.reviews.single.content, 'Sharp and funny.');
    expect(detail.criticQuotes.map((quote) => quote.source), contains('Metacritic'));
  });
}

http.Response _jsonResponse(Map<String, dynamic> json) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(json)),
    200,
    headers: const <String, String>{'content-type': 'application/json; charset=utf-8'},
  );
}
