import '../models/wishlist_entry.dart';

/// 기기에 저장하는 "보고 싶어요" 목록.
abstract class WishlistRepository {
  Future<List<WishlistEntry>> all();

  /// 같은 영화가 있으면 덮어씁니다.
  Future<void> save(WishlistEntry entry);

  Future<void> delete(int movieId);
}

/// 메모리에만 두는 구현. 테스트용입니다.
class MemoryWishlistRepository implements WishlistRepository {
  MemoryWishlistRepository([Iterable<WishlistEntry> initial = const <WishlistEntry>[]]) {
    for (final entry in initial) {
      _items[entry.movieId] = entry;
    }
  }

  final Map<int, WishlistEntry> _items = <int, WishlistEntry>{};

  @override
  Future<List<WishlistEntry>> all() async => _items.values.toList();

  @override
  Future<void> save(WishlistEntry entry) async {
    _items[entry.movieId] = entry;
  }

  @override
  Future<void> delete(int movieId) async {
    _items.remove(movieId);
  }
}
