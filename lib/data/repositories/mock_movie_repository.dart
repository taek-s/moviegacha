import '../../core/error/app_exception.dart';
import '../../domain/models/discover_page.dart';
import '../../domain/models/genre.dart';
import '../../domain/models/movie_detail.dart';
import '../../domain/models/movie_filters.dart';
import '../../domain/models/person.dart';
import '../../domain/models/watch_provider.dart';
import '../../domain/repositories/movie_repository.dart';
import '../../domain/services/critic_quote_provider.dart';
import '../services/demo_catalog.dart';

/// 키 없이 앱을 돌리기 위한 카탈로그.
///
/// discover 쿼리는 [DiscoverQueryBuilder]가 만드는 TMDB 파라미터를 그대로 해석합니다.
class MockMovieRepository implements MovieRepository {
  MockMovieRepository({
    required this._criticQuotes,
    List<DemoMovie>? movies,
    this.pageSize = 20,
  }) : _movies = movies ?? demoCatalog;

  final List<DemoMovie> _movies;
  final CriticQuoteProvider _criticQuotes;
  final int pageSize;

  @override
  Future<List<Genre>> genres() async => tmdbMovieGenres;

  @override
  Future<DiscoverPage> discover({
    required Map<String, String> query,
    required int page,
  }) async {
    final filters = _filtersFromQuery(query);
    final matched = _movies.where((DemoMovie movie) => _matches(movie, filters)).toList()
      ..sort((DemoMovie a, DemoMovie b) {
        final byPopularity = b.popularity.compareTo(a.popularity);
        if (byPopularity != 0) {
          return byPopularity;
        }
        return a.detail.id.compareTo(b.detail.id);
      });
    final total = matched.length;
    if (total == 0) {
      return DiscoverPage(
        page: page,
        totalPages: 0,
        totalResults: 0,
        results: const <MovieSummary>[],
      );
    }
    final totalPages = (total + pageSize - 1) ~/ pageSize;
    final safePage = page < 1 ? 1 : page;
    final start = (safePage - 1) * pageSize;
    if (start >= total) {
      return DiscoverPage(
        page: safePage,
        totalPages: totalPages,
        totalResults: total,
        results: const <MovieSummary>[],
      );
    }
    final end = start + pageSize > total ? total : start + pageSize;
    return DiscoverPage(
      page: safePage,
      totalPages: totalPages,
      totalResults: total,
      results: matched.sublist(start, end).map(_summary).toList(),
    );
  }

  @override
  Future<List<StreamingProvider>> watchProviders() async => demoStreamingProviders;

  @override
  Future<MovieDetail> movieDetail(int id) async {
    for (final movie in _movies) {
      if (movie.detail.id != id) {
        continue;
      }
      final quotes = await _criticQuotes.load(
        CriticQuoteQuery(
          movieId: id,
          reviews: movie.detail.reviews,
          ratings: movie.detail.ratings,
        ),
      );
      return movie.detail.copyWith(criticQuotes: quotes);
    }
    throw const ApiException('영화를 찾지 못했습니다.');
  }

