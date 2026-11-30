import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';

import '../models/song.dart';
import 'artwork_reader.dart';

enum RepeatMode { off, all, one }

/// Owns the audio engine and the play queue.
///
/// The UI never touches `just_audio` directly: it observes this controller,
/// which keeps playback state, queue and shuffle/repeat in one place.
class PlayerService extends ChangeNotifier {
  PlayerService() {
    _player.playerStateStream.listen((PlayerState state) {
      _playing = state.playing;
      if (state.processingState == ProcessingState.completed) {
        _onTrackCompleted();
      }
      notifyListeners();
    });

    _player.positionStream.listen((Duration p) {
      _position = p;
      notifyListeners();
    });

    _player.durationStream.listen((Duration? d) {
      if (d != null) {
        _duration = d;
        notifyListeners();
      }
    });

    _player.currentIndexStream.listen((int? index) {
      if (index != null && index >= 0 && index < _queue.length) {
        _currentIndex = index;
        notifyListeners();
      }
    });
  }

  final AudioPlayer _player = AudioPlayer();

  List<Song> _queue = <Song>[];
  List<Song> get queue => List<Song>.unmodifiable(_queue);

  int _currentIndex = -1;
  int get currentIndex => _currentIndex;

  Song? get current => (_currentIndex >= 0 && _currentIndex < _queue.length)
      ? _queue[_currentIndex]
      : null;

  bool _playing = false;
  bool get isPlaying => _playing;

  Duration _position = Duration.zero;
  Duration get position => _position;

  Duration _duration = Duration.zero;
  Duration get duration => _duration;

  double get progress {
    if (_duration.inMilliseconds <= 0) return 0;
    return (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0);
  }

  /// True once a real duration is known, i.e. the seek bar can be used.
  bool get hasDuration => _duration.inMilliseconds > 0;

  bool _shuffle = false;
  bool get shuffle => _shuffle;

  RepeatMode _repeat = RepeatMode.off;
  RepeatMode get repeat => _repeat;

  bool _loading = false;
  bool get isLoading => _loading;

  String? _error;
  String? get error => _error;

  Stream<Duration> get positionStream => _player.positionStream;

  // ---------------------------------------------------------------------------
  // Queue management
  // ---------------------------------------------------------------------------
  Future<void> playQueue(List<Song> songs, {int startIndex = 0}) async {
    if (songs.isEmpty) return;
    _queue = List<Song>.of(songs);
    _currentIndex = startIndex.clamp(0, _queue.length - 1);
    notifyListeners();
    await _loadCurrent(autoPlay: true);
  }

  Future<void> playSong(Song song, {List<Song>? context}) async {
    final List<Song> list = context ?? <Song>[song];
    final int index = list.indexWhere((Song s) => s.key == song.key);
    await playQueue(list, startIndex: index < 0 ? 0 : index);
  }

