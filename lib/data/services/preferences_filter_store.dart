import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/movie_filters.dart';
import '../../domain/repositories/filter_repository.dart';

class PreferencesFilterRepository implements FilterRepository {
  PreferencesFilterRepository({this._preferences});

  static const String storageKey = 'moviegacha_filters_v1';

  final SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async {
    return _preferences ?? SharedPreferences.getInstance();
  }

  @override
  Future<MovieFilters> load() async {
    final prefs = await _prefs();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.trim().isEmpty) {
      return MovieFilters.empty;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return MovieFilters.empty;
      }
      return MovieFilters.fromJson(decoded);
    } on FormatException {
      return MovieFilters.empty;
    }
  }

  @override
  Future<void> save(MovieFilters filters) async {
    final prefs = await _prefs();
    await prefs.setString(
      storageKey,
      jsonEncode(filters.normalized().toJson()),
    );
  }
}
