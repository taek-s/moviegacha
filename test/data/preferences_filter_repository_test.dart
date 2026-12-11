import 'package:flutter_test/flutter_test.dart';
import 'package:moviegacha/data/services/preferences_filter_store.dart';
import 'package:moviegacha/domain/models/movie_filters.dart';
import 'package:moviegacha/domain/models/person.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('filters survive a local save and load', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final repository = PreferencesFilterRepository();
    const filters = MovieFilters(
      genreIds: <int>[53, 18],
      originCountry: 'KR',
      originalLanguage: 'ko',
      director: SelectedPerson(id: 21684, name: '봉준호'),
      yearFrom: 2010,
      yearTo: 2020,
      minRating: 7.5,
      minVoteCount: 100,
    );

    await repository.save(filters);
    final loaded = await repository.load();

    expect(loaded.genreIds, <int>[18, 53]);
    expect(loaded.originCountry, 'KR');
    expect(loaded.director, const SelectedPerson(id: 21684, name: '봉준호'));
    expect(loaded.minRating, 7.5);
    expect(loaded.minVoteCount, 100);
  });

  test('broken json falls back to empty filters', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      PreferencesFilterRepository.storageKey: '{',
    });
    final repository = PreferencesFilterRepository();
    expect(await repository.load(), MovieFilters.empty);
  });

  test('OTT selection, runtime and exclude-watched survive a restart', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await PreferencesFilterRepository().save(
      const MovieFilters(
        providerIds: <int>[1883, 8],
        runtimeMin: 60,
        runtimeMax: 120,
        excludeWatched: false,
      ),
    );
    final loaded = await PreferencesFilterRepository().load();
    expect(loaded.providerIds, <int>[8, 1883]);
    expect(loaded.runtimeMin, 60);
    expect(loaded.runtimeMax, 120);
    expect(loaded.excludeWatched, isFalse);
    expect(loaded.hasAny, isTrue);
  });

  test('filters saved before this version default to excluding watched movies', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      PreferencesFilterRepository.storageKey: '{"genreIds":[18]}',
    });
    final loaded = await PreferencesFilterRepository().load();
    expect(loaded.excludeWatched, isTrue);
    expect(loaded.providerIds, isEmpty);
  });
}
