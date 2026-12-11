enum WatchOfferType { flatrate, rent, buy }

class WatchOffer {
  const WatchOffer({
    required this.providerName,
    required this.type,
    this.providerId,
    this.logoUrl,
  });

  final String providerName;
  final WatchOfferType type;

  /// TMDB `provider_id`. 검색 URL을 고를 때 사용합니다.
  final int? providerId;
  final String? logoUrl;
}

class CastMember {
  const CastMember({required this.name, this.character});

  final String name;
  final String? character;
}

class RatingScore {
  const RatingScore({required this.source, required this.value, this.votes});

  final String source;
  final String value;

  /// 이 점수를 만든 표 수(TMDB vote_count, IMDb imdbVotes). 모르면 null.
  final int? votes;
}

class UserReview {
  const UserReview({
    required this.author,
    required this.content,
    this.rating,
    this.createdAt,
  });

  final String author;
  final String content;
  final double? rating;
  final String? createdAt;
}

class MovieDetail {
  const MovieDetail({
    required this.id,
    required this.title,
    required this.originalTitle,
    required this.genres,
    required this.directors,
    required this.cast,
    required this.overview,
    required this.ratings,
    required this.reviews,
    required this.criticQuotes,
    required this.flatrate,
    required this.rent,
    required this.buy,
    this.posterUrl,
    this.backdropUrl,
    this.year,
    this.runtimeMinutes,
    this.originCountryCode,
    this.originalLanguageCode,
    this.justWatchLink,
    this.omdbQuotaExceeded = false,
    this.tagline = '',
  });

  final int id;
  final String title;
  final String originalTitle;
  final String? posterUrl;

  /// 가로 배경 이미지(TMDB backdrop, w780). 결과 카드 맨 위 히어로에 쓰고, 없으면 null.
  final String? backdropUrl;
  final int? year;
  final int? runtimeMinutes;
  final List<String> genres;
  final List<String> directors;
  final List<CastMember> cast;
  final String overview;

  /// 한 줄 홍보 문구. 없으면 빈 문자열. 한국어가 없으면 영어일 수 있습니다.
  final String tagline;
  final List<RatingScore> ratings;
  final List<UserReview> reviews;
  final List<CriticQuote> criticQuotes;
  final List<WatchOffer> flatrate;
  final List<WatchOffer> rent;
  final List<WatchOffer> buy;
  final String? originCountryCode;
  final String? originalLanguageCode;
  final String? justWatchLink;

  /// OMDb 일일 한도 때문에 IMDb, Rotten Tomatoes, Metacritic을 가져오지 못했습니다.
  final bool omdbQuotaExceeded;

  MovieDetail copyWith({
    List<RatingScore>? ratings,
    List<UserReview>? reviews,
    List<CriticQuote>? criticQuotes,
  }) {
    return MovieDetail(
      id: id,
      title: title,
      originalTitle: originalTitle,
      posterUrl: posterUrl,
      backdropUrl: backdropUrl,
      year: year,
      runtimeMinutes: runtimeMinutes,
      genres: genres,
      directors: directors,
      cast: cast,
      overview: overview,
      tagline: tagline,
      ratings: ratings ?? this.ratings,
      reviews: reviews ?? this.reviews,
      criticQuotes: criticQuotes ?? this.criticQuotes,
      flatrate: flatrate,
      rent: rent,
      buy: buy,
      originCountryCode: originCountryCode,
      originalLanguageCode: originalLanguageCode,
      justWatchLink: justWatchLink,
      omdbQuotaExceeded: omdbQuotaExceeded,
    );
  }
}

class CriticQuote {
  const CriticQuote({required this.source, required this.text, this.author});

  final String source;
  final String text;
  final String? author;
}

/// 평론 한줄을 만들 때 구현체에 넘기는 재료.
///
/// 공식 무료 평론 API가 없으므로 지금은 리뷰 발췌와 평점만 채웁니다.
/// 다른 출처를 붙일 때도 이 요청 객체를 그대로 사용합니다.
class CriticQuoteQuery {
  const CriticQuoteQuery({
    required this.movieId,
    required this.reviews,
    required this.ratings,
    this.imdbId,
  });

  final int movieId;
  final String? imdbId;
  final List<UserReview> reviews;
  final List<RatingScore> ratings;
}
