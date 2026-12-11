import '../models/archive_entry.dart';

enum ArchiveSort {
  recent('최근 본 순'),
  stars('별점 높은 순');

  const ArchiveSort(this.label);

  final String label;
}

/// [entries]를 [starFilter](null이면 전체)로 거르고 [sort]로 정렬합니다.
///
/// 별점 순은 별점이 같으면 최근 것부터, 최근 순은 시각이 같으면 제목 순입니다.
List<ArchiveEntry> queryArchive(
  List<ArchiveEntry> entries, {
  ArchiveSort sort = ArchiveSort.recent,
  double? starFilter,
}) {
  final filtered = starFilter == null
      ? List<ArchiveEntry>.of(entries)
      : entries.where((ArchiveEntry e) => e.stars == starFilter).toList();
  filtered.sort((ArchiveEntry a, ArchiveEntry b) {
    if (sort == ArchiveSort.stars) {
      final byStars = b.stars.compareTo(a.stars);
      if (byStars != 0) {
        return byStars;
      }
    }
    final byDate = b.watchedAt.compareTo(a.watchedAt);
    if (byDate != 0) {
      return byDate;
    }
    return a.title.compareTo(b.title);
  });
  return filtered;
}

/// 별점(5.0, 4.5, ...)별 묶음. 높은 별점부터, 각 묶음 안은 최근 순입니다. 빈 묶음은 없습니다.
List<({double stars, List<ArchiveEntry> entries})> groupArchiveByStars(List<ArchiveEntry> entries) {
  final sorted = queryArchive(entries, sort: ArchiveSort.stars);
  final groups = <({double stars, List<ArchiveEntry> entries})>[];
  for (final entry in sorted) {
    if (groups.isEmpty || groups.last.stars != entry.stars) {
      groups.add((stars: entry.stars, entries: <ArchiveEntry>[entry]));
    } else {
      groups.last.entries.add(entry);
    }
  }
  return groups;
}

/// 별점별 편수. 별점이 높은 순.
Map<double, int> countByStars(List<ArchiveEntry> entries) {
  final counts = <double, int>{};
  for (final entry in entries) {
    counts[entry.stars] = (counts[entry.stars] ?? 0) + 1;
  }
  final keys = counts.keys.toList()..sort((double a, double b) => b.compareTo(a));
  return <double, int>{for (final key in keys) key: counts[key]!};
}

/// 뽑기에서 뺄 영화 id. 이번 세션에 이미 나온 영화와, [excludeWatched]가 켜져 있으면 아카이브의 영화.
Set<int> excludedMovieIds({
  required Set<int> sessionSeen,
  required Iterable<int> archivedIds,
  required bool excludeWatched,
}) {
  return <int>{...sessionSeen, if (excludeWatched) ...archivedIds};
}

/// "★ 4.5" 같은 표시
String formatStars(double stars) {
  return stars == stars.roundToDouble() ? stars.toStringAsFixed(1) : stars.toString();
}
