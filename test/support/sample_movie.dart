import 'package:moviegacha/domain/models/discover_page.dart';
import 'package:moviegacha/domain/models/movie_detail.dart';

MovieSummary sampleSummary({
  required int id,
  required String title,
}) {
  return MovieSummary(
    id: id,
    title: title,
    originalTitle: title,
    voteAverage: 8,
    voteCount: 100,
  );
}

MovieDetail sampleMovie({
  required int id,
  required String title,
  String originalTitle = 'Original',
}) {
  return MovieDetail(
    id: id,
    title: title,
    originalTitle: originalTitle,
    year: 2019,
    runtimeMinutes: 132,
    genres: const <String>['드라마', '스릴러'],
    directors: const <String>['봉준호'],
    cast: const <CastMember>[CastMember(name: '송강호', character: '기택')],
    overview: '데모 줄거리입니다.',
    ratings: const <RatingScore>[
      RatingScore(source: 'TMDB', value: '8.5/10', votes: 18000),
      RatingScore(source: 'IMDb', value: '8.5/10', votes: 1000000),
      RatingScore(source: 'Rotten Tomatoes', value: '99%'),
      RatingScore(source: 'Metacritic', value: '96/100'),
    ],
    reviews: const <UserReview>[
      UserReview(author: '테스터', content: '여운이 오래 남는 영화입니다.'),
    ],
    criticQuotes: const <CriticQuote>[
      CriticQuote(source: 'Metacritic', text: 'Metacritic 96/100'),
      CriticQuote(source: 'TMDB 리뷰', text: '여운이 오래 남는 영화입니다.', author: '테스터'),
    ],
    flatrate: const <WatchOffer>[
      WatchOffer(providerName: 'Netflix', type: WatchOfferType.flatrate),
    ],
    rent: const <WatchOffer>[],
    buy: const <WatchOffer>[],
    originCountryCode: 'KR',
    originalLanguageCode: 'ko',
    justWatchLink: 'https://www.justwatch.com/kr',
  );
}
