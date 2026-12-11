import 'package:hive_ce/hive_ce.dart';

import '../../domain/models/archive_entry.dart';
import '../../domain/repositories/archive_repository.dart';

/// Hive CE 박스에 아카이브를 저장합니다. 키는 TMDB 영화 id, 값은 JSON 맵입니다.
///
/// 앱에서는 `main()`에서 `Hive.initFlutter()`를 먼저 부릅니다. 테스트에서는 `Hive.init(임시 폴더)`.
class HiveArchiveRepository implements ArchiveRepository {
  HiveArchiveRepository({this.boxName = defaultBoxName});

  static const String defaultBoxName = 'watched_archive_v1';

  final String boxName;
  Future<Box<Map<dynamic, dynamic>>>? _opening;

  Future<Box<Map<dynamic, dynamic>>> _box() {
    return _opening ??= Hive.openBox<Map<dynamic, dynamic>>(boxName);
  }

  @override
  Future<List<ArchiveEntry>> all() async {
    final box = await _box();
    final entries = <ArchiveEntry>[];
    for (final value in box.values) {
      final entry = ArchiveEntry.fromJson(value);
      if (entry != null) {
        entries.add(entry);
      }
    }
    return entries;
  }

  @override
  Future<ArchiveEntry?> find(int movieId) async {
    final box = await _box();
    final value = box.get(movieId);
    return value == null ? null : ArchiveEntry.fromJson(value);
  }

  @override
  Future<void> save(ArchiveEntry entry) async {
    final box = await _box();
    await box.put(entry.movieId, entry.toJson());
  }

  @override
  Future<void> delete(int movieId) async {
    final box = await _box();
    await box.delete(movieId);
  }
}
