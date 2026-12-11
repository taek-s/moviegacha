import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain/grading/movie_grade.dart';
import '../../../../domain/models/archive_entry.dart';
import '../../../../domain/models/movie_detail.dart';
import '../../../app_providers.dart';

/// 이미 본 영화 아카이브. 상태는 저장된 전체 목록입니다.
class ArchiveViewModel extends AsyncNotifier<List<ArchiveEntry>> {
  @override
  Future<List<ArchiveEntry>> build() {
    return ref.read(archiveRepositoryProvider).all();
  }

  /// 뽑힌 영화를 내 별점과 함께 저장합니다. 이미 있으면 별점과 메모를 고칩니다.
  Future<ArchiveEntry> saveMovie(
    MovieDetail movie, {
    required double stars,
    String memo = '',
    DateTime? now,
  }) async {
    final grade = computeMovieGrade(movie.ratings);
    final entry = ArchiveEntry(
      movieId: movie.id,
      title: movie.title,
      originalTitle: movie.originalTitle,
      posterUrl: movie.posterUrl,
      year: movie.year,
      stars: ArchiveEntry.clampStars(stars),
      memo: _memo(memo),
      watchedAt: now ?? DateTime.now(),
      score: grade?.score,
      tier: grade?.tier.label,
    );
    await save(entry);
    return entry;
  }

  /// 저장된 항목의 별점과 메모만 고칩니다. 날짜는 처음 저장한 날을 유지합니다.
  Future<void> updateEntry(ArchiveEntry entry, {required double stars, required String memo}) {
    return save(entry.copyWith(stars: ArchiveEntry.clampStars(stars), memo: _memo(memo)));
  }

  Future<void> save(ArchiveEntry entry) async {
    await ref.read(archiveRepositoryProvider).save(entry);
    final current = state.asData?.value ?? await future;
    state = AsyncData<List<ArchiveEntry>>(<ArchiveEntry>[
      for (final item in current)
        if (item.movieId != entry.movieId) item,
      entry,
    ]);
  }

  Future<void> delete(int movieId) async {
    await ref.read(archiveRepositoryProvider).delete(movieId);
    final current = state.asData?.value ?? await future;
    state = AsyncData<List<ArchiveEntry>>(
      current.where((ArchiveEntry item) => item.movieId != movieId).toList(),
    );
  }

  String _memo(String memo) {
    final trimmed = memo.trim();
    if (trimmed.length <= ArchiveEntry.memoMaxLength) {
      return trimmed;
    }
    return trimmed.substring(0, ArchiveEntry.memoMaxLength);
  }
}
