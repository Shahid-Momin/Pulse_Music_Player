import 'dart:math';

import '../models/song.dart';

enum RepeatMode { off, all, one }

/// What the audio layer should do after a queue decision.
enum QueueAction {
  /// Load and play [QueueDecision.song] (the queue index already moved).
  play,

  /// Seek the current song to 0 and play.
  restart,

  /// Stop playback and show the play button.
  stop,

  /// Nothing to do for the audio layer.
  none,
}

class QueueDecision {
  const QueueDecision(this.action, [this.song]);
  final QueueAction action;
  final Song? song;

  @override
  String toString() => 'QueueDecision($action, $song)';
}

/// Pure-Dart playback queue. No Flutter imports, no audio: it only decides
/// *which* song is next. The audio layer executes the returned decision.
class PlaybackQueue {
  PlaybackQueue({Random? random}) : _random = random ?? Random();

  static const restartThreshold = Duration(seconds: 3);

  final Random _random;

  /// The order the songs were originally set in (restored when shuffle ends).
  List<Song> _original = [];

  /// The active play order (== original, or current + shuffled rest).
  List<Song> _order = [];
  int _index = -1;
  bool _shuffle = false;

  RepeatMode repeatMode = RepeatMode.off;

  List<Song> get songs => List.unmodifiable(_order);
  List<Song> get originalOrder => List.unmodifiable(_original);
  int get currentIndex => _index;
  bool get shuffle => _shuffle;
  bool get isEmpty => _order.isEmpty;

  Song? get current => (_index >= 0 && _index < _order.length) ? _order[_index] : null;

  List<Song> get upcoming {
    final from = _index + 1;
    if (from >= _order.length) return const [];
    return List.unmodifiable(_order.sublist(from));
  }

  // ---------------------------------------------------------------------
  // Rule 1: selecting a song sets the queue to that exact list.
  // ---------------------------------------------------------------------
  void setQueue(List<Song> songs, int startIndex) {
    if (songs.isEmpty) {
      clear();
      return;
    }
    _original = List.of(songs);
    final start = max(0, min(startIndex, songs.length - 1));
    if (_shuffle) {
      final first = songs[start];
      final rest = List.of(songs)..removeAt(start);
      _order = [first, ..._shuffled(rest)];
      _index = 0;
    } else {
      _order = List.of(songs);
      _index = start;
    }
  }

  void clear() {
    _original = [];
    _order = [];
    _index = -1;
  }

  /// Restores a persisted queue (does not start playback).
  void restore({
    required List<Song> order,
    required List<Song> original,
    required int index,
    required bool shuffle,
  }) {
    _order = List.of(order);
    _original = List.of(original.isEmpty ? order : original);
    _index = _order.isEmpty ? -1 : max(-1, min(index, _order.length - 1));
    _shuffle = shuffle;
  }

  // ---------------------------------------------------------------------
  // Next / completion (Rules 3 and 6)
  // ---------------------------------------------------------------------

  /// Manual Next. Always advances, even in Repeat One. Skips songs without a
  /// preview. At the end: Repeat All wraps, otherwise stops.
  QueueDecision next() {
    final i = _findNext(_index);
    if (i == null) return const QueueDecision(QueueAction.stop);
    _index = i;
    return QueueDecision(QueueAction.play, _order[i]);
  }

  /// Called when the current song finished by itself.
  QueueDecision onCompleted() {
    final cur = current;
    if (repeatMode == RepeatMode.one && cur != null && cur.hasPreview) {
      return QueueDecision(QueueAction.restart, cur);
    }
    return next();
  }

  /// First playable index after [from]; wraps only in Repeat All.
  int? _findNext(int from) {
    for (var i = from + 1; i < _order.length; i++) {
      if (_order[i].hasPreview) return i;
    }
    if (repeatMode == RepeatMode.all) {
      for (var i = 0; i <= from && i < _order.length; i++) {
        if (_order[i].hasPreview) return i;
      }
    }
    return null;
  }

