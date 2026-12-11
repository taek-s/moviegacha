import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../domain/models/movie_filters.dart';
import '../../../../domain/models/person.dart';
import '../../../app_providers.dart';

class FilterViewModel extends AsyncNotifier<MovieFilters> {
  int _token = 0;

  @override
  Future<MovieFilters> build() {
    return ref.read(filterRepositoryProvider).load();
  }

  Future<void> toggleGenre(int id) async {
    final current = _current;
    final next = current.genreIds.contains(id)
        ? current.genreIds.where((int genreId) => genreId != id).toList()
        : <int>[...current.genreIds, id];
    await _persist(current.copyWith(genreIds: next));
  }

  Future<void> setOriginCountry(String? code) {
    return _persist(_current.copyWith(originCountry: code, clearOriginCountry: code == null));
  }

  Future<void> setOriginalLanguage(String? code) {
    return _persist(
      _current.copyWith(originalLanguage: code, clearOriginalLanguage: code == null),
    );
  }

  Future<void> setDirector(SelectedPerson? person) {
    return _persist(_current.copyWith(director: person, clearDirector: person == null));
  }

  Future<void> setCast(SelectedPerson? person) {
    return _persist(_current.copyWith(cast: person, clearCast: person == null));
  }

  Future<void> setYearFrom(int? year) {
    return _persist(_current.copyWith(yearFrom: year, clearYearFrom: year == null));
  }

  Future<void> setYearTo(int? year) {
    return _persist(_current.copyWith(yearTo: year, clearYearTo: year == null));
  }

  Future<void> setMinRating(double? rating) {
    return _persist(
      _current.copyWith(minRating: rating, clearMinRating: rating == null || rating <= 0),
    );
  }

  Future<void> setMinVoteCount(int? count) {
    return _persist(
      _current.copyWith(
        minVoteCount: count,
        clearMinVoteCount: count == null || count <= 0,
      ),
    );
  }

  Future<void> toggleProvider(int id) {
    final current = _current;
    final next = current.providerIds.contains(id)
        ? current.providerIds.where((int providerId) => providerId != id).toList()
        : <int>[...current.providerIds, id];
    return _persist(current.copyWith(providerIds: next));
  }

  Future<void> clearProviders() => _persist(_current.copyWith(providerIds: const <int>[]));

  /// null은 그쪽 제한 없음.
  Future<void> setRuntime({int? min, int? max}) {
    return _persist(
      _current.copyWith(
        runtimeMin: min,
        runtimeMax: max,
        clearRuntimeMin: min == null,
        clearRuntimeMax: max == null,
      ),
    );
  }

  Future<void> setExcludeWatched(bool value) {
    return _persist(_current.copyWith(excludeWatched: value));
  }

  /// 초기화해도 "본 영화 제외" 설정은 유지합니다.
  Future<void> reset() {
    return _persist(MovieFilters(excludeWatched: _current.excludeWatched));
  }

  MovieFilters get _current => state.asData?.value ?? MovieFilters.empty;

  Future<void> _persist(MovieFilters filters) async {
    final normalized = filters.normalized();
    final token = ++_token;
    state = AsyncData<MovieFilters>(normalized);
    await ref.read(filterRepositoryProvider).save(normalized);
    if (token != _token) {
      return;
    }
  }
}

enum PersonRole { director, cast }

class PersonSearchState {
  const PersonSearchState({
    this.results = const <PersonHit>[],
    this.loading = false,
    this.error,
  });

  final List<PersonHit> results;
  final bool loading;
  final String? error;
}

class PersonSearchViewModel extends FamilyNotifier<PersonSearchState, PersonRole> {
  int _token = 0;

  @override
  PersonSearchState build(PersonRole arg) => const PersonSearchState();

  Future<void> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      _token += 1;
      state = const PersonSearchState();
      return;
    }
    final token = ++_token;
    state = const PersonSearchState(loading: true);
    try {
      final results = await ref.read(movieRepositoryProvider).searchPeople(trimmed);
      if (token != _token) {
        return;
      }
      state = PersonSearchState(results: results);
    } on Object catch (error) {
      if (token != _token) {
        return;
      }
      state = PersonSearchState(error: messageOf(error));
    }
  }

  void clear() {
    _token += 1;
    state = const PersonSearchState();
  }
}
