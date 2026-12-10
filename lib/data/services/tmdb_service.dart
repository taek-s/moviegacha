import '../../core/network/json_http.dart';
import '../../domain/models/discover_page.dart';
import '../../domain/models/genre.dart';
import '../../domain/models/movie_detail.dart';
import '../../domain/models/person.dart';
import '../models/tmdb_movie_payload.dart';
import '../models/tmdb_parser.dart';

class TmdbService {
  TmdbService({required this._http, required this.accessToken});

  static const String _host = 'api.themoviedb.org';

  final JsonHttp _http;
  final String accessToken;

  Map<String, String> get _headers => <String, String>{
    'Authorization': 'Bearer $accessToken',
    'Accept': 'application/json',
  };

  Future<List<Genre>> genres() async {
    final json = await _http.get(
      _uri('/3/genre/movie/list', <String, String>{'language': 'ko-KR'}),
      headers: _headers,
    );
    return parseGenres(json);
  }

  Future<DiscoverPage> discover({
    required Map<String, String> query,
    required int page,
  }) async {
    final json = await _http.get(
      _uri('/3/discover/movie', <String, String>{...query, 'page': '$page'}),
      headers: _headers,
    );
    return parseDiscoverPage(json);
  }

  Future<TmdbMoviePayload> movie({
    required int id,
    required String language,
    required bool includeExtras,
  }) async {
    final query = <String, String>{'language': language};
    if (includeExtras) {
      query['append_to_response'] = 'credits,reviews,external_ids,watch/providers';
    }
    final json = await _http.get(_uri('/3/movie/$id', query), headers: _headers);
    return parseMovie(json);
  }

  Future<List<UserReview>> reviews({
    required int id,
    required String language,
  }) async {
    final json = await _http.get(
      _uri('/3/movie/$id/reviews', <String, String>{'language': language}),
      headers: _headers,
    );
    return parseReviews(json);
  }

  Future<List<PersonHit>> searchPeople(String query) async {
    final json = await _http.get(
      _uri('/3/search/person', <String, String>{
        'query': query,
        'language': 'ko-KR',
        'include_adult': 'false',
        'page': '1',
      }),
      headers: _headers,
    );
    return parsePeople(json);
  }

  Uri _uri(String path, Map<String, String> query) {
    return Uri.https(_host, path, query);
  }
}
