import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain/grading/movie_grade.dart';
import '../../../../domain/models/movie_detail.dart';
import '../../../../domain/models/wishlist_entry.dart';
import '../../../app_providers.dart';

/// "보고 싶어요" 목록. 상태는 저장된 전체 목록(최근 담은 순)입니다.
class WishlistViewModel extends AsyncNotifier<List<WishlistEntry>> {
  @override
  Future<List<WishlistEntry>> build() async {
    return _sorted(await ref.read(wishlistRepositoryProvider).all());
  }

  bool contains(int movieId) => (state.asData?.value ?? const <WishlistEntry>[]).any(
    (WishlistEntry e) => e.movieId == movieId,
  );

  /// 담겨 있으면 빼고, 없으면 담습니다. 담았으면 true.
  Future<bool> toggle(MovieDetail movie, {DateTime? now}) async {
    final current = state.asData?.value ?? await future;
    if (current.any((WishlistEntry e) => e.movieId == movie.id)) {
      await remove(movie.id);
      return false;
    }
    final grade = computeMovieGrade(movie.ratings);
    final entry = WishlistEntry(
      movieId: movie.id,
      title: movie.title,
      originalTitle: movie.originalTitle,
      posterUrl: movie.posterUrl,
      year: movie.year,
      addedAt: now ?? DateTime.now(),
      score: grade?.score,
      tier: grade?.tier.label,
    );
    await ref.read(wishlistRepositoryProvider).save(entry);
    state = AsyncData<List<WishlistEntry>>(_sorted(<WishlistEntry>[...current, entry]));
    return true;
  }

  Future<void> remove(int movieId) async {
    await ref.read(wishlistRepositoryProvider).delete(movieId);
    final current = state.asData?.value ?? await future;
    state = AsyncData<List<WishlistEntry>>(
      current.where((WishlistEntry e) => e.movieId != movieId).toList(),
    );
  }

  List<WishlistEntry> _sorted(List<WishlistEntry> items) {
    return items.toList()
      ..sort((WishlistEntry a, WishlistEntry b) => b.addedAt.compareTo(a.addedAt));
  }
}
