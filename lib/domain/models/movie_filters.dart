import 'person.dart';

class MovieFilters {
  const MovieFilters({
    this.genreIds = const <int>[],
    this.originCountry,
    this.originalLanguage,
    this.director,
    this.cast,
    this.yearFrom,
    this.yearTo,
    this.minRating,
    this.minVoteCount,
    this.providerIds = const <int>[],
    this.runtimeMin,
    this.runtimeMax,
    this.excludeWatched = true,
  });

  /// 러닝타임 슬라이더 범위(분). 최소가 0이거나 최대가 [runtimeSliderMax]면 그쪽은 제한하지 않습니다.
  static const int runtimeSliderMax = 240;

  static const MovieFilters empty = MovieFilters();

  final List<int> genreIds;
  final String? originCountry;
  final String? originalLanguage;
  final SelectedPerson? director;
  final SelectedPerson? cast;
  final int? yearFrom;
  final int? yearTo;

  /// TMDB vote_average 기준. null이면 제한 없음.
  final double? minRating;
  final int? minVoteCount;

  /// 구독 중인 OTT의 TMDB provider_id. 하나라도 있으면 그 서비스에서 정액제로 볼 수 있는 영화만 뽑습니다.
  final List<int> providerIds;

  /// 최소, 최대 러닝타임(분). null이면 제한 없음.
  final int? runtimeMin;
  final int? runtimeMax;

  /// 아카이브(이미 본 영화)에 있는 영화는 뽑지 않습니다. 기본값은 켜짐.
  final bool excludeWatched;

  MovieFilters normalized() {
    final genres = genreIds.toSet().toList()..sort();
    var from = yearFrom;
    var to = yearTo;
    if (from != null && to != null && from > to) {
      final swap = from;
      from = to;
      to = swap;
    }
    final rating = minRating;
    final votes = minVoteCount;
    final providers = providerIds.where((int id) => id > 0).toSet().toList()..sort();
    int? runMin = runtimeMin != null && runtimeMin! > 0 ? runtimeMin : null;
    int? runMax = runtimeMax != null && runtimeMax! > 0 && runtimeMax! < runtimeSliderMax
        ? runtimeMax
        : null;
    if (runMin != null && runMax != null && runMin > runMax) {
      final swap = runMin;
      runMin = runMax;
      runMax = swap;
    }
    return MovieFilters(
      genreIds: genres,
      originCountry: _blankToNull(originCountry),
      originalLanguage: _blankToNull(originalLanguage),
      director: director,
      cast: cast,
      yearFrom: from,
      yearTo: to,
      minRating: rating != null && rating > 0 ? rating : null,
      minVoteCount: votes != null && votes > 0 ? votes : null,
      providerIds: providers,
      runtimeMin: runMin,
      runtimeMax: runMax,
      excludeWatched: excludeWatched,
    );
  }

  MovieFilters copyWith({
    List<int>? genreIds,
    String? originCountry,
    String? originalLanguage,
    SelectedPerson? director,
    SelectedPerson? cast,
    int? yearFrom,
    int? yearTo,
    double? minRating,
    int? minVoteCount,
    List<int>? providerIds,
    int? runtimeMin,
    int? runtimeMax,
    bool? excludeWatched,
    bool clearRuntimeMin = false,
    bool clearRuntimeMax = false,
    bool clearOriginCountry = false,
    bool clearOriginalLanguage = false,
    bool clearDirector = false,
    bool clearCast = false,
    bool clearYearFrom = false,
    bool clearYearTo = false,
    bool clearMinRating = false,
    bool clearMinVoteCount = false,
  }) {
    return MovieFilters(
      genreIds: genreIds ?? this.genreIds,
      originCountry: clearOriginCountry ? null : (originCountry ?? this.originCountry),
      originalLanguage: clearOriginalLanguage ? null : (originalLanguage ?? this.originalLanguage),
      director: clearDirector ? null : (director ?? this.director),
      cast: clearCast ? null : (cast ?? this.cast),
      yearFrom: clearYearFrom ? null : (yearFrom ?? this.yearFrom),
      yearTo: clearYearTo ? null : (yearTo ?? this.yearTo),
      minRating: clearMinRating ? null : (minRating ?? this.minRating),
      minVoteCount: clearMinVoteCount ? null : (minVoteCount ?? this.minVoteCount),
      providerIds: providerIds ?? this.providerIds,
      runtimeMin: clearRuntimeMin ? null : (runtimeMin ?? this.runtimeMin),
      runtimeMax: clearRuntimeMax ? null : (runtimeMax ?? this.runtimeMax),
      excludeWatched: excludeWatched ?? this.excludeWatched,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'genreIds': genreIds,
      'originCountry': originCountry,
      'originalLanguage': originalLanguage,
      'director': director?.toJson(),
      'cast': cast?.toJson(),
      'yearFrom': yearFrom,
      'yearTo': yearTo,
      'minRating': minRating,
      'minVoteCount': minVoteCount,
      'providerIds': providerIds,
      'runtimeMin': runtimeMin,
      'runtimeMax': runtimeMax,
      'excludeWatched': excludeWatched,
    };
  }

