import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../models/song.dart';
import '../../theme/glass_theme.dart';
import '../screen_scaffold.dart';
import '../../widgets/album_art.dart';

/// A single row in the song list.
///
/// The active row gets a glass highlight and an animated equaliser, so the
/// currently playing track is obvious at a glance while scrolling.
class SongTile extends StatelessWidget {
  const SongTile({
    super.key,
    required this.song,
    required this.index,
    required this.isCurrent,
    required this.isPlaying,
    required this.onTap,
    this.onLongPress,
    this.artworkLoader,
    this.trailing,
  });

  final Song song;
  final int index;
  final bool isCurrent;
  final bool isPlaying;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Future<Uint8List?> Function(Song song)? artworkLoader;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: AnimatedContainer(
          duration: GlassTheme.normal,
          curve: GlassTheme.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(GlassTheme.radiusSm),
            color: isCurrent
                ? GlassTheme.accent.withValues(alpha: 0.14)
                : Colors.transparent,
            border: Border.all(
              color: isCurrent
                  ? GlassTheme.accent.withValues(alpha: 0.30)
                  : Colors.transparent,
              width: 0.9,
            ),
          ),
          child: Row(
            children: <Widget>[
              SizedBox(
                width: 22,
                child: isCurrent
                    ? _Equalizer(active: isPlaying)
                    : Text(
                        '$index',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: GlassTheme.textTertiary,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
              AlbumArt(
                song: song,
                size: 46,
                radius: 12,
                artworkLoader: artworkLoader,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                        color: isCurrent
                            ? GlassTheme.textPrimary
                            : GlassTheme.textPrimary.withValues(alpha: 0.92),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${song.displayArtist} \u00b7 ${song.displayAlbum}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: GlassTheme.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (trailing != null)
                trailing!
              else
                Text(
                  formatDuration(song.duration),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: GlassTheme.textTertiary,
                    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Three bars that bounce while audio is playing.
class _Equalizer extends StatefulWidget {
  const _Equalizer({required this.active});

  final bool active;

  @override
  State<_Equalizer> createState() => _EqualizerState();
}

class _EqualizerState extends State<_Equalizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _c.repeat();
  }

  @override
  void didUpdateWidget(_Equalizer old) {
    super.didUpdateWidget(old);
    if (widget.active && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.active && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (BuildContext context, Widget? _) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List<Widget>.generate(3, (int i) {
            final double phase = _c.value * 2 * 3.14159 + i * 1.1;
            final double h = widget.active
                ? 4 + 8 * (0.5 + 0.5 * (phase).remainder(3.14159) / 3.14159)
                : 4.0;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 90),
                width: 2.4,
                height: h,
                decoration: BoxDecoration(
                  color: GlassTheme.accentAlt,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
