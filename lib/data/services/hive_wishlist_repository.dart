import 'package:hive_ce/hive_ce.dart';

import '../../domain/models/wishlist_entry.dart';
import '../../domain/repositories/wishlist_repository.dart';

/// Hive CE 박스에 "보고 싶어요"를 저장합니다. 키는 TMDB 영화 id, 값은 JSON 맵입니다.
class HiveWishlistRepository implements WishlistRepository {
  HiveWishlistRepository({this.boxName = defaultBoxName});

  static const String defaultBoxName = 'wishlist_v1';

  final String boxName;
  Future<Box<Map<dynamic, dynamic>>>? _opening;

  Future<Box<Map<dynamic, dynamic>>> _box() {
    return _opening ??= Hive.openBox<Map<dynamic, dynamic>>(boxName);
  }

  @override
  Future<List<WishlistEntry>> all() async {
    final box = await _box();
    return <WishlistEntry>[
      for (final value in box.values) ?WishlistEntry.fromJson(value),
    ];
  }

  @override
  Future<void> save(WishlistEntry entry) async {
    final box = await _box();
    await box.put(entry.movieId, entry.toJson());
  }

  @override
  Future<void> delete(int movieId) async {
    final box = await _box();
    await box.delete(movieId);
  }
}
