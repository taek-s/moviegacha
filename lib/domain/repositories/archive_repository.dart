import '../models/archive_entry.dart';

/// 기기에 저장하는 "이미 본 영화" 아카이브.
abstract class ArchiveRepository {
  Future<List<ArchiveEntry>> all();

  Future<ArchiveEntry?> find(int movieId);

  /// 같은 영화가 있으면 덮어씁니다.
  Future<void> save(ArchiveEntry entry);

  Future<void> delete(int movieId);
}

/// 메모리에만 두는 구현. 테스트와 저장소를 열지 못했을 때 씁니다.
class MemoryArchiveRepository implements ArchiveRepository {
  MemoryArchiveRepository([Iterable<ArchiveEntry> initial = const <ArchiveEntry>[]]) {
    for (final entry in initial) {
      _items[entry.movieId] = entry;
    }
  }

  final Map<int, ArchiveEntry> _items = <int, ArchiveEntry>{};

  @override
  Future<List<ArchiveEntry>> all() async => _items.values.toList();

  @override
  Future<ArchiveEntry?> find(int movieId) async => _items[movieId];

  @override
  Future<void> save(ArchiveEntry entry) async {
    _items[entry.movieId] = entry;
  }

  @override
  Future<void> delete(int movieId) async {
    _items.remove(movieId);
  }
}
