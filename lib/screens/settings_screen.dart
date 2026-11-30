import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/glass_theme.dart';
import '../widgets/glass_surface.dart';
import 'screen_scaffold.dart';
import 'widgets/developer_connect.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final LibraryService lib = context.watch<LibraryService>();
    final PlayerService player = context.watch<PlayerService>();

    return ScreenScaffold(
      title: 'Settings',
      subtitle: 'Lumina 1.1.0',
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(18, 8, 18, bottomDockPadding(context)),
        children: <Widget>[
          _SectionLabel('LIBRARY'),
          GlassSurface(
            radius: GlassTheme.radiusMd,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: <Widget>[
                _Row(
                  icon: Icons.library_music_outlined,
                  title: 'Songs',
                  value: '${lib.songs.length}',
                ),
                _Divider(),
                _Row(
                  icon: Icons.album_outlined,
                  title: 'Albums',
                  value: '${lib.albums.length}',
                ),
                _Divider(),
                _Row(
                  icon: Icons.person_outline_rounded,
                  title: 'Artists',
                  value: '${lib.artists.length}',
                ),
                _Divider(),
                _Row(
                  icon: Icons.schedule_rounded,
                  title: 'Total duration',
                  value: formatTotal(lib.totalDuration),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _SectionLabel('PLAYBACK'),
          GlassSurface(
            radius: GlassTheme.radiusMd,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: <Widget>[
                _Row(
                  icon: Icons.shuffle_rounded,
                  title: 'Shuffle',
                  value: player.shuffle ? 'On' : 'Off',
                  onTap: player.toggleShuffle,
                ),
                _Divider(),
                _Row(
                  icon: Icons.repeat_rounded,
                  title: 'Repeat',
                  value: switch (player.repeat) {
                    RepeatMode.off => 'Off',
                    RepeatMode.all => 'All',
                    RepeatMode.one => 'One',
                  },
                  onTap: player.cycleRepeat,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _SectionLabel('LIBRARY ACTIONS'),
          GlassSurface(
            radius: GlassTheme.radiusMd,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: <Widget>[
                _Row(
                  icon: Icons.refresh_rounded,
                  title: 'Rescan device',
                  value: lib.status == LibraryStatus.scanning ? 'Scanning\u2026' : '',
                  onTap: lib.scan,
                ),
                _Divider(),
                _Row(
                  icon: Icons.delete_sweep_outlined,
                  title: 'Clear artwork cache',
                  value: '',
                  onTap: () {
                    ArtworkCache.clear();
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('Artwork cache cleared'),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: GlassTheme.inkSoft,
                        ),
                      );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _SectionLabel('DEVELOPER CONNECT'),
          const DeveloperConnect(),
          const SizedBox(height: 18),
          _SectionLabel('ABOUT'),
          GlassSurface(
            radius: GlassTheme.radiusMd,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(13),
                        gradient: GlassTheme.accentGradient,
                      ),
                      child: const Icon(
                        Icons.graphic_eq_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 13),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Lumina',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: GlassTheme.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Offline music player',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: GlassTheme.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Lumina plays audio files stored on your device. Nothing is '
                  'uploaded, streamed or tracked \u2014 your library never leaves '
                  'the phone.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.55,
                    color: GlassTheme.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 9, top: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.6,
          color: GlassTheme.textTertiary,
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 52),
      child: Divider(
        height: 1,
        thickness: 0.6,
        color: Colors.white.withValues(alpha: 0.07),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 19, color: GlassTheme.textSecondary),
            const SizedBox(width: 15),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: GlassTheme.textPrimary,
                ),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                color: GlassTheme.textTertiary,
              ),
            ),
            if (onTap != null) ...<Widget>[
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: GlassTheme.textTertiary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
