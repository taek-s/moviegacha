import 'dart:math';

import '../models/discover_page.dart';
import '../models/movie_filters.dart';
import '../models/recommendation.dart';
import '../repositories/movie_repository.dart';
import 'discover_query_builder.dart';
import 'random_movie_selector.dart';

/// 필터에 맞는 영화 한 편을 고릅니다. 이번 세션에 나온 id([seenIds])와 아카이브 등
/// 따로 뺄 id([excludedIds])는 건너뜁니다. 목록 소진 판단에는 [seenIds]만 씁니다.
///
/// 한 번의 뽑기에서 최대 [maxPageSamples] 페이지만 살펴봅니다.
/// 페이지를 다 확인했거나 결과 수만큼 이미 봤으면 [RecommendExhausted],
/// 그렇지 않으면 [RecommendRetry]를 반환합니다.
class RecommendMovie {
  RecommendMovie({
    required this._repository,
    this._queryBuilder = const DiscoverQueryBuilder(),
    RandomMovieSelector? selector,
    this.maxPageSamples = 8,
  }) : _selector = selector ?? RandomMovieSelector();

  final MovieRepository _repository;
  final DiscoverQueryBuilder _queryBuilder;
  final RandomMovieSelector _selector;
  final int maxPageSamples;

  Future<RecommendResult> execute({
    required MovieFilters filters,
    required Set<int> seenIds,
    Set<int> excludedIds = const <int>{},
  }) async {
    final query = _queryBuilder.build(filters);
    final first = await _repository.discover(query: query, page: 1);
    if (first.totalResults <= 0 || first.totalPages < 1) {
      return const RecommendNoMatch();
    }

    final capped = min(max(first.totalPages, 1), RandomMovieSelector.maxPage);
    final attempts = min(capped, max(maxPageSamples, 1));
    final tried = <int>{};

    for (var attempt = 0; attempt < attempts; attempt++) {
      final page = _nextUntriedPage(first.totalPages, tried);
      if (page == null) {
        break;
      }
      tried.add(page);
      final data = page == 1 ? first : await _repository.discover(query: query, page: page);
      final unseen = data.results
          .where(
            (MovieSummary movie) =>
                !movie.adult && !seenIds.contains(movie.id) && !excludedIds.contains(movie.id),
          )
          .toList();
      final pick = _selector.chooseItem(unseen);
      if (pick != null) {
        final detail = await _repository.movieDetail(pick.id);
        return RecommendFound(detail);
      }
    }

    final provedExhausted = tried.length >= capped || seenIds.length >= first.totalResults;
    if (provedExhausted) {
      return const RecommendExhausted();
    }
    return const RecommendRetry();
  }

  int? _nextUntriedPage(int totalPages, Set<int> tried) {
    final capped = min(max(totalPages, 1), RandomMovieSelector.maxPage);
    if (tried.length >= capped) {
      return null;
    }
    for (var draw = 0; draw < 12; draw++) {
      final candidate = _selector.choosePage(totalPages);
      if (!tried.contains(candidate)) {
        return candidate;
      }
    }
    for (var page = 1; page <= capped; page++) {
      if (!tried.contains(page)) {
        return page;
      }
    }
    return null;
  }
}
