/// 이미 본 영화 한 편과 내 별점.
class ArchiveEntry {
  const ArchiveEntry({
    required this.movieId,
    required this.title,
    required this.originalTitle,
    required this.stars,
    required this.watchedAt,
    this.posterUrl,
    this.year,
    this.memo = '',
    this.score,
    this.tier,
  });

  /// TMDB 영화 id
  final int movieId;
  final String title;
  final String originalTitle;

  /// TMDB 포스터 주소(w500). 없으면 null.
  final String? posterUrl;
  final int? year;

  /// 내 별점. 0.5 단위, 0.5-5.0
  final double stars;
  final String memo;

  /// 아카이브에 저장한(또는 마지막으로 고친) 시각
  final DateTime watchedAt;

  /// 저장할 때의 종합 점수(0-100)와 등급 라벨(SSR/SR/R/N)
  final double? score;
  final String? tier;

  static const double minStars = 0.5;
  static const double maxStars = 5;
  static const int memoMaxLength = 200;

  /// 0.5 단위로 맞추고 0.5-5.0 범위로 자릅니다.
  static double clampStars(double value) {
    final rounded = (value * 2).round() / 2;
    return rounded.clamp(minStars, maxStars).toDouble();
  }

  ArchiveEntry copyWith({double? stars, String? memo, DateTime? watchedAt}) {
    return ArchiveEntry(
      movieId: movieId,
      title: title,
      originalTitle: originalTitle,
      posterUrl: posterUrl,
      year: year,
      stars: stars ?? this.stars,
      memo: memo ?? this.memo,
      watchedAt: watchedAt ?? this.watchedAt,
      score: score,
      tier: tier,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'movieId': movieId,
      'title': title,
      'originalTitle': originalTitle,
      'posterUrl': posterUrl,
      'year': year,
      'stars': stars,
      'memo': memo,
      'watchedAt': watchedAt.toUtc().toIso8601String(),
      'score': score,
      'tier': tier,
    };
  }

  /// 저장된 값이 깨졌으면 null.
  static ArchiveEntry? fromJson(Map<dynamic, dynamic> json) {
    final id = json['movieId'];
    final title = json['title'];
    final stars = json['stars'];
    final watchedAt = DateTime.tryParse('${json['watchedAt'] ?? ''}');
    if (id is! int || title is! String || stars is! num || watchedAt == null) {
      return null;
    }
    final original = json['originalTitle'];
    final poster = json['posterUrl'];
    final year = json['year'];
    final memo = json['memo'];
    final score = json['score'];
    final tier = json['tier'];
    return ArchiveEntry(
      movieId: id,
      title: title,
      originalTitle: original is String ? original : title,
      posterUrl: poster is String ? poster : null,
      year: year is int ? year : null,
      stars: clampStars(stars.toDouble()),
      memo: memo is String ? memo : '',
      watchedAt: watchedAt.toLocal(),
      score: score is num ? score.toDouble() : null,
      tier: tier is String ? tier : null,
    );
  }
}
