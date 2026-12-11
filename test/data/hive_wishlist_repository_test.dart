import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:moviegacha/data/services/hive_wishlist_repository.dart';
import 'package:moviegacha/domain/models/wishlist_entry.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('moviegacha_wishlist_');
    Hive.init(dir.path);
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  WishlistEntry entry(int id) => WishlistEntry(
    movieId: id,
    title: '영화 $id',
    originalTitle: 'Movie $id',
    addedAt: DateTime(2026, 12, id),
    year: 2019,
    score: 86.3,
    tier: 'SSR',
  );

  test('save, delete and reopen the wishlist box', () async {
    final repo = HiveWishlistRepository(boxName: 'wishlist_test');
    expect(await repo.all(), isEmpty);
    await repo.save(entry(1));
    await repo.save(entry(2));
    await repo.save(entry(1));
    expect(await repo.all(), hasLength(2));
    await repo.delete(2);

    await Hive.close();
    final all = await HiveWishlistRepository(boxName: 'wishlist_test').all();
    expect(all.single.movieId, 1);
    expect(all.single.tier, 'SSR');
    expect(all.single.score, 86.3);
    expect(all.single.addedAt, DateTime(2026, 12, 1));
  });

  test('json round trip and broken json', () {
    final restored = WishlistEntry.fromJson(entry(3).toJson())!;
    expect(restored.title, '영화 3');
    expect(restored.year, 2019);
    expect(WishlistEntry.fromJson(<String, dynamic>{'id': 'x'}), isNull);
    expect(
      WishlistEntry.fromJson(<String, dynamic>{'id': 1, 'title': 't', 'addedAt': 'nope'}),
      isNull,
    );
  });
}
