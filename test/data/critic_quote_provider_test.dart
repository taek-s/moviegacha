import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/data/providers/default_critic_quotes.dart';
import 'package:moviegacha/domain/models/movie_detail.dart';
import 'package:moviegacha/domain/services/critic_quote_provider.dart';

void main() {
  const query = CriticQuoteQuery(
    movieId: 1,
    imdbId: 'tt1',
    reviews: <UserReview>[
      UserReview(
        author: '네오',
        content: '한 줄로 줄이기에는 조금 긴 리뷰지만 핵심은 가족 이야기다. 마지막이 남는다.',
      ),
    ],
    ratings: <RatingScore>[
      RatingScore(source: 'TMDB', value: '8.5/10'),
      RatingScore(source: 'Metacritic', value: '96/100'),
    ],
  );

  test('default providers expose a Metacritic score and a TMDB excerpt', () async {
    const provider = CompositeCriticQuoteProvider(<CriticQuoteProvider>[
      MetacriticScoreQuoteProvider(),
      TmdbReviewExcerptProvider(maxChars: 20),
    ]);

    final quotes = await provider.load(query);

    expect(quotes.first.source, 'Metacritic');
    expect(quotes.first.text, 'Metacritic 96/100');
    expect(quotes.last.source, 'TMDB 리뷰');
    expect(quotes.last.author, '네오');
    expect(quotes.last.text.endsWith('…'), isTrue);
  });

  test('a custom provider can be composed without changing the card model', () async {
    final provider = CompositeCriticQuoteProvider(<CriticQuoteProvider>[
      const _FixedQuoteProvider(),
      const MetacriticScoreQuoteProvider(),
    ]);

    final quotes = await provider.load(query);

    expect(quotes.map((quote) => quote.source), <String>['테스트 출처', 'Metacritic']);
  });
}

class _FixedQuoteProvider implements CriticQuoteProvider {
  const _FixedQuoteProvider();

  @override
  String get id => 'fixed';

  @override
  Future<List<CriticQuote>> load(CriticQuoteQuery query) async {
    return const <CriticQuote>[CriticQuote(source: '테스트 출처', text: '좋은 영화')];
  }
}
