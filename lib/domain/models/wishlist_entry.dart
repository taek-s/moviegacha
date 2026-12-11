/// "보고 싶어요"에 담은 영화. 기기에만 저장합니다.
class WishlistEntry {
  const WishlistEntry({
    required this.movieId,
    required this.title,
    required this.originalTitle,
    required this.addedAt,
    this.posterUrl,
    this.year,
    this.score,
    this.tier,
  });

  final int movieId;
  final String title;
  final String originalTitle;
  final String? posterUrl;
  final int? year;
  final DateTime addedAt;

  /// 담을 때의 종합 점수와 등급(없으면 null)
  final double? score;
  final String? tier;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': movieId,
    'title': title,
    'originalTitle': originalTitle,
    if (posterUrl != null) 'poster': posterUrl,
    if (year != null) 'year': year,
    'addedAt': addedAt.toIso8601String(),
    if (score != null) 'score': score,
    if (tier != null) 'tier': tier,
  };

  static WishlistEntry? fromJson(Map<dynamic, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final added = json['addedAt'];
    if (id is! int || title is! String || added is! String) {
      return null;
    }
    final addedAt = DateTime.tryParse(added);
    if (addedAt == null) {
      return null;
    }
    final original = json['originalTitle'];
    final poster = json['poster'];
    final year = json['year'];
    final score = json['score'];
    final tier = json['tier'];
    return WishlistEntry(
      movieId: id,
      title: title,
      originalTitle: original is String ? original : title,
      posterUrl: poster is String ? poster : null,
      year: year is int ? year : null,
      addedAt: addedAt,
      score: score is num ? score.toDouble() : null,
      tier: tier is String ? tier : null,
    );
  }
}
