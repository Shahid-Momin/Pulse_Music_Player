import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../logic/playback_queue.dart';
import '../models/song.dart';
import '../services/audio_engine.dart';
import '../services/storage_service.dart';

/// Central playback controller: executes [PlaybackQueue] decisions on the one
/// shared [AudioEngine]. Latest request always wins (token guard).
class MusicProvider extends ChangeNotifier {
  MusicProvider({
    required AudioEngine engine,
    required StorageService storage,
    PlaybackQueue? queue,
  })  : _engine = engine,
        _storage = storage,
        queue = queue ?? PlaybackQueue();

  final AudioEngine _engine;
  final StorageService _storage;
  final PlaybackQueue queue;

  /// High-frequency values live in notifiers so only seek bars rebuild.
  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> duration =
      ValueNotifier(AppConstants.previewDuration);

  final List<StreamSubscription<dynamic>> _subs = [];
  List<Song> _favourites = [];
  Set<int> _favouriteIds = {};

  bool _isPlaying = false;
  bool _isLoading = false;
  bool _disposed = false;
  int _token = 0; // incremented for every new load / stop
  int? _loadedId; // id of the song currently loaded in the engine
  String? _errorMessage;

  // ---------------------------------------------------------------- getters
  Song? get current => queue.current;
  bool get isLoading => _isLoading;
  bool get isPlaying => _isPlaying;

  /// What the play/pause button should show.
  bool get showPlaying => _isPlaying || _isLoading;
  String? get errorMessage => _errorMessage;
  RepeatMode get repeatMode => queue.repeatMode;
  bool get shuffle => queue.shuffle;
  List<Song> get favourites => List.unmodifiable(_favourites);
  bool isFavourite(int id) => _favouriteIds.contains(id);
  Song? favouriteById(int id) => _favourites.firstWhereOrNull((s) => s.id == id);

  // ------------------------------------------------------------------- init
  Future<void> init() async {
    _favourites = _storage.loadFavourites();
    _favouriteIds = _favourites.map((s) => s.id).toSet();

    queue.repeatMode = _storage.loadRepeatMode();
    final shuffle = _storage.loadShuffle();
    final stored = _storage.loadQueue();
    if (stored != null) {
      // Restore the queue but never auto-start audio.
      queue.restore(
        order: stored.order,
        original: stored.original,
        index: stored.index,
        shuffle: shuffle,
      );
    } else {
      queue.setShuffle(shuffle);
    }

    _subs.add(_engine.playingStream.listen((p) {
      _isPlaying = p;
      _notify();
    }));
    _subs.add(_engine.positionStream.listen(_onPosition));
    _subs.add(_engine.completedStream.listen((_) => _onCompleted()));
    _notify();
  }

  void _onPosition(Duration p) {
    if (_isLoading || _loadedId == null || _loadedId != queue.current?.id) {
      return;
    }
    position.value = p > duration.value ? duration.value : p;
  }

  void _onCompleted() {
    if (_isLoading || _loadedId == null || _loadedId != queue.current?.id) {
      return;
    }
    unawaited(_apply(queue.onCompleted()));
  }

  // ------------------------------------------------------- playback actions

  /// Rule 1: tapping a song sets the queue to its list and plays from there.
  Future<void> playFromList(List<Song> list, Song song) async {
    if (!song.hasPreview) return;
    final index = list.indexWhere((s) => s.id == song.id);
    if (index < 0) return;
    queue.setQueue(list, index);
    _persistQueue();
    await _playCurrent();
  }

  Future<void> playAt(int absoluteIndex) => _apply(queue.jumpTo(absoluteIndex));

  Future<void> next() => _apply(queue.next());

  Future<void> previous() => _apply(queue.previous(position.value));

  Future<void> togglePlay() async {
    final song = queue.current;
    if (song == null) return;
    if (!song.hasPreview) {
      await next();
      return;
    }
    if (showPlaying) {
      if (_isLoading) {
        _token++; // cancel the in-flight load
        _isLoading = false;
        _loadedId = null;
      }
      await _engine.pause();
      _notify();
      return;
    }
    if (_loadedId != song.id) {
      await _playCurrent();
    } else {
      if (position.value >= duration.value) {
        await _engine.seek(Duration.zero);
        position.value = Duration.zero;
      }
      await _engine.play();
    }
  }

