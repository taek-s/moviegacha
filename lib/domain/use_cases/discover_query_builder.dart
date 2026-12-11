import '../models/movie_filters.dart';

/// TMDB `/3/discover/movie` 쿼리.
///
/// 장르는 사용자가 고른 장르 중 하나라도 맞으면 나오게 `|`(OR)로 연결합니다.
/// OTT를 고르면 `watch_region=KR`, `with_watch_providers`(`|`=OR), `with_watch_monetization_types=flatrate`로
/// 한국에서 구독(정액제)으로 볼 수 있는 영화만 고릅니다.
/// `with_crew`는 감독 직군만이 아니라 해당 인물이 크루로 참여한 작품을 고릅니다.
class DiscoverQueryBuilder {
  const DiscoverQueryBuilder();

  static const String watchRegion = 'KR';

  Map<String, String> build(MovieFilters filters) {
    final normalized = filters.normalized();
    final params = <String, String>{
      'include_adult': 'false',
      'include_video': 'false',
      'language': 'ko-KR',
      'sort_by': 'popularity.desc',
    };
    if (normalized.genreIds.isNotEmpty) {
      params['with_genres'] = normalized.genreIds.join('|');
    }
    final country = normalized.originCountry;
    if (country != null) {
      params['with_origin_country'] = country;
    }
    final language = normalized.originalLanguage;
    if (language != null) {
      params['with_original_language'] = language;
    }
    final director = normalized.director;
    if (director != null) {
      params['with_crew'] = '${director.id}';
    }
    final cast = normalized.cast;
    if (cast != null) {
      params['with_cast'] = '${cast.id}';
    }
    final yearFrom = normalized.yearFrom;
    if (yearFrom != null) {
      params['primary_release_date.gte'] = '$yearFrom-01-01';
    }
    final yearTo = normalized.yearTo;
    if (yearTo != null) {
      params['primary_release_date.lte'] = '$yearTo-12-31';
    }
    final minRating = normalized.minRating;
    if (minRating != null) {
      params['vote_average.gte'] = _number(minRating);
    }
    final minVotes = normalized.minVoteCount;
    if (minVotes != null) {
      params['vote_count.gte'] = '$minVotes';
    }
    if (normalized.providerIds.isNotEmpty) {
      params['watch_region'] = watchRegion;
      params['with_watch_providers'] = normalized.providerIds.join('|');
      params['with_watch_monetization_types'] = 'flatrate';
    }
    final runtimeMin = normalized.runtimeMin;
    if (runtimeMin != null) {
      params['with_runtime.gte'] = '$runtimeMin';
    }
    final runtimeMax = normalized.runtimeMax;
    if (runtimeMax != null) {
      params['with_runtime.lte'] = '$runtimeMax';
    }
    return params;
  }

  String _number(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toString();
  }
}
