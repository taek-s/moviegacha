import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/domain/use_cases/random_movie_selector.dart';

void main() {
  test('page is always inside 1..min(totalPages, 500)', () {
    final selector = RandomMovieSelector(random: Random(7));
    for (var i = 0; i < 40; i++) {
      final page = selector.choosePage(2000);
      expect(page, inInclusiveRange(1, RandomMovieSelector.maxPage));
    }
    final small = RandomMovieSelector(random: Random(3));
    for (var i = 0; i < 20; i++) {
      expect(small.choosePage(3), inInclusiveRange(1, 3));
    }
  });

  test('a single page catalog always returns page 1', () {
    final selector = RandomMovieSelector(random: Random(1));
    expect(selector.choosePage(1), 1);
  });

  test('rejects a non positive page count', () {
    final selector = RandomMovieSelector(random: Random(1));
    expect(() => selector.choosePage(0), throwsArgumentError);
  });

  test('chooseItem returns null for an empty page and a member otherwise', () {
    final selector = RandomMovieSelector(random: Random(2));
    expect(selector.chooseItem<int>(const <int>[]), isNull);
    final pick = selector.chooseItem<int>(const <int>[4, 5, 6]);
    expect(pick, isIn(<int>[4, 5, 6]));
  });
}
