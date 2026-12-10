import 'dart:math';

import 'package:moviegacha/domain/use_cases/random_movie_selector.dart';

class ScriptedMovieSelector extends RandomMovieSelector {
  ScriptedMovieSelector({
    required this.pages,
    this.itemIndexes = const <int>[],
  }) : super(random: Random(0));

  final List<int> pages;
  final List<int> itemIndexes;
  int _page = 0;
  int _item = 0;

  @override
  int choosePage(int totalPages) {
    final page = pages[_page];
    _page += 1;
    return page;
  }

  @override
  T? chooseItem<T>(List<T> items) {
    if (items.isEmpty) {
      return null;
    }
    final index = itemIndexes[_item];
    _item += 1;
    return items[index];
  }
}
