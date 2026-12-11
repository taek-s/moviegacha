import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/movie_detail.dart';

abstract class OmdbRatingsCache {
  Future<List<RatingScore>?> read(String imdbId);

  Future<void> write(String imdbId, List<RatingScore> ratings);
}

class MemoryOmdbRatingsCache implements OmdbRatingsCache {
  final Map<String, List<RatingScore>> _entries = <String, List<RatingScore>>{};

  @override
  Future<List<RatingScore>?> read(String imdbId) async {
    final cached = _entries[imdbId.trim().toLowerCase()];
    if (cached == null) {
      return null;
    }
    return List<RatingScore>.of(cached);
  }

  @override
  Future<void> write(String imdbId, List<RatingScore> ratings) async {
    _entries[imdbId.trim().toLowerCase()] = List<RatingScore>.of(ratings);
  }
}

class PreferencesOmdbRatingsCache implements OmdbRatingsCache {
  PreferencesOmdbRatingsCache({this._preferences});

  /// v2: IMDb 표 수(imdbVotes)도 저장합니다. v1에는 표 수가 없어 다시 받습니다.
  static const String storageKey = 'moviegacha_omdb_cache_v2';

  final SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async {
    return _preferences ?? SharedPreferences.getInstance();
  }

  @override
  Future<List<RatingScore>?> read(String imdbId) async {
    final all = await _load();
    final raw = all[imdbId.trim().toLowerCase()];
    if (raw is! List) {
      return null;
    }
    final ratings = <RatingScore>[];
    for (final item in raw) {
      if (item is! Map) {
        continue;
      }
      final source = item['source'];
      final value = item['value'];
      if (source is String && value is String && source.isNotEmpty && value.isNotEmpty) {
        final votes = item['votes'];
        ratings.add(RatingScore(source: source, value: value, votes: votes is int ? votes : null));
      }
    }
    return ratings;
  }

  @override
  Future<void> write(String imdbId, List<RatingScore> ratings) async {
    final all = await _load();
    all[imdbId.trim().toLowerCase()] = <Map<String, Object>>[
      for (final rating in ratings)
        <String, Object>{
          'source': rating.source,
          'value': rating.value,
          if (rating.votes != null) 'votes': rating.votes!,
        },
    ];
    final prefs = await _prefs();
    await prefs.setString(storageKey, jsonEncode(all));
  }

  Future<Map<String, dynamic>> _load() async {
    final prefs = await _prefs();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.trim().isEmpty) {
      return <String, dynamic>{};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } on FormatException {
      return <String, dynamic>{};
    }
    return <String, dynamic>{};
  }
}
