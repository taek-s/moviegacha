import 'movie_detail.dart';

sealed class RecommendResult {
  const RecommendResult();
}

class RecommendFound extends RecommendResult {
  const RecommendFound(this.movie);

  final MovieDetail movie;
}

class RecommendNoMatch extends RecommendResult {
  const RecommendNoMatch();
}

class RecommendExhausted extends RecommendResult {
  const RecommendExhausted();
}

/// 이번 시도에서 새 영화를 못 골랐지만, 목록이 끝났다고 단정할 수는 없습니다.
class RecommendRetry extends RecommendResult {
  const RecommendRetry();
}
