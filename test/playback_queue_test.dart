import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_music_player/logic/playback_queue.dart';
import 'package:pulse_music_player/models/song.dart';

/// Deterministic "random": always picks index 0.
class _ZeroRandom implements Random {
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => 0;
  @override
  int nextInt(int max) => 0;
}

Song s(int id, {bool preview = true}) => Song(
      id: id,
      title: 'Song $id',
      artist: 'Artist',
      previewUrl: preview ? 'https://example.com/$id.m4a' : null,
    );

PlaybackQueue build(int n, {int start = 0, Random? random}) {
  final q = PlaybackQueue(random: random ?? Random(7));
  q.setQueue(List.generate(n, (i) => s(i + 1)), start);
  return q;
}

List<int> ids(List<Song> songs) => songs.map((e) => e.id).toList();

void main() {
  group('Rule 1 - setQueue', () {
    test('sets the exact list and starts at the selected song', () {
      final q = build(5, start: 2);
      expect(ids(q.songs), [1, 2, 3, 4, 5]);
      expect(q.current!.id, 3);
      expect(q.currentIndex, 2);
    });

    test('replaces any previous queue', () {
      final q = build(5, start: 4);
      q.setQueue([s(10), s(11), s(12)], 1);
      expect(ids(q.songs), [10, 11, 12]);
      expect(q.current!.id, 11);
    });
  });

  group('Rule 2 - previous', () {
    test('after 5 seconds restarts the current song', () {
      final q = build(5, start: 2);
      final d = q.previous(const Duration(seconds: 5));
      expect(d.action, QueueAction.restart);
      expect(d.song!.id, 3);
      expect(q.currentIndex, 2);
    });

    test('after 2 seconds goes to the previous song', () {
      final q = build(5, start: 2);
      final d = q.previous(const Duration(seconds: 2));
      expect(d.action, QueueAction.play);
      expect(d.song!.id, 2);
      expect(q.currentIndex, 1);
    });

    test('exactly 3 seconds is NOT "more than 3 seconds"', () {
      final q = build(5, start: 2);
      final d = q.previous(const Duration(seconds: 3));
      expect(d.action, QueueAction.play);
      expect(d.song!.id, 2);
    });

    test('at the first song with Repeat Off restarts instead of looping', () {
      final q = build(3, start: 0);
      final d = q.previous(const Duration(seconds: 1));
      expect(d.action, QueueAction.restart);
      expect(q.currentIndex, 0);
    });

    test('at the first song with Repeat All wraps to the last song', () {
      final q = build(3, start: 0)..repeatMode = RepeatMode.all;
      final d = q.previous(const Duration(seconds: 1));
      expect(d.action, QueueAction.play);
      expect(d.song!.id, 3);
    });

    test('skips songs without a preview', () {
      final q = PlaybackQueue()
        ..setQueue([s(1), s(2, preview: false), s(3)], 2);
      final d = q.previous(Duration.zero);
      expect(d.action, QueueAction.play);
      expect(d.song!.id, 1);
    });
  });

  group('Rule 3 - repeat modes', () {
    test('Repeat Off stops after the last song and does not loop', () {
      final q = build(3, start: 2);
      final d = q.onCompleted();
      expect(d.action, QueueAction.stop);
      expect(q.currentIndex, 2);
    });

    test('Repeat All returns to the first song', () {
      final q = build(3, start: 2)..repeatMode = RepeatMode.all;
      final d = q.onCompleted();
      expect(d.action, QueueAction.play);
      expect(d.song!.id, 1);
      expect(q.currentIndex, 0);
    });

    test('Repeat One replays the current song on completion', () {
      final q = build(3, start: 1)..repeatMode = RepeatMode.one;
      final d = q.onCompleted();
      expect(d.action, QueueAction.restart);
      expect(d.song!.id, 2);
      expect(q.currentIndex, 1);
    });

    test('manual Next in Repeat One still moves to the next song', () {
      final q = build(3, start: 1)..repeatMode = RepeatMode.one;
      final d = q.next();
      expect(d.action, QueueAction.play);
      expect(d.song!.id, 3);
    });

    test('manual Next on the last song with Repeat Off stops', () {
      final q = build(3, start: 2);
      expect(q.next().action, QueueAction.stop);
    });
  });

  group('Rule 4 - shuffle', () {
    test('keeps the current song and moves it to the front', () {
      final q = build(6, start: 2, random: _ZeroRandom());
      q.setShuffle(true);
      expect(q.current!.id, 3);
      expect(q.currentIndex, 0);
      expect(q.songs.first.id, 3);
    });

    test('randomizes the remaining songs (same set, different order)', () {
      final q = build(6, start: 2, random: _ZeroRandom());
      q.setShuffle(true);
      final rest = ids(q.upcoming);
      expect(rest.toSet(), {1, 2, 4, 5, 6});
      expect(rest, isNot(orderedEquals([1, 2, 4, 5, 6])));
    });

    test('plays every song exactly once before stopping', () {
      final q = build(6, start: 2, random: Random(3));
      q.setShuffle(true);
      final played = <int>[q.current!.id];
      while (true) {
        final d = q.next();
        if (d.action != QueueAction.play) break;
        played.add(d.song!.id);
      }
      expect(played.length, 6);
      expect(played.toSet().length, 6);
      expect(played.first, 3);
    });

    test('shuffle off restores the original order and keeps the song', () {
      final q = build(6, start: 2, random: Random(5));
      q.setShuffle(true);
      q.next();
      q.next();
      final playing = q.current!.id;
      q.setShuffle(false);
      expect(ids(q.songs), [1, 2, 3, 4, 5, 6]);
      expect(q.current!.id, playing);
      expect(q.currentIndex, playing - 1);
    });

    test('setQueue while shuffle is on keeps the tapped song first', () {
      final q = PlaybackQueue(random: _ZeroRandom())..setShuffle(true);
      q.setQueue([s(1), s(2), s(3), s(4)], 2);
      expect(q.current!.id, 3);
      expect(q.songs.first.id, 3);
      expect(ids(q.songs).toSet(), {1, 2, 3, 4});
    });
  });

  group('Rule 5 - removing songs', () {
    test('removing the current song moves to the next song', () {
      final q = build(3, start: 1);
      final d = q.removeAt(1);
      expect(d.action, QueueAction.play);
      expect(d.song!.id, 3);
      expect(q.currentIndex, 1);
      expect(ids(q.songs), [1, 3]);
    });

    test('removing the final current song stops playback', () {
      final q = build(3, start: 2);
      final d = q.removeAt(2);
      expect(d.action, QueueAction.stop);
      expect(ids(q.songs), [1, 2]);
    });

    test('removing the only song empties the queue and stops', () {
      final q = build(1);
      final d = q.removeAt(0);
      expect(d.action, QueueAction.stop);
      expect(q.isEmpty, isTrue);
      expect(q.current, isNull);
    });

    test('removing a song before the current one shifts the index', () {
      final q = build(5, start: 3);
      final d = q.removeAt(0);
      expect(d.action, QueueAction.none);
      expect(q.current!.id, 4);
      expect(q.currentIndex, 2);
    });

    test('removing a song after the current one keeps the index', () {
      final q = build(5, start: 1);
      q.removeAt(3);
      expect(q.current!.id, 2);
      expect(q.currentIndex, 1);
      expect(ids(q.songs), [1, 2, 3, 5]);
    });

    test('removing current skips following songs without a preview', () {
      final q = PlaybackQueue()
        ..setQueue([s(1), s(2, preview: false), s(3)], 0);
      final d = q.removeAt(0);
      expect(d.action, QueueAction.play);
      expect(d.song!.id, 3);
    });

    test('removing the last current song in Repeat All wraps', () {
      final q = build(3, start: 2)..repeatMode = RepeatMode.all;
      final d = q.removeAt(2);
      expect(d.action, QueueAction.play);
      expect(d.song!.id, 1);
    });
  });

  group('Rule 6 - missing previews', () {
    test('next skips songs without a preview', () {
      final q = PlaybackQueue()
        ..setQueue([s(1), s(2, preview: false), s(3)], 0);
      final d = q.next();
      expect(d.action, QueueAction.play);
      expect(d.song!.id, 3);
    });

    test('auto-advance skips songs without a preview', () {
      final q = PlaybackQueue()
        ..setQueue([s(1), s(2, preview: false), s(3)], 0);
      final d = q.onCompleted();
      expect(d.song!.id, 3);
    });

    test('stops when only unplayable songs remain', () {
      final q = PlaybackQueue()
        ..setQueue([s(1), s(2, preview: false), s(3, preview: false)], 0);
      expect(q.next().action, QueueAction.stop);
    });

    test('Repeat All wrap skips unplayable songs at the start', () {
      final q = PlaybackQueue()
        ..setQueue([s(1, preview: false), s(2), s(3)], 2)
        ..repeatMode = RepeatMode.all;
      final d = q.next();
      expect(d.song!.id, 2);
    });

    test('jumpTo ignores unplayable songs', () {
      final q = PlaybackQueue()..setQueue([s(1), s(2, preview: false)], 0);
      expect(q.jumpTo(1).action, QueueAction.none);
      expect(q.currentIndex, 0);
    });
  });

  group('Rule 7 - rapid interactions (pure queue level)', () {
    test('many rapid next calls always leave a consistent index', () {
      final q = build(10, start: 0);
      for (var i = 0; i < 6; i++) {
        q.next();
      }
      expect(q.currentIndex, 6);
      expect(q.current!.id, 7);
    });

    test('rapid setQueue calls leave only the latest list selected', () {
      final q = build(5);
      q.setQueue([s(1), s(2), s(3)], 1);
      q.setQueue([s(7), s(8)], 0);
      q.setQueue([s(1), s(2), s(3), s(4)], 3);
      expect(q.current!.id, 4);
      expect(ids(q.songs), [1, 2, 3, 4]);
    });
  });

  group('queue editing', () {
    test('reorder keeps pointing at the current song', () {
      final q = build(5, start: 1); // current = id 2
      q.reorder(3, 0); // move id 4 to the front
      expect(ids(q.songs), [4, 1, 2, 3, 5]);
      expect(q.current!.id, 2);
      expect(q.currentIndex, 2);
    });

    test('reorder moving down uses ReorderableListView semantics', () {
      final q = build(5, start: 1);
      q.reorder(0, 4); // drop id 1 before the last item
      expect(ids(q.songs), [2, 3, 4, 1, 5]);
      expect(q.current!.id, 2);
      expect(q.currentIndex, 0);
    });

    test('clearUpcoming keeps only played songs and the current one', () {
      final q = build(5, start: 2);
      q.clearUpcoming();
      expect(ids(q.songs), [1, 2, 3]);
      expect(q.upcoming, isEmpty);
      expect(ids(q.originalOrder), [1, 2, 3]);
      expect(q.current!.id, 3);
    });

    test('restore rebuilds a persisted queue without changing the song', () {
      final q = PlaybackQueue();
      q.restore(
        order: [s(3), s(1), s(2)],
        original: [s(1), s(2), s(3)],
        index: 0,
        shuffle: true,
      );
      expect(q.current!.id, 3);
      expect(q.shuffle, isTrue);
      q.setShuffle(false);
      expect(ids(q.songs), [1, 2, 3]);
      expect(q.current!.id, 3);
    });
  });
}
