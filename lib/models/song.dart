/// Plain-Dart song model. Serialises with the same keys as the iTunes API so
/// one parser handles both network and stored data.
class Song {
  const Song({
    required this.id,
    required this.title,
    required this.artist,
    this.album = '',
    this.artworkUrl,
    this.previewUrl,
    this.durationMs = 0,
  });

  final int id;
  final String title;
  final String artist;
  final String album;
  final String? artworkUrl;
  final String? previewUrl;
  final int durationMs;

  bool get hasPreview => previewUrl != null && previewUrl!.isNotEmpty;

  /// iTunes artwork URLs contain `100x100`; swap in a larger size.
  String? artworkFor(int px) =>
      artworkUrl?.replaceFirst('100x100', '${px}x$px');

  static int? _asInt(Object? v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }

  static String? _asString(Object? v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  /// Returns null when the minimum fields (id + title) are missing.
  static Song? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = _asInt(json['trackId']);
    final title = _asString(json['trackName']);
    if (id == null || title == null) return null;
    return Song(
      id: id,
      title: title,
      artist: _asString(json['artistName']) ?? 'Unknown artist',
      album: _asString(json['collectionName']) ?? '',
      artworkUrl: _asString(json['artworkUrl100']),
      previewUrl: _asString(json['previewUrl']),
      durationMs: _asInt(json['trackTimeMillis']) ?? 0,
    );
  }

  factory Song.fromJson(Map<String, dynamic> json) {
    final song = tryFromJson(json);
    if (song == null) {
      throw const FormatException('Song JSON is missing trackId or trackName');
    }
    return song;
  }

  Map<String, dynamic> toJson() => {
        'trackId': id,
        'trackName': title,
        'artistName': artist,
        'collectionName': album,
        'artworkUrl100': artworkUrl,
        'previewUrl': previewUrl,
        'trackTimeMillis': durationMs,
      };

  @override
  bool operator ==(Object other) => other is Song && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Song($id, $title)';
}
