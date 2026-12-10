import '../../domain/models/movie_detail.dart';
import '../../domain/services/critic_quote_provider.dart';

/// Metacritic 점수만 한줄로 보여 줍니다. 평론 원문 API는 없습니다.
class MetacriticScoreQuoteProvider implements CriticQuoteProvider {
  const MetacriticScoreQuoteProvider();

  @override
  String get id => 'metacritic-score';

  @override
  Future<List<CriticQuote>> load(CriticQuoteQuery query) async {
    for (final rating in query.ratings) {
      if (rating.source == 'Metacritic' && rating.value.trim().isNotEmpty) {
        return <CriticQuote>[
          CriticQuote(source: 'Metacritic', text: 'Metacritic ${rating.value}'),
        ];
      }
    }
    return const <CriticQuote>[];
  }
}

/// TMDB 사용자 리뷰의 앞부분을 한줄평 자리에 표시합니다.
class TmdbReviewExcerptProvider implements CriticQuoteProvider {
  const TmdbReviewExcerptProvider({this.maxQuotes = 3, this.maxChars = 80});

  final int maxQuotes;
  final int maxChars;

  @override
  String get id => 'tmdb-review-excerpt';

  @override
  Future<List<CriticQuote>> load(CriticQuoteQuery query) async {
    final quotes = <CriticQuote>[];
    for (final review in query.reviews) {
      final text = _excerpt(review.content);
      if (text == null) {
        continue;
      }
      quotes.add(
        CriticQuote(
          source: 'TMDB 리뷰',
          text: text,
          author: review.author,
        ),
      );
      if (quotes.length >= maxQuotes) {
        break;
      }
    }
    return quotes;
  }

  String? _excerpt(String content) {
    final collapsed = content.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (collapsed.isEmpty) {
      return null;
    }
    if (collapsed.length <= maxChars) {
      return collapsed;
    }
    return '${collapsed.substring(0, maxChars).trim()}…';
  }
}
