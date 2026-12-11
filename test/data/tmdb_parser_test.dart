import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/data/models/omdb_parser.dart';
import 'package:moviegacha/data/models/tmdb_parser.dart';
import 'package:moviegacha/domain/models/movie_detail.dart';

void main() {
  test('parses a discover page and drops a missing id', () {
    final page = parseDiscoverPage(<String, dynamic>{
      'page': 2,
      'total_pages': 800,
      'total_results': 1000,
      'results': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 101,
          'title': '기생충',
          'original_title': '기생충',
          'poster_path': '/poster.jpg',
          'release_date': '2019-05-30',
          'vote_average': 8.5,
          'vote_count': 10,
          'genre_ids': <int>[18, 53],
          'adult': false,
        },
        <String, dynamic>{'title': 'id 없음'},
      ],
    });

    expect(page.page, 2);
    expect(page.totalPages, 800);
    expect(page.results, hasLength(1));
    expect(page.results.single.title, '기생충');
    expect(page.results.single.genreIds, <int>[18, 53]);
  });

  test('keeps only the director and the KR watch offers', () {
    final movie = parseMovie(<String, dynamic>{
      'id': 101,
      'title': '',
      'original_title': 'Parasite',
      'overview': '',
      'runtime': 132,
      'release_date': '2019-05-30',
      'vote_average': 8.56,
      'vote_count': 20,
      'original_language': 'ko',
      'origin_country': <String>['KR'],
      'genres': <Map<String, dynamic>>[
        <String, dynamic>{'id': 18, 'name': '드라마'},
      ],
      'credits': <String, dynamic>{
        'cast': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'Song Kang-ho',
            'original_name': '송강호',
            'character': 'Ki-taek',
            'order': 0,
          },
        ],
        'crew': <Map<String, dynamic>>[
          <String, dynamic>{'name': 'Bong Joon-ho', 'job': 'Director'},
          <String, dynamic>{'name': 'Someone', 'job': 'Writer'},
        ],
      },
      'reviews': <String, dynamic>{
        'results': <Map<String, dynamic>>[
          <String, dynamic>{
            'author': 'neo',
            'content': '  여운이 남는다.  ',
            'author_details': <String, dynamic>{'rating': 9, 'name': '네오'},
          },
        ],
      },
      'external_ids': <String, dynamic>{'imdb_id': 'tt6751668'},
      'watch/providers': <String, dynamic>{
        'results': <String, dynamic>{
          'US': <String, dynamic>{
            'flatrate': <Map<String, dynamic>>[
              <String, dynamic>{'provider_name': 'Hulu', 'display_priority': 1},
            ],
          },
          'KR': <String, dynamic>{
            'link': 'https://www.justwatch.com/kr/movie/parasite',
            'flatrate': <Map<String, dynamic>>[
              <String, dynamic>{
                'provider_id': 8,
                'provider_name': 'Netflix',
                'logo_path': '/netflix.jpg',
                'display_priority': 1,
              },
            ],
            'rent': <Map<String, dynamic>>[
              <String, dynamic>{'provider_name': 'Google Play', 'display_priority': 2},
            ],
          },
        },
      },
    });

    expect(movie.directors, <String>['Bong Joon-ho']);
    expect(movie.cast.single.name, 'Song Kang-ho (송강호)');
    expect(movie.flatrate.single.providerName, 'Netflix');
    expect(movie.flatrate.single.providerId, 8);
    expect(movie.flatrate.single.type, WatchOfferType.flatrate);
    expect(
      movie.flatrate.single.logoUrl,
      'https://image.tmdb.org/t/p/w92/netflix.jpg',
    );
    expect(movie.rent.single.providerName, 'Google Play');
    expect(movie.buy, isEmpty);
    expect(movie.justWatchLink, 'https://www.justwatch.com/kr/movie/parasite');
    expect(movie.imdbId, 'tt6751668');
    expect(movie.originCountryCode, 'KR');
    expect(movie.reviews.single.author, '네오');
    expect(movie.reviews.single.content, '여운이 남는다.');
    expect(movie.needsEnglishText, isTrue);
  });

  test('maps OMDb rating sources and ignores a failed response', () {
    final ratings = parseOmdbRatings(<String, dynamic>{
      'Response': 'True',
      'imdbVotes': '1,034,567',
      'Ratings': <Map<String, dynamic>>[
        <String, dynamic>{'Source': 'Internet Movie Database', 'Value': '8.5/10'},
        <String, dynamic>{'Source': 'Rotten Tomatoes', 'Value': '99%'},
        <String, dynamic>{'Source': 'Metacritic', 'Value': '96/100'},
      ],
    });
    expect(ratings.map((rating) => rating.source), <String>[
      'IMDb',
      'Rotten Tomatoes',
      'Metacritic',
    ]);
    expect(ratings.first.votes, 1034567);
    expect(ratings[1].votes, isNull);
    expect(parseVoteCount('N/A'), isNull);
    expect(
      parseOmdbRatings(<String, dynamic>{'Response': 'False', 'Error': 'not found'}),
      isEmpty,
    );
  });
}