  factory MovieFilters.fromJson(Map<String, dynamic> json) {
    return MovieFilters(
      genreIds: _intList(json['genreIds']),
      originCountry: _blankToNull(_string(json['originCountry'])),
      originalLanguage: _blankToNull(_string(json['originalLanguage'])),
      director: SelectedPerson.fromJson(json['director']),
      cast: SelectedPerson.fromJson(json['cast']),
      yearFrom: _intOrNull(json['yearFrom']),
      yearTo: _intOrNull(json['yearTo']),
      minRating: _doubleOrNull(json['minRating']),
      minVoteCount: _intOrNull(json['minVoteCount']),
      providerIds: _intList(json['providerIds']),
      runtimeMin: _intOrNull(json['runtimeMin']),
      runtimeMax: _intOrNull(json['runtimeMax']),
      excludeWatched: json['excludeWatched'] is bool ? json['excludeWatched'] as bool : true,
    ).normalized();
  }

  bool get hasAny {
    final value = normalized();
    return value.genreIds.isNotEmpty ||
        value.originCountry != null ||
        value.originalLanguage != null ||
        value.director != null ||
        value.cast != null ||
        value.yearFrom != null ||
        value.yearTo != null ||
        value.minRating != null ||
        value.minVoteCount != null ||
        value.providerIds.isNotEmpty ||
        value.runtimeMin != null ||
        value.runtimeMax != null;
  }

  @override
  bool operator ==(Object other) {
    if (other is! MovieFilters) {
      return false;
    }
    if (originCountry != other.originCountry ||
        originalLanguage != other.originalLanguage ||
        director != other.director ||
        cast != other.cast ||
        yearFrom != other.yearFrom ||
        yearTo != other.yearTo ||
        minRating != other.minRating ||
        minVoteCount != other.minVoteCount ||
        runtimeMin != other.runtimeMin ||
        runtimeMax != other.runtimeMax ||
        excludeWatched != other.excludeWatched ||
        !_sameInts(genreIds, other.genreIds) ||
        !_sameInts(providerIds, other.providerIds)) {
      return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(genreIds),
    originCountry,
    originalLanguage,
    director,
    cast,
    yearFrom,
    yearTo,
    minRating,
    minVoteCount,
    Object.hashAll(providerIds),
    runtimeMin,
    runtimeMax,
    excludeWatched,
  );
}

bool _sameInts(List<int> a, List<int> b) {
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}

String? _blankToNull(String? value) {
  if (value == null) {
    return null;
  }
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

String? _string(Object? value) => value is String ? value : null;

int? _intOrNull(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return null;
}

double? _doubleOrNull(Object? value) {
  if (value is double) {
    return value;
  }
  if (value is num) {
    return value.toDouble();
  }
  return null;
}

List<int> _intList(Object? value) {
  if (value is! List) {
    return const <int>[];
  }
  final result = <int>[];
  for (final item in value) {
    final parsed = _intOrNull(item);
    if (parsed != null) {
      result.add(parsed);
    }
  }
  return result;
}