  Future<void> seek(Duration to) async {
    if (_loadedId == null || _isLoading) return;
    final clamped = to < Duration.zero
        ? Duration.zero
        : (to > duration.value ? duration.value : to);
    position.value = clamped;
    await _engine.seek(clamped);
  }

  /// Loads and plays the queue's current song. Only the newest call may touch
  /// the engine or the UI state once its load finishes.
  Future<void> _playCurrent() async {
    final song = queue.current;
    if (song == null || !song.hasPreview) return;

    final token = ++_token;
    _loadedId = null;
    _isLoading = true;
    _errorMessage = null;
    position.value = Duration.zero;
    duration.value = AppConstants.previewDuration;
    _notify();

    try {
      await _engine.pause(); // stop the previous stream before switching
      if (token != _token) return;
      final loaded = await _engine.load(song.previewUrl!);
      if (token != _token) return; // a newer request superseded this one
      if (loaded != null && loaded > Duration.zero) duration.value = loaded;
      _loadedId = song.id;
      _isLoading = false;
      await _engine.play();
      _notify();
    } catch (_) {
      if (token != _token) return; // interrupted by a newer load: ignore
      _isLoading = false;
      _isPlaying = false;
      _loadedId = null;
      _errorMessage = 'Could not load this preview. Check your connection '
          'and try again.';
      _notify();
    }
  }

  Future<void> _apply(QueueDecision d) async {
    switch (d.action) {
      case QueueAction.play:
        _persistQueue();
        await _playCurrent();
        break;
      case QueueAction.restart:
        if (_loadedId != null && _loadedId == queue.current?.id && !_isLoading) {
          await _engine.seek(Duration.zero);
          position.value = Duration.zero;
          await _engine.play();
        } else {
          await _playCurrent();
        }
        break;
      case QueueAction.stop:
        _persistQueue();
        await _stopAtStart();
        break;
      case QueueAction.none:
        _persistQueue();
        _notify();
        break;
    }
  }

  Future<void> _stopAtStart() async {
    _token++; // invalidate any pending load
    _isLoading = false;
    if (queue.current == null || _loadedId != queue.current?.id) {
      _loadedId = null;
    }
    try {
      await _engine.pause();
      if (_loadedId != null) await _engine.seek(Duration.zero);
    } catch (_) {}
    position.value = Duration.zero;
    _isPlaying = false;
    _notify();
  }

  // ---------------------------------------------------------- shuffle/repeat
  void toggleShuffle() {
    queue.setShuffle(!queue.shuffle);
    unawaited(_storage.saveShuffle(queue.shuffle));
    _persistQueue();
    _notify();
  }

  void cycleRepeat() {
    queue.repeatMode = switch (queue.repeatMode) {
      RepeatMode.off => RepeatMode.all,
      RepeatMode.all => RepeatMode.one,
      RepeatMode.one => RepeatMode.off,
    };
    unawaited(_storage.saveRepeatMode(queue.repeatMode));
    _notify();
  }

  // ------------------------------------------------------------ queue edits
  Future<void> removeFromQueue(int absoluteIndex) async {
    final d = queue.removeAt(absoluteIndex);
    if (queue.current == null) _loadedId = null;
    await _apply(d);
  }

  void clearUpcoming() {
    queue.clearUpcoming();
    _persistQueue();
    _notify();
  }

  /// Indices are relative to [PlaybackQueue.upcoming].
  void reorderUpcoming(int oldIndex, int newIndex) {
    final base = queue.currentIndex + 1;
    queue.reorder(base + oldIndex, base + newIndex);
    _persistQueue();
    _notify();
  }

  // -------------------------------------------------------------- favourites
  void toggleFavourite(Song song) {
    if (_favouriteIds.contains(song.id)) {
      _favourites = _favourites.where((s) => s.id != song.id).toList();
    } else {
      _favourites = [song, ..._favourites];
    }
    _favouriteIds = _favourites.map((s) => s.id).toSet();
    unawaited(_storage.saveFavourites(_favourites));
    _notify();
  }

  void clearError() {
    _errorMessage = null;
    _notify();
  }

  // ----------------------------------------------------------------- helpers
  void _persistQueue() {
    unawaited(_storage.saveQueue(
      queue.songs,
      queue.originalOrder,
      queue.currentIndex,
    ));
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final s in _subs) {
      s.cancel();
    }
    position.dispose();
    duration.dispose();
    unawaited(_engine.dispose());
    super.dispose();
  }
}
