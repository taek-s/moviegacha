import '../../domain/models/movie_detail.dart';
import 'json_readers.dart';

List<RatingScore> parseOmdbRatings(Map<String, dynamic> json) {
  if (readString(json['Response']) == 'False') {
    return const <RatingScore>[];
  }
  final ratings = <RatingScore>[];
  final imdbVotes = parseVoteCount(json['imdbVotes']);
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
    final label = omdbSourceLabel(source);
    ratings.add(
      RatingScore(source: label, value: value, votes: label == 'IMDb' ? imdbVotes : null),
    );
  }
  return ratings;
}

/// OMDb의 "imdbVotes"("1,234,567" 또는 "N/A")를 정수로. 못 읽으면 null.
int? parseVoteCount(Object? raw) {
  if (raw is int) {
    return raw;
  }
  if (raw is! String) {
    return null;
  }
  return int.tryParse(raw.replaceAll(',', '').trim());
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