  @override
  Future<List<PersonHit>> searchPeople(String query) async {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) {
      return const <PersonHit>[];
    }
    final names = <int, String>{};
    final directed = <int>{};
    final acted = <int>{};
    for (final movie in _movies) {
      for (final director in movie.directors) {
        names[director.id] = director.name;
        directed.add(director.id);
      }
      for (final actor in movie.cast) {
        names[actor.id] = actor.name;
        acted.add(actor.id);
      }
    }
    final hits = <PersonHit>[];
    for (final entry in names.entries) {
      if (!entry.value.toLowerCase().contains(needle)) {
        continue;
      }
      final knownFor = directed.contains(entry.key) && acted.contains(entry.key)
          ? '감독, 배우'
          : directed.contains(entry.key)
          ? '감독'
          : '배우';
      hits.add(PersonHit(id: entry.key, name: entry.value, knownFor: knownFor));
    }
    hits.sort((PersonHit a, PersonHit b) => a.name.compareTo(b.name));
    if (hits.length > 12) {
      return hits.sublist(0, 12);
    }
    return hits;
  }

  MovieSummary _summary(DemoMovie movie) {
    return MovieSummary(
      id: movie.detail.id,
      title: movie.detail.title,
      originalTitle: movie.detail.originalTitle,
      releaseDate: '${movie.year}-01-01',
      voteAverage: movie.voteAverage,
      voteCount: movie.voteCount,
      genreIds: movie.genreIds,
    );
  }

  bool _matches(DemoMovie movie, MovieFilters filters) {
    if (filters.genreIds.isNotEmpty && !filters.genreIds.any(movie.genreIds.contains)) {
      return false;
    }
    final country = filters.originCountry;
    if (country != null && movie.originCountry != country) {
      return false;
    }
    final language = filters.originalLanguage;
    if (language != null && movie.originalLanguage != language) {
      return false;
    }
    final director = filters.director;
    if (director != null &&
        !movie.directors.any((PersonCredit person) => person.id == director.id)) {
      return false;
    }
    final cast = filters.cast;
    if (cast != null && !movie.cast.any((PersonCredit person) => person.id == cast.id)) {
      return false;
    }
    final yearFrom = filters.yearFrom;
    if (yearFrom != null && movie.year < yearFrom) {
      return false;
    }
    final yearTo = filters.yearTo;
    if (yearTo != null && movie.year > yearTo) {
      return false;
    }
    final minRating = filters.minRating;
    if (minRating != null && movie.voteAverage < minRating) {
      return false;
    }
    final minVotes = filters.minVoteCount;
    if (minVotes != null && movie.voteCount < minVotes) {
      return false;
    }
    if (filters.providerIds.isNotEmpty &&
        !movie.detail.flatrate.any(
          (WatchOffer offer) => filters.providerIds.contains(offer.providerId),
        )) {
      return false;
    }
    final runtime = movie.detail.runtimeMinutes;
    final runtimeMin = filters.runtimeMin;
    if (runtimeMin != null && (runtime == null || runtime < runtimeMin)) {
      return false;
    }
    final runtimeMax = filters.runtimeMax;
    if (runtimeMax != null && (runtime == null || runtime > runtimeMax)) {
      return false;
    }
    return true;
  }

  MovieFilters _filtersFromQuery(Map<String, String> query) {
    final genres = (query['with_genres'] ?? '')
        .split(RegExp(r'[|,]'))
        .where((String part) => part.isNotEmpty)
        .map(int.parse)
        .toList();
    final crew = query['with_crew'];
    final cast = query['with_cast'];
    final from = query['primary_release_date.gte'];
    final to = query['primary_release_date.lte'];
    final rating = query['vote_average.gte'];
    final votes = query['vote_count.gte'];
    final providers = (query['with_watch_providers'] ?? '')
        .split(RegExp(r'[|,]'))
        .where((String part) => part.isNotEmpty)
        .map(int.parse)
        .toList();
    final runtimeMin = query['with_runtime.gte'];
    final runtimeMax = query['with_runtime.lte'];
    return MovieFilters(
      genreIds: genres,
      originCountry: query['with_origin_country'],
      originalLanguage: query['with_original_language'],
      director: crew == null ? null : SelectedPerson(id: int.parse(crew), name: '감독'),
      cast: cast == null ? null : SelectedPerson(id: int.parse(cast), name: '출연'),
      yearFrom: from == null ? null : int.parse(from.substring(0, 4)),
      yearTo: to == null ? null : int.parse(to.substring(0, 4)),
      minRating: rating == null ? null : double.parse(rating),
      minVoteCount: votes == null ? null : int.parse(votes),
      providerIds: providers,
      runtimeMin: runtimeMin == null ? null : int.parse(runtimeMin),
      runtimeMax: runtimeMax == null ? null : int.parse(runtimeMax),
    ).normalized();
  }
}
