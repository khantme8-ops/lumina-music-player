import 'dart:typed_data';

/// A single audio track discovered on the device.
///
/// Deliberately immutable and free of plugin types so the rest of the app
/// (UI, queue logic, persistence) never depends on `on_audio_query`.
class Song {
  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.path,
    required this.duration,
    this.albumId,
    this.trackNumber,
    this.year,
    this.size,
    this.dateAdded,
  });

  final int id;
  final String title;
  final String artist;
  final String album;
  final String path;
  final Duration duration;
  final int? albumId;
  final int? trackNumber;
  final int? year;
  final int? size;
  final int? dateAdded;

  /// Stable key used for favourites / playlists / persistence.
  String get key => '$id:$path';

  /// Returns a copy with selected fields replaced.
  ///
  /// Used when the user renames a track: the library keeps one immutable
  /// [Song] per file and swaps in a new instance rather than mutating state.
  Song copyWith({
    String? title,
    String? artist,
    String? album,
    Duration? duration,
  }) {
    return Song(
      id: id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      path: path,
      duration: duration ?? this.duration,
      albumId: albumId,
      trackNumber: trackNumber,
      year: year,
      size: size,
      dateAdded: dateAdded,
    );
  }

  String get displayArtist =>
      artist.trim().isEmpty || artist == '<unknown>' ? 'Unknown artist' : artist;

  String get displayAlbum =>
      album.trim().isEmpty || album == '<unknown>' ? 'Unknown album' : album;

  /// First letter used for the alphabetical index rail.
  String get initial {
    final String t = title.trim();
    if (t.isEmpty) return '#';
    final String c = t.substring(0, 1).toUpperCase();
    return RegExp(r'[A-Z]').hasMatch(c) ? c : '#';
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'path': path,
        'duration': duration.inMilliseconds,
        'albumId': albumId,
        'trackNumber': trackNumber,
        'year': year,
        'size': size,
        'dateAdded': dateAdded,
      };

  static Song fromJson(Map<String, dynamic> json) => Song(
        id: (json['id'] as num?)?.toInt() ?? 0,
        title: json['title'] as String? ?? 'Unknown',
        artist: json['artist'] as String? ?? '',
        album: json['album'] as String? ?? '',
        path: json['path'] as String? ?? '',
        duration: Duration(milliseconds: (json['duration'] as num?)?.toInt() ?? 0),
        albumId: (json['albumId'] as num?)?.toInt(),
        trackNumber: (json['trackNumber'] as num?)?.toInt(),
        year: (json['year'] as num?)?.toInt(),
        size: (json['size'] as num?)?.toInt(),
        dateAdded: (json['dateAdded'] as num?)?.toInt(),
      );

  @override
  bool operator ==(Object other) => other is Song && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// An album grouping derived from the song list.
class Album {
  Album({
    required this.name,
    required this.artist,
    required this.songs,
    this.albumId,
  });

  final String name;
  final String artist;
  final List<Song> songs;
  final int? albumId;

  Duration get duration =>
      songs.fold(Duration.zero, (Duration sum, Song s) => sum + s.duration);

  String get key => '$albumId:$name:$artist';
}

/// Cached artwork bytes keyed by album id, so scrolling never re-decodes.
class ArtworkCache {
  ArtworkCache._();
  static final Map<String, Uint8List?> _cache = <String, Uint8List?>{};

  static Uint8List? get(String key) => _cache[key];
  static bool contains(String key) => _cache.containsKey(key);
  static void put(String key, Uint8List? bytes) => _cache[key] = bytes;
  static void clear() => _cache.clear();

  /// Drops one entry, e.g. after the underlying file was deleted.
  static void remove(String key) => _cache.remove(key);
}
