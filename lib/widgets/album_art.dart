import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/song.dart';
import '../theme/glass_theme.dart';

/// Album artwork with a graceful gradient fallback.
///
/// Artwork is loaded once per album and memoised in [ArtworkCache], so a long
/// list scrolls without re-decoding the same image.
class AlbumArt extends StatelessWidget {
  const AlbumArt({
    super.key,
    required this.song,
    this.size = 56,
    this.radius = 14,
    this.artworkLoader,
    this.showShadow = false,
  });

  final Song song;
  final double size;
  final double radius;
  final Future<Uint8List?> Function(Song song)? artworkLoader;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final Widget fallback = _FallbackArt(seed: song.key, size: size);

    Widget content = fallback;
    if (artworkLoader != null) {
      content = FutureBuilder<Uint8List?>(
        future: artworkLoader!(song),
        builder: (BuildContext context, AsyncSnapshot<Uint8List?> snap) {
          final Uint8List? bytes = snap.data;
          if (bytes == null || bytes.isEmpty) return fallback;
          return Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => fallback,
          );
        },
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: showShadow
            ? <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: content,
      ),
    );
  }
}

class _FallbackArt extends StatelessWidget {
  const _FallbackArt({required this.seed, required this.size});

  final String seed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final int h = seed.hashCode;
    final double hue = (h % 360).abs().toDouble();
    final Color c1 = HSLColor.fromAHSL(1, hue, 0.62, 0.55).toColor();
    final Color c2 = HSLColor.fromAHSL(1, (hue + 48) % 360, 0.70, 0.38).toColor();

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[c1, c2],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.graphic_eq_rounded,
          size: size * 0.38,
          color: Colors.white.withValues(alpha: 0.85),
        ),
      ),
    );
  }
}

/// A small glass pill used for metadata chips (format, bitrate, year…).
class GlassChip extends StatelessWidget {
  const GlassChip({
    super.key,
    required this.label,
    this.icon,
    this.color,
  });

  final String label;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: (color ?? Colors.white).withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 12, color: color ?? GlassTheme.textSecondary),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
              color: color ?? GlassTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
