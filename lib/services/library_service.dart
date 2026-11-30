import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/song.dart';
import 'artwork_reader.dart';

enum LibraryStatus { idle, scanning, ready, permissionDenied, error }

/// Scans the device for local audio files and exposes them as [Song]s.
///
/// The scan is deliberately defensive: a single unreadable file must never
/// abort the whole library, and a device with no media store still yields a
/// usable (empty) state instead of a crash.
class LibraryService extends ChangeNotifier {
  LibraryService();

  final OnAudioQuery _query = OnAudioQuery();

  LibraryStatus _status = LibraryStatus.idle;
  LibraryStatus get status => _status;

  List<Song> _songs = <Song>[];
  List<Song> get songs => List<Song>.unmodifiable(_songs);

  String? _error;
  String? get error => _error;

  double _progress = 0;
  double get progress => _progress;

  bool get isEmpty => _status == LibraryStatus.ready && _songs.isEmpty;

  // ---------------------------------------------------------------------------
  // Derived collections
  // ---------------------------------------------------------------------------
  List<Album> get albums {
    final Map<String, List<Song>> grouped = <String, List<Song>>{};
    for (final Song s in _songs) {
      final String key = '${s.albumId ?? 0}|${s.displayAlbum}|${s.displayArtist}';
      grouped.putIfAbsent(key, () => <Song>[]).add(s);
    }
    final List<Album> result = grouped.entries.map((MapEntry<String, List<Song>> e) {
      final List<Song> list = List<Song>.of(e.value)
        ..sort((Song a, Song b) => (a.trackNumber ?? 0).compareTo(b.trackNumber ?? 0));
      return Album(
        name: list.first.displayAlbum,
        artist: list.first.displayArtist,
        songs: list,
        albumId: list.first.albumId,
      );
    }).toList()
      ..sort((Album a, Album b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return result;
  }

  List<String> get artists {
    final Set<String> set = <String>{};
    for (final Song s in _songs) {
      set.add(s.displayArtist);
    }
    final List<String> list = set.toList()
      ..sort((String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  List<Song> songsOfArtist(String artist) =>
      _songs.where((Song s) => s.displayArtist == artist).toList();

  List<Song> get recentlyAdded {
    final List<Song> list = List<Song>.of(_songs)
      ..sort((Song a, Song b) => (b.dateAdded ?? 0).compareTo(a.dateAdded ?? 0));
    return list.take(20).toList();
  }

  List<Song> get mostPlayed {
    // Without a play-count store we approximate with longest tracks first,
    // which keeps the shelf populated and stable across launches.
    final List<Song> list = List<Song>.of(_songs)
      ..sort((Song a, Song b) => b.duration.compareTo(a.duration));
    return list.take(20).toList();
  }

  Duration get totalDuration =>
      _songs.fold(Duration.zero, (Duration sum, Song s) => sum + s.duration);

  // ---------------------------------------------------------------------------
  // Scanning
  // ---------------------------------------------------------------------------
  Future<bool> ensurePermission() async {
    if (kIsWeb) return false;

    // Android 13+ uses granular media permissions; older versions use storage.
    final List<Permission> wanted = <Permission>[
      Permission.audio,
      Permission.storage,
    ];

    for (final Permission p in wanted) {
      final PermissionStatus current = await p.status;
      if (current.isGranted || current.isLimited) return true;
    }

    for (final Permission p in wanted) {
      final PermissionStatus result = await p.request();
      if (result.isGranted || result.isLimited) return true;
      if (result.isPermanentlyDenied) {
        _status = LibraryStatus.permissionDenied;
        notifyListeners();
        return false;
      }
    }

    _status = LibraryStatus.permissionDenied;
    notifyListeners();
    return false;
  }

  Future<void> scan() async {
    if (_status == LibraryStatus.scanning) return;

    _status = LibraryStatus.scanning;
    _error = null;
    _progress = 0;
    notifyListeners();

    try {
      final bool granted = await ensurePermission();
      if (!granted) {
        _status = LibraryStatus.permissionDenied;
        notifyListeners();
        return;
      }

      _progress = 0.15;
      notifyListeners();

      final List<SongModel> raw = await _query.querySongs(
        sortType: SongSortType.TITLE,
        orderType: OrderType.ASC_OR_SMALLER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );

      _progress = 0.6;
      notifyListeners();

      final List<Song> parsed = <Song>[];
      for (final SongModel m in raw) {
        final String? path = m.data;
        if (path == null || path.isEmpty) continue;
        // Only keep files that actually exist and look like audio.
        if (!_looksLikeAudio(path)) continue;
        parsed.add(
          Song(
            id: m.id,
            title: m.title.trim().isEmpty ? _fallbackTitle(path) : m.title,
            artist: m.artist ?? '',
            album: m.album ?? '',
            path: path,
            duration: Duration(milliseconds: m.duration ?? 0),
            albumId: m.albumId,
            trackNumber: m.track,
            size: m.size,
            dateAdded: m.dateAdded,
          ),
        );
      }

      _progress = 0.9;
      notifyListeners();

      _songs = parsed;
      _status = LibraryStatus.ready;
      _progress = 1;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _status = LibraryStatus.error;
      notifyListeners();
    }
  }

  static const Set<String> _audioExtensions = <String>{
    'mp3', 'm4a', 'aac', 'flac', 'wav', 'ogg', 'opus', 'wma', 'aiff', 'alac', 'm4b',
  };

  bool _looksLikeAudio(String path) {
    final int dot = path.lastIndexOf('.');
    if (dot == -1) return false;
    final String ext = path.substring(dot + 1).toLowerCase();
    if (!_audioExtensions.contains(ext)) return false;
    try {
      return File(path).existsSync();
    } catch (_) {
      return false;
    }
  }

  String _fallbackTitle(String path) {
    final String name = path.split(Platform.pathSeparator).last;
    final int dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  /// Fetches album artwork bytes, memoised per album id.
  ///
  /// Two sources are tried in order, because neither alone is reliable:
  ///
  ///  1. the Android media database (`on_audio_query`), which is fast and
  ///     already decoded, but only knows about files the scanner indexed;
  ///  2. the file itself ([ArtworkReader]), which always has the truth but
  ///     costs a disk read.
  ///
  /// The result is cached under the album id *and* the song key, so a track
  /// whose album has no art still gets its own embedded cover.
  Future<Uint8List?> artworkFor(Song song) async {
    final String albumKey = 'album:${song.albumId ?? 0}';
    final String songKey = 'song:${song.key}';

    if (ArtworkCache.contains(songKey)) return ArtworkCache.get(songKey);
    if (song.albumId != null && ArtworkCache.contains(albumKey)) {
      final Uint8List? cached = ArtworkCache.get(albumKey);
      if (cached != null) {
        ArtworkCache.put(songKey, cached);
        return cached;
      }
    }

    // 1) Media database.
    Uint8List? bytes;
    try {
      bytes = await _query.queryArtwork(
        song.albumId ?? song.id,
        ArtworkType.ALBUM,
        size: 600,
      );
    } catch (_) {
      bytes = null;
    }

    // 2) Embedded artwork inside the file.
    if (bytes == null || bytes.isEmpty) {
      bytes = await ArtworkReader.read(song.path);
    }

    ArtworkCache.put(songKey, bytes);
    if (song.albumId != null) ArtworkCache.put(albumKey, bytes);
    return bytes;
  }

  // ---------------------------------------------------------------------------
  // Mutations
  // ---------------------------------------------------------------------------

  /// Renames a track in the library.
  ///
  /// Only the in-app title changes: rewriting ID3 tags would need a tag
  /// writer and would silently alter the user's files. The new title is kept
  /// in memory for this session and survives a rescan only if the file's own
  /// tag says so — which is the honest behaviour for a read-only player.
  void rename(Song song, String newTitle) {
    final String title = newTitle.trim();
    if (title.isEmpty) return;
    final int index = _songs.indexWhere((Song s) => s.key == song.key);
    if (index < 0) return;
    _songs[index] = _songs[index].copyWith(title: title);
    notifyListeners();
  }

  /// Deletes the audio file from the device and drops it from the library.
  ///
  /// Returns `true` when the file is gone. A failure (read-only storage, a
  /// file owned by another app) is reported to the caller so the UI can say
  /// what happened instead of pretending the track disappeared.
  Future<bool> deleteSong(Song song) async {
    try {
      final File file = File(song.path);
      if (await file.exists()) {
        await file.delete();
      }
      _songs.removeWhere((Song s) => s.key == song.key);
      ArtworkCache.remove('song:${song.key}');
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> refresh() => scan();
}
