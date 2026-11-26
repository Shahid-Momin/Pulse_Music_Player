import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_music_player/core/utils/time_formatter.dart';
import 'package:pulse_music_player/models/song.dart';
import 'package:pulse_music_player/services/itunes_service.dart';

void main() {
  group('Song JSON', () {
    test('parses a full iTunes result', () {
      final song = Song.fromJson({
        'trackId': 123,
        'trackName': 'Hello',
        'artistName': 'Adele',
        'collectionName': '25',
        'artworkUrl100': 'https://x/100x100bb.jpg',
        'previewUrl': 'https://x/p.m4a',
        'trackTimeMillis': 295000,
      });
      expect(song.id, 123);
      expect(song.title, 'Hello');
      expect(song.artist, 'Adele');
      expect(song.album, '25');
      expect(song.hasPreview, isTrue);
      expect(song.durationMs, 295000);
      expect(song.artworkFor(600), 'https://x/600x600bb.jpg');
    });

    test('handles missing optional fields', () {
      final song = Song.fromJson({'trackId': 1, 'trackName': 'Only title'});
      expect(song.artist, 'Unknown artist');
      expect(song.album, '');
      expect(song.artworkUrl, isNull);
      expect(song.previewUrl, isNull);
      expect(song.hasPreview, isFalse);
      expect(song.durationMs, 0);
    });

    test('treats an empty previewUrl as missing', () {
      final song = Song.fromJson(
          {'trackId': 1, 'trackName': 'x', 'previewUrl': ''});
      expect(song.hasPreview, isFalse);
    });

    test('converts types safely (string id, double duration)', () {
      final song = Song.fromJson(
          {'trackId': '42', 'trackName': 'x', 'trackTimeMillis': 1000.0});
      expect(song.id, 42);
      expect(song.durationMs, 1000);
    });

    test('tryFromJson returns null when id or title is missing', () {
      expect(Song.tryFromJson({'trackName': 'x'}), isNull);
      expect(Song.tryFromJson({'trackId': 1}), isNull);
      expect(Song.tryFromJson('nope'), isNull);
      expect(Song.tryFromJson(null), isNull);
    });

    test('fromJson throws FormatException for invalid data', () {
      expect(() => Song.fromJson({}), throwsFormatException);
    });

    test('toJson/fromJson round trip', () {
      const original = Song(
        id: 9,
        title: 'T',
        artist: 'A',
        album: 'Al',
        artworkUrl: 'https://x/100x100bb.jpg',
        previewUrl: 'https://x/p.m4a',
        durationMs: 1234,
      );
      final copy = Song.fromJson(
          jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>);
      expect(copy, original);
      expect(copy.title, 'T');
      expect(copy.previewUrl, original.previewUrl);
      expect(copy.durationMs, 1234);
    });
  });

  group('ITunesService.parseSongs', () {
    test('decodes a raw String body (JavaScript content type case)', () {
      const body = '{"resultCount":2,"results":['
          '{"trackId":1,"trackName":"A","previewUrl":"https://x/1.m4a"},'
          '{"trackId":2,"trackName":"B"}]}';
      final songs = ITunesService.parseSongs(body);
      expect(songs.map((e) => e.id), [1, 2]);
      expect(songs[1].hasPreview, isFalse);
    });

    test('skips invalid entries and removes duplicates', () {
      const body = '{"results":['
          '{"trackId":1,"trackName":"A"},'
          '{"trackId":1,"trackName":"A again"},'
          '{"trackName":"no id"},'
          '"junk"]}';
      expect(ITunesService.parseSongs(body).length, 1);
    });

    test('empty results gives an empty list', () {
      expect(ITunesService.parseSongs('{"resultCount":0,"results":[]}'),
          isEmpty);
    });

    test('invalid JSON throws ItunesException', () {
      expect(
        () => ITunesService.parseSongs('<html>oops</html>'),
        throwsA(isA<ItunesException>()),
      );
    });
  });

  group('formatDuration', () {
    test('formats m:ss', () {
      expect(formatDuration(Duration.zero), '0:00');
      expect(formatDuration(const Duration(seconds: 7)), '0:07');
      expect(formatDuration(const Duration(seconds: 65)), '1:05');
      expect(formatDuration(const Duration(seconds: -4)), '0:00');
    });
  });
}
