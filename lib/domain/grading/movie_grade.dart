import '../models/movie_detail.dart';

/// 가챠 등급. 종합 점수(0-100) 구간으로 나누고, 출처 수에 따라 상한을 둡니다([computeMovieGrade]).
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

/// 종합 점수에 들어간 출처 한 개.
///
/// [score]는 0-100으로 바꾼 원래 점수, [adjusted]는 표 수에 따라 사전값 쪽으로 당긴(축소한) 점수입니다.
class GradeComponent {
  const GradeComponent({
    required this.source,
    required this.raw,
    required this.score,
    double? adjusted,
    this.votes,
    this.weight = 1,
  }) : adjusted = adjusted ?? score;

  final String source;
  final String raw;
  final double score;
  final double adjusted;
  final int? votes;

  /// 축소 비율 계산에 쓴 원래 점수의 비중(0-1). 1이면 원래 점수 그대로.
  final double weight;
}

/// 출처별 사전값(prior)과 "가상 표 수"(m).
///
/// - 사용자 평점(TMDB, IMDb)은 베이지안 평균 `(n·x + m·C) / (n + m)`으로 표가 적을수록 C에 가깝게 당깁니다.
/// - 평론 점수(Rotten Tomatoes, Metacritic)는 OMDb가 리뷰 수를 주지 않으므로 고정 비중 [criticWeight]만 씁니다.
/// - C는 각 플랫폼의 대략적인 평균(IMDb 중앙값 6.3, Metacritic 평균 약 58, RT "신선" 기준 60%)입니다.
class GradePrior {
  const GradePrior({required this.mean, this.pseudoVotes = 0, this.fixedWeight});

  /// 0-100 척도의 사전 평균 C
  final double mean;

  /// 가상 표 수 m (사용자 평점)
  final int pseudoVotes;

  /// 표 수를 모를 때 원래 점수에 주는 비중(0-1)
  final double? fixedWeight;

  static const double criticWeight = 0.75;

  /// 사용자 평점인데 표 수를 모를 때의 비중
  static const double unknownVotesWeight = 0.5;
}

const Map<String, GradePrior> gradePriors = <String, GradePrior>{
  'TMDB': GradePrior(mean: 65, pseudoVotes: 300),
  'IMDb': GradePrior(mean: 63, pseudoVotes: 3000),
  'Rotten Tomatoes': GradePrior(mean: 60, fixedWeight: GradePrior.criticWeight),
  'Metacritic': GradePrior(mean: 58, fixedWeight: GradePrior.criticWeight),
};

/// 출처 수가 적을 때의 등급 상한.
///
/// - 출처 1개: 최대 R (점수가 아무리 높아도)
/// - 출처 2개: 최대 SR
/// - SSR은 출처 3개 이상일 때만
GradeTier gradeCapForSources(int sourceCount) {
  if (sourceCount <= 1) {
    return GradeTier.r;
  }
  if (sourceCount == 2) {
    return GradeTier.sr;
  }
  return GradeTier.ssr;
}

/// 사용자 평점 표가 이보다 적으면 "평가 부족"으로 표시합니다.
const int lowConfidenceVotes = 100;

class MovieGrade {
  const MovieGrade({
    required this.score,
    required this.tier,
    required this.components,
    this.uncappedTier,
    this.lowConfidence = false,
  });

  /// 0-100 종합 점수(축소한 점수들의 평균, 소수 첫째 자리 반올림)
  final double score;

  /// 최종 등급(출처 수 상한 적용 후)
  final GradeTier tier;

  /// 상한을 적용하기 전 점수만으로 정한 등급. 상한 때문에 내려갔으면 [tier]와 다릅니다.
  final GradeTier? uncappedTier;
  final List<GradeComponent> components;

  /// 출처가 1개뿐이거나 사용자 표가 [lowConfidenceVotes]보다 적어 믿을 만하지 않은 등급인지
  final bool lowConfidence;

  bool get capped => uncappedTier != null && uncappedTier != tier;

  /// 계산 설명 문장. 예: "TMDB 85→84.4 · IMDb 85 · RT 99→89.3 · MC 96→86.5 → 평균 86.3"
  String get explanation {
    final parts = components
        .map((GradeComponent c) {
          final before = _trim(c.score);
          final after = _trim(c.adjusted);
          return before == after ? '${c.source} $before' : '${c.source} $before→$after';
        })
        .join(' · ');
    return '$parts → 평균 ${_trim(score)}';
  }
}

/// 평점들로 종합 점수와 등급을 계산합니다.
///
/// 1. 출처별 표기를 0-100으로 바꿉니다(IMDb·TMDB ×10, RT %, Metacritic 그대로).
/// 2. 출처별로 사전값 쪽으로 축소합니다([gradePriors]). 표가 적은 사용자 평점일수록 많이 당겨집니다.
/// 3. 축소한 점수를 같은 비중으로 평균하고 85/75/65 기준으로 등급을 정합니다.
/// 4. 출처 수에 따라 상한을 둡니다([gradeCapForSources]): 1개면 최대 R, 2개면 최대 SR.
/// 읽을 수 있는 평점이 하나도 없으면 null.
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
    final prior = gradePriors[source]!;
    final weight = _weightFor(prior, rating.votes);
    components.add(
      GradeComponent(
        source: source,
        raw: rating.value,
        score: score,
        adjusted: weight * score + (1 - weight) * prior.mean,
        votes: rating.votes,
        weight: weight,
      ),
    );
  }
  if (components.isEmpty) {
    return null;
  }
  final total = components.fold<double>(0, (double sum, GradeComponent c) => sum + c.adjusted);
  final average = (total / components.length * 10).round() / 10;
  final uncapped = GradeTier.fromScore(average);
  final cap = gradeCapForSources(components.length);
  final tier = uncapped.index < cap.index ? cap : uncapped;
  final userVotes = components
      .where((GradeComponent c) => c.votes != null)
      .fold<int>(0, (int sum, GradeComponent c) => sum + c.votes!);
  final hasUserVotes = components.any((GradeComponent c) => c.votes != null);
  return MovieGrade(
    score: average,
    tier: tier,
    uncappedTier: uncapped,
    components: components,
    lowConfidence: components.length == 1 || (hasUserVotes && userVotes < lowConfidenceVotes),
  );
}

double _weightFor(GradePrior prior, int? votes) {
  final fixed = prior.fixedWeight;
  if (fixed != null) {
    return fixed;
  }
  if (votes == null) {
    return GradePrior.unknownVotesWeight;
  }
  final n = votes < 0 ? 0 : votes;
  return n / (n + prior.pseudoVotes);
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
