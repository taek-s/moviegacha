import '../models/movie_detail.dart';

/// 가챠 등급. 종합 점수(0-100) 구간으로 나눕니다.
///
/// | 등급 | 종합 점수 |
/// | --- | --- |
/// | SSR | 85 이상 |
/// | SR | 75 이상 85 미만 |
/// | R | 65 이상 75 미만 |
/// | N | 65 미만 |
enum GradeTier {
  ssr('SSR', 85),
  sr('SR', 75),
  r('R', 65),
  n('N', 0);

  const GradeTier(this.label, this.minScore);

  final String label;

  /// 이 등급이 되는 최소 종합 점수
  final double minScore;

  static GradeTier fromScore(double score) {
    for (final tier in GradeTier.values) {
      if (score >= tier.minScore) {
        return tier;
      }
    }
    return GradeTier.n;
  }

  static GradeTier? fromLabel(String? label) {
    for (final tier in GradeTier.values) {
      if (tier.label == label) {
        return tier;
      }
    }
    return null;
  }
}

/// 종합 점수에 들어간 출처 한 개. [score]는 0-100으로 바꾼 값입니다.
class GradeComponent {
  const GradeComponent({required this.source, required this.raw, required this.score});

  final String source;
  final String raw;
  final double score;
}

class MovieGrade {
  const MovieGrade({required this.score, required this.tier, required this.components});

  /// 0-100 종합 점수(소수 첫째 자리 반올림)
  final double score;
  final GradeTier tier;
  final List<GradeComponent> components;

  /// 계산 설명 문장. 예: "IMDb 85 · Rotten Tomatoes 99 · Metacritic 96 · TMDB 85 → 평균 91.3"
  String get explanation {
    final parts = components.map((GradeComponent c) => '${c.source} ${_trim(c.score)}').join(' · ');
    return '$parts → 평균 ${_trim(score)}';
  }
}

/// 평점들로 종합 점수와 등급을 계산합니다.
///
/// - IMDb, TMDB: 10점 만점 × 10
/// - Rotten Tomatoes: % 그대로
/// - Metacritic: 100점 만점 그대로
/// - 있는 출처만 같은 비중으로 평균합니다(가중치 없음). TMDB만 있으면 TMDB 하나로 계산합니다.
/// - 읽을 수 있는 평점이 하나도 없으면 null.
MovieGrade? computeMovieGrade(List<RatingScore> ratings) {
  final components = <GradeComponent>[];
  final used = <String>{};
  for (final rating in ratings) {
    final source = _canonicalSource(rating.source);
    if (source == null || used.contains(source)) {
      continue;
    }
    final score = normalizeRating(source, rating.value);
    if (score == null) {
      continue;
    }
    used.add(source);
    components.add(GradeComponent(source: source, raw: rating.value, score: score));
  }
  if (components.isEmpty) {
    return null;
  }
  final total = components.fold<double>(0, (double sum, GradeComponent c) => sum + c.score);
  final average = (total / components.length * 10).round() / 10;
  return MovieGrade(
    score: average,
    tier: GradeTier.fromScore(average),
    components: components,
  );
}

/// 출처별 표기("8.5/10", "99%", "96/100")를 0-100 점수로 바꿉니다. 못 읽으면 null.
double? normalizeRating(String source, String value) {
  final text = value.trim();
  final percent = RegExp(r'^(\d+(?:\.\d+)?)\s*%$').firstMatch(text);
  final ratio = RegExp(r'^(\d+(?:\.\d+)?)\s*/\s*(\d+(?:\.\d+)?)$').firstMatch(text);
  double? result;
  if (percent != null) {
    result = double.parse(percent.group(1)!);
  } else if (ratio != null) {
    final top = double.parse(ratio.group(1)!);
    final bottom = double.parse(ratio.group(2)!);
    if (bottom <= 0) {
      return null;
    }
    result = top / bottom * 100;
  } else {
    final plain = double.tryParse(text);
    if (plain == null) {
      return null;
    }
    result = source == 'IMDb' || source == 'TMDB' ? plain * 10 : plain;
  }
  if (result.isNaN || result < 0 || result > 100) {
    return null;
  }
  return result;
}

String? _canonicalSource(String source) {
  switch (source.trim().toLowerCase()) {
    case 'imdb':
    case 'internet movie database':
      return 'IMDb';
    case 'rotten tomatoes':
      return 'Rotten Tomatoes';
    case 'metacritic':
      return 'Metacritic';
    case 'tmdb':
      return 'TMDB';
    default:
      return null;
  }
}

String _trim(double value) {
  final rounded = (value * 10).round() / 10;
  if (rounded == rounded.roundToDouble()) {
    return rounded.toInt().toString();
  }
  return rounded.toStringAsFixed(1);
}
