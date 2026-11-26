import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../logic/playback_queue.dart';
import '../models/song.dart';

class StoredQueue {
  const StoredQueue({
    required this.order,
    required this.original,
    required this.index,
  });
  final List<Song> order;
  final List<Song> original;
  final int index;
}


class StorageService {
  StorageService(this._prefs);
  final SharedPreferences _prefs;

  static const favouritesKey = 'favourites_v1';
  static const recentKey = 'recent_searches_v1';
  static const queueKey = 'queue_v1';
  static const shuffleKey = 'shuffle_v1';
  static const repeatKey = 'repeat_v1';

  // ---- favourites ----
  List<Song> loadFavourites() => _decodeSongs(_readString(favouritesKey));

  Future<void> saveFavourites(List<Song> songs) =>
      _prefs.setString(favouritesKey, _encodeSongs(songs));

  // ---- recent searches ----
  List<String> loadRecents() {
    try {
      final list = _prefs.getStringList(recentKey);
      if (list == null) return [];
      return list
          .where((e) => e.trim().isNotEmpty)
          .take(AppConstants.maxRecentSearches)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveRecents(List<String> recents) =>
      _prefs.setStringList(recentKey, recents);

  static List<String> addRecentTo(List<String> current, String term) {
    final t = term.trim();
    if (t.isEmpty) return List.of(current);
    final result = <String>[t];
    for (final existing in current) {
      if (existing.toLowerCase() != t.toLowerCase()) result.add(existing);
    }
    return result.take(AppConstants.maxRecentSearches).toList();
  }

  // ---- queue ----
  Future<void> saveQueue(List<Song> order, List<Song> original, int index) {
    final data = {
      'order': order.map((s) => s.toJson()).toList(),
      'original': original.map((s) => s.toJson()).toList(),
      'index': index,
    };
    return _prefs.setString(queueKey, jsonEncode(data));
  }

  StoredQueue? loadQueue() {
    final raw = _readString(queueKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final data = jsonDecode(raw);
      if (data is! Map) return null;
      final order = _songsFrom(data['order']);
      if (order.isEmpty) return null;
      final original = _songsFrom(data['original']);
      final idx = data['index'];
      var index = idx is int ? idx : 0;
      if (index < 0 || index >= order.length) index = 0;
      return StoredQueue(order: order, original: original, index: index);
    } catch (_) {
      return null;
    }
  }

  // ---- settings ----
  bool loadShuffle() {
    try {
      return _prefs.getBool(shuffleKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> saveShuffle(bool value) => _prefs.setBool(shuffleKey, value);

  RepeatMode loadRepeatMode() {
    try {
      final i = _prefs.getInt(repeatKey);
      if (i == null || i < 0 || i >= RepeatMode.values.length) {
        return RepeatMode.off;
      }
      return RepeatMode.values[i];
    } catch (_) {
      return RepeatMode.off;
    }
  }

  Future<void> saveRepeatMode(RepeatMode mode) =>
      _prefs.setInt(repeatKey, mode.index);

  // ---- helpers ----
  String? _readString(String key) {
    try {
      return _prefs.getString(key);
    } catch (_) {
      return null;
    }
  }

  static String _encodeSongs(List<Song> songs) =>
      jsonEncode(songs.map((s) => s.toJson()).toList());

  static List<Song> _decodeSongs(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      return _songsFrom(jsonDecode(raw));
    } catch (_) {
      return [];
    }
  }

  static List<Song> _songsFrom(Object? data) {
    if (data is! List) return [];
    return data.map(Song.tryFromJson).whereType<Song>().toList();
  }
}
