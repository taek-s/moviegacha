import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:moviegacha/data/services/hive_archive_repository.dart';
import 'package:moviegacha/domain/models/archive_entry.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('moviegacha_archive_');
    Hive.init(dir.path);
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  ArchiveEntry entry(int id, double stars) => ArchiveEntry(
    movieId: id,
    title: '영화 $id',
    originalTitle: 'Movie $id',
    stars: stars,
    watchedAt: DateTime(2026, 12, 11),
    tier: 'SR',
    score: 80,
  );

  test('create, read, update and delete survive reopening the box', () async {
    final repo = HiveArchiveRepository(boxName: 'archive_test');
    expect(await repo.all(), isEmpty);

    await repo.save(entry(1, 4));
    await repo.save(entry(2, 2.5));
    expect((await repo.all()).map((ArchiveEntry e) => e.movieId).toSet(), <int>{1, 2});
    expect((await repo.find(1))!.stars, 4);

    await repo.save(entry(1, 4).copyWith(stars: 5, memo: '최고'));
    final updated = (await repo.find(1))!;
    expect(updated.stars, 5);
    expect(updated.memo, '최고');
    expect((await repo.all()), hasLength(2));

    await repo.delete(2);
    expect(await repo.find(2), isNull);

    await Hive.close();
    final reopened = HiveArchiveRepository(boxName: 'archive_test');
    final all = await reopened.all();
    expect(all, hasLength(1));
    expect(all.single.movieId, 1);
    expect(all.single.tier, 'SR');
  });
}
