import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_music_player/logic/playback_queue.dart';
import 'package:pulse_music_player/models/song.dart';
import 'package:pulse_music_player/providers/music_provider.dart';
import 'package:pulse_music_player/services/audio_engine.dart';
import 'package:pulse_music_player/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeEngine implements AudioEngine {
  final _playing = StreamController<bool>.broadcast();
  final _position = StreamController<Duration>.broadcast();
  final _completed = StreamController<void>.broadcast();

  final List<String> loaded = [];
  final List<String> played = [];
  int pauseCalls = 0;
  String? _current;

  @override
  Stream<bool> get playingStream => _playing.stream;
  @override
  Stream<Duration> get positionStream => _position.stream;
  @override
  Stream<void> get completedStream => _completed.stream;

  @override
  Future<Duration?> load(String url) async {
    loaded.add(url);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    _current = url;
    return const Duration(seconds: 30);
  }

  @override
  Future<void> play() async {
    played.add(_current ?? '');
    _playing.add(true);
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
    _playing.add(false);
  }

  @override
  Future<void> seek(Duration position) async {}

  void emitCompleted() => _completed.add(null);

  @override
  Future<void> dispose() async {
    await _playing.close();
    await _position.close();
    await _completed.close();
  }
}

Song s(int id, {bool preview = true}) => Song(
      id: id,
      title: 'Song $id',
      artist: 'A',
      previewUrl: preview ? 'url$id' : null,
    );

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 120));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeEngine engine;
  late MusicProvider music;
  late StorageService storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = StorageService(await SharedPreferences.getInstance());
    engine = _FakeEngine();
    music = MusicProvider(engine: engine, storage: storage);
    await music.init();
  });

  tearDown(() => music.dispose());

  final list = [s(1), s(2), s(3), s(4)];

  test('tapping a song sets the queue to the list and plays it', () async {
    await music.playFromList(list, list[2]);
    await settle();
    expect(music.queue.songs.map((e) => e.id), [1, 2, 3, 4]);
    expect(music.current!.id, 3);
    expect(engine.played, ['url3']);
    expect(music.showPlaying, isTrue);
  });

  test('rapid Next taps play exactly one stream: the latest song', () async {
    unawaited(music.playFromList(list, list[0]));
    unawaited(music.next());
    unawaited(music.next());
    unawaited(music.next());
    await settle();
    expect(music.current!.id, 4);
    expect(engine.played, ['url4']); // stale loads never started playback
    expect(music.isLoading, isFalse);
  });

  test('rapidly tapping different songs: the last tap wins', () async {
    unawaited(music.playFromList(list, list[0]));
    unawaited(music.playFromList(list, list[1]));
    unawaited(music.playFromList(list, list[3]));
    await settle();
    expect(music.current!.id, 4);
    expect(engine.played, ['url4']);
  });

  test('songs without a preview cannot be started', () async {
    final l = [s(1), s(2, preview: false)];
    await music.playFromList(l, l[1]);
    await settle();
    expect(music.current, isNull);
    expect(engine.loaded, isEmpty);
  });

  test('Next skips songs without a preview', () async {
    final l = [s(1), s(2, preview: false), s(3)];
    await music.playFromList(l, l[0]);
    await settle();
    await music.next();
    await settle();
    expect(music.current!.id, 3);
  });

  test('Repeat Off: completion of the last song stops and shows play',
      () async {
    final l = [s(1), s(2)];
    await music.playFromList(l, l[1]);
    await settle();
    engine.emitCompleted();
    await settle();
    expect(music.showPlaying, isFalse);
    expect(music.current!.id, 2);
  });

  test('Repeat One: completion replays the same song', () async {
    final l = [s(1), s(2)];
    music.cycleRepeat(); // all
    music.cycleRepeat(); // one
    expect(music.repeatMode, RepeatMode.one);
    await music.playFromList(l, l[0]);
    await settle();
    engine.emitCompleted();
    await settle();
    expect(music.current!.id, 1);
    expect(music.showPlaying, isTrue);
  });

  test('removing the current song plays the next one', () async {
    await music.playFromList(list, list[1]);
    await settle();
    await music.removeFromQueue(music.queue.currentIndex);
    await settle();
    expect(music.current!.id, 3);
    expect(engine.played.last, 'url3');
  });

  test('removing the final current song stops playback', () async {
    final l = [s(1), s(2)];
    await music.playFromList(l, l[1]);
    await settle();
    await music.removeFromQueue(1);
    await settle();
    expect(music.showPlaying, isFalse);
  });

  test('a failing load shows an error and does not stay loading', () async {
    final failing = _FailingEngine();
    final m = MusicProvider(engine: failing, storage: storage);
    await m.init();
    await m.playFromList(list, list[0]);
    await settle();
    expect(m.isLoading, isFalse);
    expect(m.showPlaying, isFalse);
    expect(m.errorMessage, isNotNull);
    m.dispose();
  });

  test('favourites persist across provider instances', () async {
    music.toggleFavourite(list[0]);
    music.toggleFavourite(list[2]);
    await settle();
    expect(music.isFavourite(1), isTrue);

    final again = MusicProvider(engine: _FakeEngine(), storage: storage);
    await again.init();
    expect(again.favourites.map((e) => e.id), [3, 1]);
    again.dispose();
  });

  test('queue is restored after restart without starting audio', () async {
    await music.playFromList(list, list[1]);
    await settle();

    final fresh = _FakeEngine();
    final again = MusicProvider(engine: fresh, storage: storage);
    await again.init();
    expect(again.current!.id, 2);
    expect(again.queue.songs.length, 4);
    expect(again.showPlaying, isFalse);
    expect(fresh.loaded, isEmpty);
    again.dispose();
  });
}

class _FailingEngine extends _FakeEngine {
  @override
  Future<Duration?> load(String url) async {
    throw Exception('network down');
  }
}
