import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../models/song.dart';
import '../services/itunes_service.dart';

enum DiscoverStatus { loading, ready, empty, error }

class DiscoverProvider extends ChangeNotifier {
  DiscoverProvider(this._searcher);

  final SongSearcher _searcher;

  List<Song> featured = [];
  List<Song> popular = [];
  DiscoverStatus status = DiscoverStatus.loading;
  String? errorMessage;

  /// True when a pull-to-refresh failed but older data is still shown.
  bool refreshFailed = false;

  bool _busy = false;
  bool _disposed = false;

  /// Two API calls per load (featured + popular), cached by the service.
  Future<void> load({bool refresh = false}) async {
    if (_busy) return;
    _busy = true;
    refreshFailed = false;
    final hadData = featured.isNotEmpty || popular.isNotEmpty;
    if (!refresh || !hadData) {
      status = DiscoverStatus.loading;
      _notify();
    }
    try {
      final results = await Future.wait([
        _searcher.search(AppConstants.featuredTerm,
            limit: 12, forceRefresh: refresh),
        _searcher.search(AppConstants.popularTerm,
            limit: 25, forceRefresh: refresh),
      ]);
      featured = results[0];
      popular = results[1];
      status = (featured.isEmpty && popular.isEmpty)
          ? DiscoverStatus.empty
          : DiscoverStatus.ready;
      errorMessage = null;
    } on ItunesException catch (e) {
      _fail(e.message, hadData);
    } catch (_) {
      _fail('Could not load music right now. Please retry.', hadData);
    } finally {
      _busy = false;
    }
    _notify();
  }

  void _fail(String message, bool hadData) {
    errorMessage = message;
    if (hadData) {
      refreshFailed = true;
      status = DiscoverStatus.ready; // keep showing what we already have
    } else {
      status = DiscoverStatus.error;
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
