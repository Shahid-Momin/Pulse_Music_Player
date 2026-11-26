import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../models/song.dart';
import '../services/itunes_service.dart';
import '../services/storage_service.dart';

enum SearchStatus { idle, loading, results, empty, error }

class SearchProvider extends ChangeNotifier {
  SearchProvider({
    required SongSearcher searcher,
    required StorageService storage,
    Duration debounce = AppConstants.searchDebounce,
  })  : _searcher = searcher,
        _storage = storage,
        _debounce = debounce {
    recents = _storage.loadRecents();
  }

  final SongSearcher _searcher;
  final StorageService _storage;
  final Duration _debounce;

  List<String> recents = [];
  List<Song> results = [];
  SearchStatus status = SearchStatus.idle;
  String? errorMessage;
  String query = '';

  Timer? _timer;
  int _requestId = 0; // newest request wins
  bool _disposed = false;

  /// Called for every keystroke: debounced, trimmed, never fires for blanks.
  void onQueryChanged(String text) {
    _timer?.cancel();
    final term = text.trim();
    query = term;
    if (term.isEmpty) {
      _reset();
      return;
    }
    _timer = Timer(_debounce, () => unawaited(_run(term)));
  }

  /// Immediate search (submit / tapping a recent search).
  Future<void> searchNow(String text) {
    _timer?.cancel();
    final term = text.trim();
    query = term;
    if (term.isEmpty) {
      _reset();
      return Future<void>.value();
    }
    addRecent(term);
    return _run(term);
  }

  Future<void> retry() {
    if (query.isEmpty) return Future<void>.value();
    _timer?.cancel();
    return _run(query, forceRefresh: true);
  }

  void _reset() {
    _requestId++; // invalidate anything in flight
    results = [];
    status = SearchStatus.idle;
    errorMessage = null;
    _notify();
  }

  Future<void> _run(String term, {bool forceRefresh = false}) async {
    final id = ++_requestId;
    status = SearchStatus.loading;
    errorMessage = null;
    _notify();
    try {
      final found = await _searcher
          .search(term, forceRefresh: forceRefresh)
          .timeout(AppConstants.requestTimeout * 2);
      if (id != _requestId) return; // stale response: ignore
      results = found;
      status = found.isEmpty ? SearchStatus.empty : SearchStatus.results;
    } on ItunesException catch (e) {
      if (id != _requestId) return;
      results = [];
      status = SearchStatus.error;
      errorMessage = e.message;
    } catch (_) {
      if (id != _requestId) return;
      results = [];
      status = SearchStatus.error;
      errorMessage = 'Something went wrong while searching. Please retry.';
    }
    _notify();
  }

  void addRecent(String term) {
    recents = StorageService.addRecentTo(recents, term);
    unawaited(_storage.saveRecents(recents));
    _notify();
  }

  void rememberCurrentQuery() {
    if (query.isNotEmpty) addRecent(query);
  }

  void removeRecent(String term) {
    recents = recents.where((e) => e != term).toList();
    unawaited(_storage.saveRecents(recents));
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
