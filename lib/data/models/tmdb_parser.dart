import '../../core/error/app_exception.dart';
import '../../domain/models/discover_page.dart';
import '../../domain/models/genre.dart';
import '../../domain/models/movie_detail.dart';
import '../../domain/models/person.dart';
import '../../domain/models/watch_provider.dart';
import 'json_readers.dart';
import 'tmdb_movie_payload.dart';

void ensureTmdbOk(Map<String, dynamic> json) {
  final code = json['status_code'];
  if (code is int && code >= 400) {
    final message = readString(json['status_message']);
    throw ApiException(
      message.isEmpty ? '영화 정보를 불러오지 못했습니다. ($code)' : '영화 정보를 불러오지 못했습니다. $message',
    );
  }
}

DiscoverPage parseDiscoverPage(Map<String, dynamic> json) {
  ensureTmdbOk(json);
  final results = <MovieSummary>[];
  for (final item in readMaps(json['results'])) {
    final id = readInt(item['id']);
    if (id == null) {
      continue;
    }
    final originalTitle = readString(item['original_title']);
    final title = readString(item['title']);
    results.add(
      MovieSummary(
        id: id,
        title: title.isEmpty ? originalTitle : title,
        originalTitle: originalTitle.isEmpty ? title : originalTitle,
        posterPath: _nullable(item['poster_path']),
        releaseDate: _nullable(item['release_date']),
        voteAverage: readDouble(item['vote_average']) ?? 0,
        voteCount: readInt(item['vote_count']) ?? 0,
        genreIds: _intList(item['genre_ids']),
        adult: item['adult'] == true,
      ),
    );
  }
  return DiscoverPage(
    page: readInt(json['page']) ?? 1,
    totalPages: readInt(json['total_pages']) ?? 0,
    totalResults: readInt(json['total_results']) ?? results.length,
    results: results,
  );
}

List<Genre> parseGenres(Map<String, dynamic> json) {
  ensureTmdbOk(json);
  final genres = <Genre>[];
  for (final item in readMaps(json['genres'])) {
    final id = readInt(item['id']);
    final name = readString(item['name']);
    if (id == null || name.isEmpty) {
      continue;
    }
    genres.add(Genre(id: id, name: name));
  }
  return genres;
}

List<PersonHit> parsePeople(Map<String, dynamic> json) {
  ensureTmdbOk(json);
  final people = <PersonHit>[];
  for (final item in readMaps(json['results'])) {
    final id = readInt(item['id']);
    final name = _personLabel(item);
    if (id == null || name.isEmpty) {
      continue;
    }
    people.add(
      PersonHit(
        id: id,
        name: name,
        knownFor: _departmentKo(readString(item['known_for_department'])),
      ),
    );
  }
  return people;
}

List<UserReview> parseReviews(Map<String, dynamic> json) {
  ensureTmdbOk(json);
  final reviews = <UserReview>[];
  for (final item in readMaps(json['results'])) {
    final review = _review(item);
    if (review != null) {
      reviews.add(review);
    }
    if (reviews.length >= 5) {
      break;
    }
  }
  return reviews;
}

TmdbMoviePayload parseMovie(Map<String, dynamic> json) {
  ensureTmdbOk(json);
  final id = readInt(json['id']);
  if (id == null) {
    throw const ApiException('영화 정보를 불러오지 못했습니다.');
  }
  final credits = readMap(json['credits']);
  final crew = credits == null ? const <Map<String, dynamic>>[] : readMaps(credits['crew']);
  final cast = credits == null ? const <Map<String, dynamic>>[] : readMaps(credits['cast']);
  final directors = <String>[];
  for (final member in crew) {
    if (readString(member['job']) != 'Director') {
      continue;
    }
    final name = _personLabel(member);
    if (name.isNotEmpty) {
      directors.add(name);
    }
  }
  final orderedCast = List<Map<String, dynamic>>.of(cast)
    ..sort((Map<String, dynamic> a, Map<String, dynamic> b) => _order(a).compareTo(_order(b)));
  final castMembers = <CastMember>[];
  for (final member in orderedCast) {
    final name = _personLabel(member);
    if (name.isEmpty) {
      continue;
    }
    final character = readString(member['character']);
    castMembers.add(
      CastMember(name: name, character: character.isEmpty ? null : character),
    );
    if (castMembers.length >= 5) {
      break;
    }
  }

  final reviewsJson = readMap(json['reviews']);
  final externalIds = readMap(json['external_ids']);
  final watchRoot = readMap(json['watch/providers']);
  final regions = watchRoot == null ? null : readMap(watchRoot['results']);
  final korea = regions == null ? null : readMap(regions['KR']);

  final originalTitle = readString(json['original_title']);
  final title = readString(json['title']);
  final countries = json['origin_country'];
  String? origin;
  if (countries is List && countries.isNotEmpty) {
    final first = countries.first;
    if (first is String && first.trim().isNotEmpty) {
      origin = first.trim();
    }
  }

  return TmdbMoviePayload(
    id: id,
    title: title,
    originalTitle: originalTitle,
    overview: readString(json['overview']),
    tagline: readString(json['tagline']),
    posterPath: _nullable(json['poster_path']),
    backdropPath: _nullable(json['backdrop_path']),
    releaseDate: _nullable(json['release_date']),
    runtime: readInt(json['runtime']),
    genres: _genreNames(json['genres']),
    directors: directors,
    cast: castMembers,
    reviews: reviewsJson == null ? const <UserReview>[] : parseReviews(reviewsJson),
    imdbId: externalIds == null ? null : _nullable(externalIds['imdb_id']),
    voteAverage: readDouble(json['vote_average']),
    voteCount: readInt(json['vote_count']) ?? 0,
    originCountryCode: origin,
    originalLanguageCode: _nullable(json['original_language']),
    flatrate: _offers(korea, 'flatrate', WatchOfferType.flatrate),
    rent: _offers(korea, 'rent', WatchOfferType.rent),
    buy: _offers(korea, 'buy', WatchOfferType.buy),
    justWatchLink: korea == null ? null : _nullable(korea['link']),
  );
}

