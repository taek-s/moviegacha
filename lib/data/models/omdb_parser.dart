import '../../domain/models/movie_detail.dart';
import 'json_readers.dart';

List<RatingScore> parseOmdbRatings(Map<String, dynamic> json) {
  if (readString(json['Response']) == 'False') {
    return const <RatingScore>[];
  }
  final ratings = <RatingScore>[];
  final raw = json['Ratings'];
  if (raw is! List) {
    return ratings;
  }
  for (final item in raw) {
    if (item is! Map<String, dynamic>) {
      continue;
    }
    final source = readString(item['Source']);
    final value = readString(item['Value']);
    if (source.isEmpty || value.isEmpty) {
      continue;
    }
    ratings.add(RatingScore(source: omdbSourceLabel(source), value: value));
  }
  return ratings;
}

String omdbSourceLabel(String source) {
  switch (source) {
    case 'Internet Movie Database':
      return 'IMDb';
    case 'Rotten Tomatoes':
      return 'Rotten Tomatoes';
    case 'Metacritic':
      return 'Metacritic';
    default:
      return source;
  }
}
