import '../../domain/models/movie_detail.dart';

class TmdbMoviePayload {
  const TmdbMoviePayload({
    required this.id,
    required this.title,
    required this.originalTitle,
    required this.overview,
    required this.genres,
    required this.directors,
    required this.cast,
    required this.reviews,
    required this.voteCount,
    required this.flatrate,
    required this.rent,
    required this.buy,
    this.posterPath,
    this.backdropPath,
    this.releaseDate,
    this.runtime,
    this.imdbId,
    this.voteAverage,
    this.originCountryCode,
    this.originalLanguageCode,
    this.justWatchLink,
    this.tagline = '',
  });

  final int id;
  final String title;
  final String originalTitle;
  final String overview;
  final String? posterPath;
  final String? backdropPath;
  final String? releaseDate;
  final int? runtime;
  final List<String> genres;
  final List<String> directors;
  final List<CastMember> cast;
  final List<UserReview> reviews;
  final String? imdbId;
  final double? voteAverage;
  final int voteCount;
  final String? originCountryCode;
  final String? originalLanguageCode;
  final List<WatchOffer> flatrate;
  final List<WatchOffer> rent;
  final List<WatchOffer> buy;
  final String? justWatchLink;

  /// 한 줄 홍보 문구. 없으면 빈 문자열.
  final String tagline;

  bool get needsEnglishText =>
      title.trim().isEmpty || overview.trim().isEmpty || tagline.trim().isEmpty;

  TmdbMoviePayload mergeEmptyText(TmdbMoviePayload fallback) {
    return TmdbMoviePayload(
      id: id,
      title: title.trim().isEmpty ? fallback.title : title,
      originalTitle: originalTitle.trim().isEmpty ? fallback.originalTitle : originalTitle,
      overview: overview.trim().isEmpty ? fallback.overview : overview,
      tagline: tagline.trim().isEmpty ? fallback.tagline : tagline,
      posterPath: posterPath ?? fallback.posterPath,
      backdropPath: backdropPath ?? fallback.backdropPath,
      releaseDate: releaseDate ?? fallback.releaseDate,
      runtime: runtime ?? fallback.runtime,
      genres: genres.isEmpty ? fallback.genres : genres,
      directors: directors.isEmpty ? fallback.directors : directors,
      cast: cast.isEmpty ? fallback.cast : cast,
      reviews: reviews,
      imdbId: imdbId ?? fallback.imdbId,
      voteAverage: voteAverage ?? fallback.voteAverage,
      voteCount: voteCount == 0 ? fallback.voteCount : voteCount,
      originCountryCode: originCountryCode ?? fallback.originCountryCode,
      originalLanguageCode: originalLanguageCode ?? fallback.originalLanguageCode,
      flatrate: flatrate,
      rent: rent,
      buy: buy,
      justWatchLink: justWatchLink,
    );
  }

  TmdbMoviePayload withReviews(List<UserReview> next) {
    return TmdbMoviePayload(
      id: id,
      title: title,
      originalTitle: originalTitle,
      overview: overview,
      tagline: tagline,
      posterPath: posterPath,
      backdropPath: backdropPath,
      releaseDate: releaseDate,
      runtime: runtime,
      genres: genres,
      directors: directors,
      cast: cast,
      reviews: next,
      imdbId: imdbId,
      voteAverage: voteAverage,
      voteCount: voteCount,
      originCountryCode: originCountryCode,
      originalLanguageCode: originalLanguageCode,
      flatrate: flatrate,
      rent: rent,
      buy: buy,
      justWatchLink: justWatchLink,
    );
  }
}

String? tmdbImageUrl(String? path, {required String size}) {
  if (path == null || path.isEmpty) {
    return null;
  }
  if (path.startsWith('http://') || path.startsWith('https://')) {
    return path;
  }
  return 'https://image.tmdb.org/t/p/$size$path';
}

int? yearFromReleaseDate(String? date) {
  if (date == null || date.length < 4) {
    return null;
  }
  return int.tryParse(date.substring(0, 4));
}