List<String> _genreNames(Object? value) {
  final names = <String>[];
  for (final item in readMaps(value)) {
    final name = readString(item['name']);
    if (name.isNotEmpty) {
      names.add(name);
    }
  }
  return names;
}

List<WatchOffer> _offers(
  Map<String, dynamic>? korea,
  String key,
  WatchOfferType type,
) {
  if (korea == null) {
    return const <WatchOffer>[];
  }
  final items = List<Map<String, dynamic>>.of(readMaps(korea[key]))
    ..sort(
      (Map<String, dynamic> a, Map<String, dynamic> b) => _priority(a).compareTo(_priority(b)),
    );
  final offers = <WatchOffer>[];
  for (final item in items) {
    final name = readString(item['provider_name']);
    if (name.isEmpty) {
      continue;
    }
    offers.add(
      WatchOffer(
        providerName: name,
        type: type,
        providerId: readInt(item['provider_id']),
        logoUrl: tmdbImageUrl(_nullable(item['logo_path']), size: 'w92'),
      ),
    );
  }
  return offers;
}

UserReview? _review(Map<String, dynamic> json) {
  final content = readString(json['content']);
  if (content.isEmpty) {
    return null;
  }
  final details = readMap(json['author_details']);
  var author = readString(json['author']);
  double? rating;
  if (details != null) {
    rating = readDouble(details['rating']);
    final name = readString(details['name']);
    final username = readString(details['username']);
    if (name.isNotEmpty) {
      author = name;
    } else if (author.isEmpty && username.isNotEmpty) {
      author = username;
    }
  }
  if (author.isEmpty) {
    author = '익명';
  }
  final created = readString(json['created_at']);
  return UserReview(
    author: author,
    content: content,
    rating: rating,
    createdAt: created.isEmpty ? null : created,
  );
}

String _personLabel(Map<String, dynamic> json) {
  final name = readString(json['name']);
  final original = readString(json['original_name']);
  if (name.isEmpty) {
    return original;
  }
  if (original.isEmpty || original == name) {
    return name;
  }
  return '$name ($original)';
}

String? _departmentKo(String raw) {
  switch (raw) {
    case 'Acting':
      return '배우';
    case 'Directing':
      return '감독';
    case 'Writing':
      return '작가';
    case '':
      return null;
    default:
      return raw;
  }
}

int _order(Map<String, dynamic> json) => readInt(json['order']) ?? 999;

int _priority(Map<String, dynamic> json) => readInt(json['display_priority']) ?? 999;

String? _nullable(Object? value) {
  final text = readString(value);
  return text.isEmpty ? null : text;
}

List<int> _intList(Object? value) {
  if (value is! List) {
    return const <int>[];
  }
  final result = <int>[];
  for (final item in value) {
    final parsed = readInt(item);
    if (parsed != null) {
      result.add(parsed);
    }
  }
  return result;
}

/// `/3/watch/providers/movie` 응답. [region]의 display_priority로 정렬합니다.
List<StreamingProvider> parseWatchProviderList(
  Map<String, dynamic> json, {
  required String region,
}) {
  ensureTmdbOk(json);
  final providers = <StreamingProvider>[];
  for (final item in readMaps(json['results'])) {
    final id = readInt(item['provider_id']);
    final name = readString(item['provider_name']);
    if (id == null || name.isEmpty) {
      continue;
    }
    final priorities = readMap(item['display_priorities']);
    providers.add(
      StreamingProvider(
        id: id,
        name: name,
        logoUrl: tmdbImageUrl(_nullable(item['logo_path']), size: 'w92'),
        displayPriority: readInt(priorities?[region]) ?? readInt(item['display_priority']) ?? 9999,
      ),
    );
  }
  providers.sort(
    (StreamingProvider a, StreamingProvider b) => a.displayPriority.compareTo(b.displayPriority),
  );
  return providers;
}
