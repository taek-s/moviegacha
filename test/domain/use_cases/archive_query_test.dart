import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/domain/models/archive_entry.dart';
import 'package:moviegacha/domain/use_cases/archive_query.dart';

ArchiveEntry entry(int id, double stars, int day, {String title = ''}) {
  return ArchiveEntry(
    movieId: id,
    title: title.isEmpty ? '영화 $id' : title,
    originalTitle: 'Movie $id',
    stars: stars,
    watchedAt: DateTime(2026, 12, day),
  );
}

void main() {
  final entries = <ArchiveEntry>[
    entry(1, 4.5, 1),
    entry(2, 5, 2),
    entry(3, 4.5, 3),
    entry(4, 3, 4),
  ];

  test('recent sort puts the newest first', () {
    expect(queryArchive(entries).map((ArchiveEntry e) => e.movieId), <int>[4, 3, 2, 1]);
  });

  test('star sort is by stars then newest', () {
    expect(
      queryArchive(entries, sort: ArchiveSort.stars).map((ArchiveEntry e) => e.movieId),
      <int>[2, 3, 1, 4],
    );
  });

  test('star filter keeps only that rating', () {
    expect(
      queryArchive(entries, starFilter: 4.5).map((ArchiveEntry e) => e.movieId),
      <int>[3, 1],
    );
  });

  test('groups and counts by stars, highest first', () {
    final groups = groupArchiveByStars(entries);
    expect(groups.map((g) => g.stars), <double>[5, 4.5, 3]);
    expect(groups[1].entries.map((ArchiveEntry e) => e.movieId), <int>[3, 1]);
    expect(countByStars(entries), <double, int>{5: 1, 4.5: 2, 3: 1});
  });

  test('exclude watched adds archived ids only when switched on', () {
    expect(
      excludedMovieIds(sessionSeen: <int>{10}, archivedIds: <int>[1, 2], excludeWatched: true),
      <int>{10, 1, 2},
    );
    expect(
      excludedMovieIds(sessionSeen: <int>{10}, archivedIds: <int>[1, 2], excludeWatched: false),
      <int>{10},
    );
  });

  test('stars clamp to half steps between 0.5 and 5', () {
    expect(ArchiveEntry.clampStars(0), 0.5);
    expect(ArchiveEntry.clampStars(3.3), 3.5);
    expect(ArchiveEntry.clampStars(7), 5);
    expect(formatStars(4.5), '4.5');
    expect(formatStars(5), '5.0');
  });

  test('json round trip and broken json', () {
    final original = ArchiveEntry(
      movieId: 496243,
      title: '기생충',
      originalTitle: '기생충',
      posterUrl: 'https://image.tmdb.org/t/p/w500/x.jpg',
      year: 2019,
      stars: 4.5,
      memo: '두 번 봐도 좋음',
      watchedAt: DateTime(2026, 12, 11, 10, 30),
      score: 91.3,
      tier: 'SSR',
    );
    final restored = ArchiveEntry.fromJson(original.toJson())!;
    expect(restored.movieId, 496243);
    expect(restored.stars, 4.5);
    expect(restored.memo, '두 번 봐도 좋음');
    expect(restored.watchedAt, original.watchedAt);
    expect(restored.score, 91.3);
    expect(restored.tier, 'SSR');
    expect(ArchiveEntry.fromJson(<String, dynamic>{'movieId': 'x'}), isNull);
  });
}
