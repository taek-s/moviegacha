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
  });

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
        value.minVoteCount != null;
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
        genreIds.length != other.genreIds.length) {
      return false;
    }
    for (var i = 0; i < genreIds.length; i++) {
      if (genreIds[i] != other.genreIds[i]) {
        return false;
      }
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
  );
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
