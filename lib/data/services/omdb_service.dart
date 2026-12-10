import '../../core/network/json_http.dart';
import '../../core/network/proxy_endpoint.dart';
import '../../domain/models/movie_detail.dart';
import '../models/omdb_parser.dart';
import 'omdb_ratings_cache.dart';

class OmdbLookup {
  const OmdbLookup({
    this.ratings = const <RatingScore>[],
    this.fromCache = false,
    this.quotaExceeded = false,
  });

  final List<RatingScore> ratings;
  final bool fromCache;

  /// 이번 조회에서 OMDb 일일 한도 때문에 새 점수를 받지 못했습니다.
  final bool quotaExceeded;
}

class OmdbService {
  OmdbService({
    required this._http,
    required this.endpoint,
    this.enabled = true,
    OmdbRatingsCache? cache,
  }) : _cache = cache ?? MemoryOmdbRatingsCache();

  final JsonHttp _http;

  /// 프록시의 `/omdb?i=` 경로로 보냅니다. OMDb 키는 프록시가 붙입니다.
  final ProxyEndpoint endpoint;

  /// false면 OMDb를 조회하지 않고 TMDB 평점만 씁니다.
  final bool enabled;
  final OmdbRatingsCache _cache;
  bool _quotaExceeded = false;

  bool get quotaExceeded => _quotaExceeded;

  Future<OmdbLookup> lookup(String imdbId) async {
    final id = imdbId.trim();
    if (!enabled || id.isEmpty) {
      return const OmdbLookup();
    }
    final cached = await _cache.read(id);
    if (cached != null) {
      return OmdbLookup(ratings: cached, fromCache: true);
    }
    if (_quotaExceeded) {
      return const OmdbLookup(quotaExceeded: true);
    }
    try {
      final response = await _http.getWithStatus(
        endpoint.uri('/omdb', <String, String>{'i': id}),
        headers: ProxyEndpoint.headers,
      );
      final json = response.json;
      if (_isQuota(response.statusCode, json)) {
        _quotaExceeded = true;
        return const OmdbLookup(quotaExceeded: true);
      }
      if (response.statusCode < 200 || response.statusCode >= 300 || json == null) {
        return const OmdbLookup();
      }
      final ratings = parseOmdbRatings(json);
      await _cache.write(id, ratings);
      return OmdbLookup(ratings: ratings);
    } on Object {
      return const OmdbLookup();
    }
  }

  bool _isQuota(int statusCode, Map<String, dynamic>? json) {
    if (statusCode == 401 || statusCode == 429) {
      return true;
    }
    if (json == null) {
      return false;
    }
    final error = json['Error'];
    if (error is! String) {
      return false;
    }
    final normalized = error.toLowerCase();
    return normalized.contains('limit') || normalized.contains('quota');
  }
}
