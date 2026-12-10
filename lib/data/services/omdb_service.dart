import '../../core/network/json_http.dart';
import '../../domain/models/movie_detail.dart';
import '../models/omdb_parser.dart';

class OmdbService {
  OmdbService({required this._http, required this.apiKey});

  final JsonHttp _http;
  final String apiKey;

  bool get hasKey => apiKey.trim().isNotEmpty;

  Future<List<RatingScore>> ratingsForImdb(String imdbId) async {
    if (!hasKey || imdbId.trim().isEmpty) {
      return const <RatingScore>[];
    }
    final json = await _http.get(
      Uri.https('www.omdbapi.com', '/', <String, String>{
        'i': imdbId,
        'apikey': apiKey.trim(),
      }),
      headers: const <String, String>{'Accept': 'application/json'},
    );
    return parseOmdbRatings(json);
  }
}
