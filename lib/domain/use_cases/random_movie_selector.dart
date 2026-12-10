import 'dart:math';

/// TMDB discover는 page를 500까지만 받습니다.
class RandomMovieSelector {
  RandomMovieSelector({Random? random}) : _random = random ?? Random();

  static const int maxPage = 500;

  final Random _random;

  int choosePage(int totalPages) {
    if (totalPages < 1) {
      throw ArgumentError.value(totalPages, 'totalPages', '1 이상이어야 합니다.');
    }
    final cap = min(totalPages, maxPage);
    return _random.nextInt(cap) + 1;
  }

  T? chooseItem<T>(List<T> items) {
    if (items.isEmpty) {
      return null;
    }
    return items[_random.nextInt(items.length)];
  }
}
