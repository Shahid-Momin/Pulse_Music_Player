import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_music_player/core/constants/app_constants.dart';
import 'package:pulse_music_player/models/song.dart';
import 'package:pulse_music_player/providers/search_provider.dart';
import 'package:pulse_music_player/services/itunes_service.dart';
import 'package:pulse_music_player/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Searcher whose responses are completed manually by the test.
class _FakeSearcher implements SongSearcher {
  final Map<String, Completer<List<Song>>> pending = {};
  final List<String> calls = [];

  @override
  Future<List<Song>> search(
    String term, {
    int limit = AppConstants.searchLimit,
    bool forceRefresh = false,
  }) {
    calls.add(term);
    return (pending[term] = Completer<List<Song>>()).future;
  }
}

Song s(int id) => Song(id: id, title: 'Song $id', artist: 'A', previewUrl: 'u$id');

Future<void> pump([int ms = 0]) =>
    Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeSearcher fake;
  late SearchProvider search;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService(await SharedPreferences.getInstance());
    fake = _FakeSearcher();
    search = SearchProvider(
      searcher: fake,
      storage: storage,
      debounce: const Duration(milliseconds: 20),
    );
  });

  tearDown(() => search.dispose());

  test('an older response never overwrites a newer one', () async {
    unawaited(search.searchNow('first'));
    unawaited(search.searchNow('second'));
    await pump();
    expect(fake.calls, ['first', 'second']);

    // The NEWER query answers first, then the older one arrives late.
    fake.pending['second']!.complete([s(2)]);
    await pump();
    fake.pending['first']!.complete([s(1)]);
    await pump();

    expect(search.results.map((e) => e.id), [2]);
    expect(search.status, SearchStatus.results);
  });

  test('a slow old response is ignored after the field is cleared', () async {
    unawaited(search.searchNow('abc'));
    await pump();
    search.onQueryChanged('   ');
    fake.pending['abc']!.complete([s(1)]);
    await pump();
    expect(search.status, SearchStatus.idle);
    expect(search.results, isEmpty);
  });

  test('blank or whitespace input never calls the API', () async {
    search.onQueryChanged('');
    search.onQueryChanged('   ');
    await pump(80);
    expect(fake.calls, isEmpty);
    expect(search.status, SearchStatus.idle);
  });

  test('typing is debounced: only the final term hits the API', () async {
    search.onQueryChanged('a');
    search.onQueryChanged('ab');
    search.onQueryChanged('abc');
    await pump(100);
    expect(fake.calls, ['abc']);
  });

  test('empty result list shows the empty state', () async {
    unawaited(search.searchNow('zzz'));
    await pump();
    fake.pending['zzz']!.complete([]);
    await pump();
    expect(search.status, SearchStatus.empty);
  });

  test('API errors show the error state and retry works', () async {
    unawaited(search.searchNow('boom'));
    await pump();
    fake.pending['boom']!.completeError(const ItunesException(
        ItunesErrorKind.rateLimited, 'Too many requests'));
    await pump();
    expect(search.status, SearchStatus.error);
    expect(search.errorMessage, 'Too many requests');

    unawaited(search.retry());
    await pump();
    expect(search.status, SearchStatus.loading);
    expect(fake.calls, ['boom', 'boom']);
  });

  test('recent searches: de-duplicated, limited to 5, removable', () async {
    for (final t in ['a', 'b', 'c', 'd', 'e', 'f']) {
      search.addRecent(t);
    }
    search.addRecent('C');
    expect(search.recents, ['C', 'f', 'e', 'd', 'b']);
    search.removeRecent('f');
    expect(search.recents, ['C', 'e', 'd', 'b']);
  });
}