  // ---------------------------------------------------------------------
  // Rule 2: Previous
  // ---------------------------------------------------------------------
  QueueDecision previous(Duration position) {
    final cur = current;
    if (cur != null && position > restartThreshold) {
      return QueueDecision(QueueAction.restart, cur);
    }
    for (var i = _index - 1; i >= 0; i--) {
      if (_order[i].hasPreview) {
        _index = i;
        return QueueDecision(QueueAction.play, _order[i]);
      }
    }
    if (repeatMode == RepeatMode.all) {
      for (var i = _order.length - 1; i >= 0 && i >= _index; i--) {
        if (_order[i].hasPreview) {
          _index = i;
          return QueueDecision(QueueAction.play, _order[i]);
        }
      }
    }
    if (cur != null && cur.hasPreview) {
      return QueueDecision(QueueAction.restart, cur);
    }
    return const QueueDecision(QueueAction.none);
  }

  /// Jump to an absolute queue index (e.g. tapping an item in the queue).
  QueueDecision jumpTo(int index) {
    if (index < 0 || index >= _order.length || !_order[index].hasPreview) {
      return const QueueDecision(QueueAction.none);
    }
    _index = index;
    return QueueDecision(QueueAction.play, _order[index]);
  }

  // ---------------------------------------------------------------------
  // Rule 4: Shuffle
  // ---------------------------------------------------------------------
  void setShuffle(bool on) {
    if (on == _shuffle) return;
    _shuffle = on;
    final cur = current;
    if (cur == null) return;
    if (on) {
      final rest = List.of(_order)..removeAt(_index);
      _order = [cur, ..._shuffled(rest)];
      _index = 0;
    } else {
      _order = List.of(_original);
      final i = _order.indexWhere((s) => s.id == cur.id);
      _index = i;
    }
  }

  /// Fisher-Yates using the injectable [Random] (deterministic in tests).
  List<Song> _shuffled(List<Song> input) {
    final list = List.of(input);
    for (var i = list.length - 1; i > 0; i--) {
      final j = _random.nextInt(i + 1);
      final tmp = list[i];
      list[i] = list[j];
      list[j] = tmp;
    }
    return list;
  }

  // ---------------------------------------------------------------------
  // Rule 5: removal
  // ---------------------------------------------------------------------
  QueueDecision removeAt(int index) {
    if (index < 0 || index >= _order.length) {
      return const QueueDecision(QueueAction.none);
    }
    final removed = _order.removeAt(index);
    _removeFromOriginal(removed);

    if (index < _index) {
      _index--;
      return const QueueDecision(QueueAction.none);
    }
    if (index > _index) return const QueueDecision(QueueAction.none);

    // The current song was removed.
    if (_order.isEmpty) {
      _index = -1;
      return const QueueDecision(QueueAction.stop);
    }
    final n = _findNext(index - 1); // the song that slid into [index] first
    if (n != null) {
      _index = n;
      return QueueDecision(QueueAction.play, _order[n]);
    }
    _index = index - 1; // may be -1 when nothing before it
    return const QueueDecision(QueueAction.stop);
  }

  /// Removes everything after the current song.
  void clearUpcoming() {
    final keep = _index + 1;
    if (keep >= _order.length) return;
    final removed = _order.sublist(keep);
    _order = _order.sublist(0, keep);
    for (final s in removed) {
      _removeFromOriginal(s);
    }
  }

  /// Same semantics as ReorderableListView.onReorder (absolute indices).
  void reorder(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= _order.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    newIndex = max(0, min(newIndex, _order.length - 1));
    final cur = current;
    final item = _order.removeAt(oldIndex);
    _order.insert(newIndex, item);
    _index = cur == null ? -1 : _order.indexWhere((s) => s.id == cur.id);
    if (!_shuffle) _original = List.of(_order);
  }

  void _removeFromOriginal(Song s) {
    final i = _original.indexWhere((e) => e.id == s.id);
    if (i >= 0) _original.removeAt(i);
  }
}
