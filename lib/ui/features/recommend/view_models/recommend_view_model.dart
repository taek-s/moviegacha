import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../domain/models/movie_detail.dart';
import '../../../../domain/models/movie_filters.dart';
import '../../../../domain/models/recommendation.dart';
import '../../../../domain/use_cases/archive_query.dart';
import '../../../app_providers.dart';

enum RecommendStatus { idle, loading, ready, empty, exhausted, retry, error }

class RecommendUiState {
  const RecommendUiState({
    required this.status,
    this.movie,
    this.message,
    this.seenIds = const <int>{},
  });

  const RecommendUiState.initial() : this(status: RecommendStatus.idle);

  final RecommendStatus status;
  final MovieDetail? movie;
  final String? message;
  final Set<int> seenIds;

  RecommendUiState copyWith({
    RecommendStatus? status,
    MovieDetail? movie,
    String? message,
    Set<int>? seenIds,
    bool clearMovie = false,
    bool clearMessage = false,
  }) {
    return RecommendUiState(
      status: status ?? this.status,
      movie: clearMovie ? null : (movie ?? this.movie),
      message: clearMessage ? null : (message ?? this.message),
      seenIds: seenIds ?? this.seenIds,
    );
  }
}

class RecommendViewModel extends Notifier<RecommendUiState> {
  @override
  RecommendUiState build() => const RecommendUiState.initial();

  Future<void> recommend() async {
    if (state.status == RecommendStatus.loading) {
      return;
    }
    final filtersState = ref.read(filterViewModelProvider);
    if (filtersState.isLoading) {
      return;
    }
    final filters = (filtersState.asData?.value ?? MovieFilters.empty).normalized();
    final seen = Set<int>.of(state.seenIds);
    state = state.copyWith(status: RecommendStatus.loading, clearMessage: true);
    try {
      final archivedIds = filters.excludeWatched ? await _archivedIds() : const <int>[];
      final result = await ref
          .read(recommendMovieProvider)
          .execute(
            filters: filters,
            seenIds: seen,
            excludedIds: excludedMovieIds(
              sessionSeen: const <int>{},
              archivedIds: archivedIds,
              excludeWatched: filters.excludeWatched,
            ),
          );
      switch (result) {
        case RecommendFound(:final movie):
          state = state.copyWith(
            status: RecommendStatus.ready,
            movie: movie,
            seenIds: <int>{...seen, movie.id},
            clearMessage: true,
          );
        case RecommendNoMatch():
          state = state.copyWith(
            status: RecommendStatus.empty,
            clearMovie: true,
            message: filters.providerIds.isNotEmpty
                ? '고른 OTT에서 볼 수 있는 영화 중 조건에 맞는 작품이 없어요. OTT를 더 고르거나 다른 필터를 조금 풀어 보세요.'
                : '조건에 맞는 영화가 없습니다. 필터를 조금 풀어 보세요.',
          );
        case RecommendExhausted():
          state = state.copyWith(
            status: RecommendStatus.exhausted,
            clearMovie: true,
            message: '이번 세션에서 조건에 맞는 영화를 모두 뽑았습니다. 필터를 바꾸거나 뽑기 기록을 초기화해 보세요.',
          );
        case RecommendRetry():
          state = state.copyWith(
            status: RecommendStatus.retry,
            message: '이번 뽑기에서는 새 영화가 나오지 않았습니다. 한 번 더 돌려 보세요.',
          );
      }
    } on Object catch (error) {
      state = state.copyWith(
        status: RecommendStatus.error,
        message: messageOf(error),
      );
    }
  }

  Future<List<int>> _archivedIds() async {
    try {
      final entries = await ref.read(archiveViewModelProvider.future);
      return entries.map((entry) => entry.movieId).toList();
    } on Object {
      // 아카이브를 못 읽어도 뽑기는 계속합니다.
      return const <int>[];
    }
  }

  void resetSeen() {
    state = const RecommendUiState.initial();
  }
}