  Future<void> _loadCurrent({required bool autoPlay}) async {
    final Song? song = current;
    if (song == null) return;

    _loading = true;
    _error = null;
    _position = Duration.zero;
    _duration = song.duration;
    notifyListeners();

    try {
      final Uri? artUri = await _artUriFor(song);

      await _player.setAudioSource(
        AudioSource.uri(
          Uri.file(song.path),
          tag: MediaItem(
            id: song.key,
            title: song.title,
            artist: song.displayArtist,
            album: song.displayAlbum,
            artUri: artUri,
          ),
        ),
      );

      // The media store sometimes reports 0 for a track's duration. The
      // decoder always knows the truth, so prefer it whenever it is available
      // — without this the seek bar has nothing to scale against and stays
      // invisible.
      final Duration? decoded = _player.duration;
      if (decoded != null && decoded.inMilliseconds > 0) {
        _duration = decoded;
      }

      if (autoPlay) await _player.play();
    } catch (e) {
      _error = 'Could not play "${song.title}"';
      _playing = false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Writes the track's embedded cover to a cache file so the media session
  /// (lock screen / notification) can show it. Returns `null` when the track
  /// has no artwork, in which case the system draws its own placeholder.
  Future<Uri?> _artUriFor(Song song) async {
    try {
      final Uint8List? bytes = await ArtworkReader.read(song.path);
      if (bytes == null || bytes.isEmpty) return null;

      final Directory dir = await getTemporaryDirectory();
      final String name = 'lumina_art_${song.id}_${bytes.length}.img';
      final File file = File('${dir.path}/$name');
      if (!await file.exists()) {
        await file.writeAsBytes(bytes, flush: true);
      }
      return Uri.file(file.path);
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Transport
  // ---------------------------------------------------------------------------
  Future<void> togglePlayPause() async {
    if (current == null) return;
    if (_player.playing) {
      await _player.pause();
    } else {
      if (_player.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero);
      }
      await _player.play();
    }
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;
    if (_repeat == RepeatMode.one) {
      await _player.seek(Duration.zero);
      await _player.play();
      return;
    }
    int nextIndex = _currentIndex + 1;
    if (nextIndex >= _queue.length) {
      if (_repeat == RepeatMode.all) {
        nextIndex = 0;
      } else {
        await _player.pause();
        await _player.seek(Duration.zero);
        return;
      }
    }
    _currentIndex = nextIndex;
    await _loadCurrent(autoPlay: true);
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;
    // Standard behaviour: restart the track if we are past 3 seconds.
    if (_position.inSeconds > 3) {
      await _player.seek(Duration.zero);
      return;
    }
    int prevIndex = _currentIndex - 1;
    if (prevIndex < 0) {
      prevIndex = _repeat == RepeatMode.all ? _queue.length - 1 : 0;
    }
    _currentIndex = prevIndex;
    await _loadCurrent(autoPlay: true);
  }

  Future<void> seek(Duration position) async {
    final Duration clamped = Duration(
      milliseconds: position.inMilliseconds.clamp(0, math.max(0, _duration.inMilliseconds)),
    );
    await _player.seek(clamped);
  }

  Future<void> seekToFraction(double fraction) async {
    if (_duration.inMilliseconds <= 0) return;
    await seek(Duration(milliseconds: (_duration.inMilliseconds * fraction).round()));
  }

  /// Replaces the queue entry for [song] after a rename, so the player and the
  /// mini player show the new title immediately.
  void replaceSong(Song updated) {
    final int index = _queue.indexWhere((Song s) => s.key == updated.key);
    if (index < 0) return;
    _queue[index] = updated;
    notifyListeners();
  }

  /// Drops a deleted track from the queue. If it was playing, playback stops
  /// and the next track (if any) is loaded instead of leaving a dead entry.
  Future<void> removeSong(Song song) async {
    final int index = _queue.indexWhere((Song s) => s.key == song.key);
    if (index < 0) return;

    final bool wasCurrent = index == _currentIndex;
    _queue.removeAt(index);

    if (_queue.isEmpty) {
      _currentIndex = -1;
      await _player.stop();
      _playing = false;
      _position = Duration.zero;
      _duration = Duration.zero;
      notifyListeners();
      return;
    }

    if (wasCurrent) {
      _currentIndex = index.clamp(0, _queue.length - 1);
      await _loadCurrent(autoPlay: _playing);
    } else if (index < _currentIndex) {
      _currentIndex -= 1;
    }
    notifyListeners();
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    if (_shuffle && _queue.length > 1) {
      final Song? active = current;
      final List<Song> rest = _queue.where((Song s) => s.key != active?.key).toList()
        ..shuffle(math.Random());
      _queue = <Song>[if (active != null) active, ...rest];
      _currentIndex = active != null ? 0 : -1;
    }
    notifyListeners();
  }

  void cycleRepeat() {
    _repeat = switch (_repeat) {
      RepeatMode.off => RepeatMode.all,
      RepeatMode.all => RepeatMode.one,
      RepeatMode.one => RepeatMode.off,
    };
    notifyListeners();
  }

  void _onTrackCompleted() {
    if (_repeat == RepeatMode.one) {
      _player.seek(Duration.zero);
      _player.play();
      return;
    }
    if (_currentIndex + 1 < _queue.length) {
      _currentIndex += 1;
      _loadCurrent(autoPlay: true);
    } else if (_repeat == RepeatMode.all && _queue.isNotEmpty) {
      _currentIndex = 0;
      _loadCurrent(autoPlay: true);
    } else {
      _playing = false;
      notifyListeners();
    }
  }

  Future<void> stop() async {
    await _player.stop();
    _playing = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}
