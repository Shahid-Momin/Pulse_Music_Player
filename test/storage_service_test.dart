import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_music_player/logic/playback_queue.dart';
import 'package:pulse_music_player/models/song.dart';
import 'package:pulse_music_player/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Song s(int id) => Song(id: id, title: 'Song $id', artist: 'A', previewUrl: 'u$id');

Future<StorageService> make([Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  return StorageService(await SharedPreferences.getInstance());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('favourites', () {
    test('empty storage returns an empty list', () async {
      final storage = await make();
      expect(storage.loadFavourites(), isEmpty);
    });

    test('persist and reload', () async {
      final storage = await make();
      await storage.saveFavourites([s(1), s(2)]);
      expect(storage.loadFavourites().map((e) => e.id), [1, 2]);
    });

    test('corrupted JSON does not crash', () async {
      final storage = await make({StorageService.favouritesKey: '{not json'});
      expect(storage.loadFavourites(), isEmpty);
    });

    test('wrong JSON shape does not crash', () async {
      final storage = await make({StorageService.favouritesKey: '{"a":1}'});
      expect(storage.loadFavourites(), isEmpty);
    });
  });

  group('recent searches', () {
    test('adds to the front, de-duplicates case-insensitively', () {
      var list = <String>[];
      list = StorageService.addRecentTo(list, 'Adele');
      list = StorageService.addRecentTo(list, 'Drake');
      list = StorageService.addRecentTo(list, 'adele');
      expect(list, ['adele', 'Drake']);
    });

    test('keeps only the last 5', () {
      var list = <String>[];
      for (final t in ['a', 'b', 'c', 'd', 'e', 'f', 'g']) {
        list = StorageService.addRecentTo(list, t);
      }
      expect(list, ['g', 'f', 'e', 'd', 'c']);
    });

    test('ignores blank terms and trims', () {
      expect(StorageService.addRecentTo(['a'], '   '), ['a']);
      expect(StorageService.addRecentTo([], '  hi  '), ['hi']);
    });

    test('persist and reload', () async {
      final storage = await make();
      await storage.saveRecents(['x', 'y']);
      expect(storage.loadRecents(), ['x', 'y']);
    });

    test('corrupted value does not crash', () async {
      final storage = await make({StorageService.recentKey: 'not a list'});
      expect(storage.loadRecents(), isEmpty);
    });
  });

  group('queue + settings', () {
    test('queue round trip keeps order, original and index', () async {
      final storage = await make();
      await storage.saveQueue([s(3), s(1), s(2)], [s(1), s(2), s(3)], 0);
      final q = storage.loadQueue()!;
      expect(q.order.map((e) => e.id), [3, 1, 2]);
      expect(q.original.map((e) => e.id), [1, 2, 3]);
      expect(q.index, 0);
    });

    test('corrupted queue returns null', () async {
      final storage = await make({StorageService.queueKey: '###'});
      expect(storage.loadQueue(), isNull);
    });

    test('missing queue returns null', () async {
      final storage = await make();
      expect(storage.loadQueue(), isNull);
    });

    test('out-of-range index is repaired', () async {
      final storage = await make();
      await storage.saveQueue([s(1), s(2)], [s(1), s(2)], 99);
      expect(storage.loadQueue()!.index, 0);
    });

    test('shuffle and repeat persist', () async {
      final storage = await make();
      await storage.saveShuffle(true);
      await storage.saveRepeatMode(RepeatMode.one);
      expect(storage.loadShuffle(), isTrue);
      expect(storage.loadRepeatMode(), RepeatMode.one);
    });

    test('defaults when nothing stored', () async {
      final storage = await make();
      expect(storage.loadShuffle(), isFalse);
      expect(storage.loadRepeatMode(), RepeatMode.off);
    });
  });
}
