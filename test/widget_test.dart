// Unit tests for Lumina.
//
// The app's real behaviour depends on device media and platform channels
// (on_audio_query, just_audio), which are not available in the test VM. These
// tests therefore cover the pure Dart layer: the Song model, duration
// formatting and the design tokens.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lumina/models/song.dart';
import 'package:lumina/screens/screen_scaffold.dart';
import 'package:lumina/theme/glass_theme.dart';

void main() {
  group('Song model', () {
    const Song song = Song(
      id: 1,
      title: '  Midnight Drive  ',
      artist: '<unknown>',
      album: '',
      path: '/storage/emulated/0/Music/track.mp3',
      duration: Duration(minutes: 3, seconds: 42),
    );

    test('falls back for unknown artist and album', () {
      expect(song.displayArtist, 'Unknown artist');
      expect(song.displayAlbum, 'Unknown album');
    });

    test('builds a stable key from id and path', () {
      expect(song.key, '1:/storage/emulated/0/Music/track.mp3');
    });

    test('derives an alphabetical initial', () {
      expect(song.initial, 'M');
    });

    test('round-trips through JSON', () {
      final Song copy = Song.fromJson(song.toJson());
      expect(copy.title, song.title);
      expect(copy.path, song.path);
      expect(copy.duration, song.duration);
      expect(copy, song);
    });
  });

  group('formatDuration', () {
    test('formats minutes and seconds', () {
      expect(formatDuration(const Duration(seconds: 5)), '0:05');
      expect(formatDuration(const Duration(minutes: 3, seconds: 42)), '3:42');
    });

    test('includes hours when needed', () {
      expect(
        formatDuration(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '1:02:03',
      );
    });
  });

  group('formatTotal', () {
    test('formats a library total', () {
      expect(formatTotal(const Duration(minutes: 45)), '45m');
      expect(formatTotal(const Duration(hours: 2, minutes: 5)), '2h 5m');
    });
  });

  group('GlassTheme', () {
    test('exposes a dark Material 3 theme', () {
      final ThemeData theme = GlassTheme.themeData();
      expect(theme.brightness, Brightness.dark);
      expect(theme.useMaterial3, isTrue);
      expect(theme.scaffoldBackgroundColor, GlassTheme.ink);
    });

    test('accent gradient has two stops', () {
      expect(GlassTheme.accentGradient.colors.length, 2);
    });
  });
}
