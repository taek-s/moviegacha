import '../../domain/models/discover_page.dart';
import '../../domain/models/genre.dart';
import '../../domain/models/movie_detail.dart';
import '../../domain/models/person.dart';
import '../../domain/models/watch_provider.dart';
import '../../domain/repositories/movie_repository.dart';
import '../../domain/services/critic_quote_provider.dart';
import '../models/tmdb_movie_payload.dart';
import '../services/omdb_service.dart';
import '../services/tmdb_service.dart';

class TmdbMovieRepository implements MovieRepository {
  TmdbMovieRepository({
    required this._tmdb,
    required this._omdb,
    required this._criticQuotes,
  });

  final TmdbService _tmdb;
  final OmdbService _omdb;
  final CriticQuoteProvider _criticQuotes;

  @override
  Future<List<Genre>> genres() async {
    final loaded = await _tmdb.genres();
    if (loaded.isEmpty) {
      return tmdbMovieGenres;
    }
    return loaded;
  }

  @override
  Future<DiscoverPage> discover({
    required Map<String, String> query,
    required int page,
  }) {
    return _tmdb.discover(query: query, page: page);
  }

  @override
  Future<List<PersonHit>> searchPeople(String query) {
    return _tmdb.searchPeople(query.trim());
  }

  @override
  Future<List<StreamingProvider>> watchProviders() => _tmdb.watchProviders();

  @override
  Future<MovieDetail> movieDetail(int id) async {
    var payload = await _tmdb.movie(
      id: id,
      language: 'ko-KR',
      includeExtras: true,
    );
    if (payload.needsEnglishText) {
      try {
        final english = await _tmdb.movie(
          id: id,
          language: 'en-US',
          includeExtras: false,
        );
        payload = payload.mergeEmptyText(english);
      } on Object {
        // 한국어 본문이 비어 있어도 영어 보조 요청 실패로 전체를 깨지 않습니다.
      }
    }
    if (payload.reviews.isEmpty) {
      try {
        final reviews = await _tmdb.reviews(id: id, language: 'en-US');
        if (reviews.isNotEmpty) {
          payload = payload.withReviews(reviews);
        }
      } on Object {
        // 리뷰가 없어도 작품 정보는 보여 줍니다.
      }
    }

    final ratings = <RatingScore>[];
    final vote = payload.voteAverage;
    if (vote != null && payload.voteCount > 0) {
      ratings.add(RatingScore(source: 'TMDB', value: _score(vote), votes: payload.voteCount));
    }
    final imdbId = payload.imdbId;
    var omdbQuotaExceeded = false;
    if (imdbId != null && _omdb.enabled) {
      final lookup = await _omdb.lookup(imdbId);
      ratings.addAll(lookup.ratings);
      omdbQuotaExceeded = lookup.quotaExceeded && lookup.ratings.isEmpty;
    }

    final quotes = await _criticQuotes.load(
      CriticQuoteQuery(
        movieId: payload.id,
        imdbId: imdbId,
        reviews: payload.reviews,
        ratings: ratings,
      ),
    );
    return _toDetail(
      payload,
      ratings: ratings,
      quotes: quotes,
      omdbQuotaExceeded: omdbQuotaExceeded,
    );
  }

  MovieDetail _toDetail(
    TmdbMoviePayload payload, {
    required List<RatingScore> ratings,
    required List<CriticQuote> quotes,
    required bool omdbQuotaExceeded,
  }) {
    final original = payload.originalTitle.trim();
    final localized = payload.title.trim();
    final title = localized.isNotEmpty ? localized : (original.isNotEmpty ? original : '제목 없음');
    final overview = payload.overview.trim().isEmpty ? '줄거리 정보가 없습니다.' : payload.overview.trim();
    return MovieDetail(
      id: payload.id,
      title: title,
      originalTitle: original.isEmpty ? title : original,
      posterUrl: tmdbImageUrl(payload.posterPath, size: 'w500'),
      backdropUrl: tmdbImageUrl(payload.backdropPath, size: 'w780'),
      year: yearFromReleaseDate(payload.releaseDate),
      runtimeMinutes: payload.runtime,
      genres: payload.genres,
      directors: payload.directors,
      cast: payload.cast,
      overview: overview,
      tagline: payload.tagline.trim(),
      ratings: ratings,
      reviews: payload.reviews,
      criticQuotes: quotes,
      flatrate: payload.flatrate,
      rent: payload.rent,
      buy: payload.buy,
      originCountryCode: payload.originCountryCode,
      originalLanguageCode: payload.originalLanguageCode,
      justWatchLink: payload.justWatchLink,
      omdbQuotaExceeded: omdbQuotaExceeded,
    );
  }

  String _score(double value) {
    final rounded = (value * 10).round() / 10;
    return '${rounded.toStringAsFixed(1)}/10';
  }
}
