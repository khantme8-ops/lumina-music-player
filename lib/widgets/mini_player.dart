import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../screens/player_screen.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/glass_theme.dart';
import 'album_art.dart';
import 'glass_surface.dart';
import 'liquid_seek_bar.dart';

/// The persistent mini player docked above the tab bar.
///
/// It slides up when a track is loaded and collapses away when nothing is
/// playing, so the library gets the full screen back.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final PlayerService player = context.watch<PlayerService>();
    final LibraryService library = context.read<LibraryService>();
    final Song? song = player.current;

    return AnimatedSlide(
      offset: song == null ? const Offset(0, 1.4) : Offset.zero,
      duration: GlassTheme.slow,
      curve: GlassTheme.easeOut,
      child: AnimatedOpacity(
        opacity: song == null ? 0 : 1,
        duration: GlassTheme.normal,
        child: song == null
            ? const SizedBox(height: 0)
            : Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                child: GlassSurface(
                  radius: GlassTheme.radiusMd,
                  blur: GlassTheme.blurHeavy,
                  padding: EdgeInsets.zero,
                  onTap: () => Navigator.of(context).push(
                    PageRouteBuilder<void>(
                      transitionDuration: GlassTheme.slow,
                      reverseTransitionDuration: GlassTheme.normal,
                      pageBuilder: (_, __, ___) => const PlayerScreen(),
                      transitionsBuilder: (_, Animation<double> a, __, Widget child) {
                        final Animation<double> curved =
                            CurvedAnimation(parent: a, curve: GlassTheme.easeOut);
                        return FadeTransition(
                          opacity: curved,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.12),
                              end: Offset.zero,
                            ).animate(curved),
                            child: child,
                          ),
                        );
                      },
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 10, 8, 8),
                        child: Row(
                          children: <Widget>[
                            AlbumArt(
                              song: song,
                              size: 44,
                              radius: 12,
                              artworkLoader: library.artworkFor,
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
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: GlassTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    song.displayArtist,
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
                            _MiniButton(
                              icon: player.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              onTap: player.togglePlayPause,
                              size: 40,
                            ),
                            _MiniButton(
                              icon: Icons.skip_next_rounded,
                              onTap: player.next,
                              size: 40,
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                        child: LiquidSeekBar(
                          progress: player.progress,
                          height: 18,
                          showThumb: false,
                          enabled: player.hasDuration,
                          onScrub: (_) {},
                          onScrubEnd: (double v) => player.seekToFraction(v),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({
    required this.icon,
    required this.onTap,
    required this.size,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(icon, size: 24, color: GlassTheme.textPrimary),
      ),
    );
  }
}
