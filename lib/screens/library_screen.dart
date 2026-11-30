import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/glass_theme.dart';
import '../widgets/album_art.dart';
import '../widgets/glass_surface.dart';
import '../widgets/song_actions.dart';
import 'player_screen.dart';
import 'screen_scaffold.dart';
import 'widgets/empty_state.dart';
import 'widgets/song_tile.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final LibraryService lib = context.watch<LibraryService>();
    final PlayerService player = context.watch<PlayerService>();

    return ScreenScaffold(
      title: 'Lumina',
      subtitle: lib.status == LibraryStatus.ready
          ? '${lib.songs.length} songs \u00b7 ${formatTotal(lib.totalDuration)}'
          : 'Your offline collection',
      actions: <Widget>[
        _RoundAction(
          icon: Icons.refresh_rounded,
          onTap: lib.status == LibraryStatus.scanning ? null : lib.scan,
          spinning: lib.status == LibraryStatus.scanning,
        ),
      ],
      child: _body(context, lib, player),
    );
  }

  Widget _body(BuildContext context, LibraryService lib, PlayerService player) {
    switch (lib.status) {
      case LibraryStatus.idle:
      case LibraryStatus.scanning:
        return _ScanningView(progress: lib.progress);
      case LibraryStatus.permissionDenied:
        return EmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Music access needed',
          message:
              'Lumina reads audio files stored on this device. Grant access to build your library.',
          actionLabel: 'Grant access',
          onAction: lib.scan,
        );
      case LibraryStatus.error:
        return EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Scan failed',
          message: lib.error ?? 'Something went wrong while reading your library.',
          actionLabel: 'Try again',
          onAction: lib.scan,
        );
      case LibraryStatus.ready:
        if (lib.songs.isEmpty) {
          return EmptyState(
            icon: Icons.music_off_rounded,
            title: 'No music found',
            message:
                'Copy some audio files to this device, then rescan to see them here.',
            actionLabel: 'Rescan',
            onAction: lib.scan,
          );
        }
        return _SongList(lib: lib, player: player);
    }
  }
}

class _SongList extends StatelessWidget {
  const _SongList({required this.lib, required this.player});

  final LibraryService lib;
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final List<Song> songs = lib.songs;
    final List<Song> recent = lib.recentlyAdded;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
            child: _HeroCard(
              song: recent.isNotEmpty ? recent.first : songs.first,
              onPlay: () => player.playQueue(songs, startIndex: 0),
              onShuffle: () {
                player.toggleShuffle();
                player.playQueue(songs, startIndex: 0);
              },
            ),
          ),
        ),
        if (recent.length > 1)
          SliverToBoxAdapter(
            child: _Shelf(
              title: 'Recently added',
              songs: recent.take(10).toList(),
              lib: lib,
              player: player,
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
            child: Row(
              children: <Widget>[
                const Text(
                  'All songs',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: GlassTheme.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                const Spacer(),
                Text(
                  '${songs.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: GlassTheme.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverList.builder(
          itemCount: songs.length,
          itemBuilder: (BuildContext context, int i) {
            final Song song = songs[i];
            return SongTile(
              song: song,
              index: i + 1,
              isCurrent: player.current?.key == song.key,
              isPlaying: player.current?.key == song.key && player.isPlaying,
              artworkLoader: lib.artworkFor,
              onLongPress: () => SongActions.show(context, song),
              onTap: () {
                player.playQueue(songs, startIndex: i);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const PlayerScreen()),
                );
              },
            );
          },
        ),
        SliverToBoxAdapter(
          child: SizedBox(height: bottomDockPadding(context)),
        ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.song,
    required this.onPlay,
    required this.onShuffle,
  });

  final Song song;
  final VoidCallback onPlay;
  final VoidCallback onShuffle;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      radius: GlassTheme.radiusXl,
      blur: GlassTheme.blurHeavy,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: <Widget>[
          AlbumArt(
            song: song,
            size: 92,
            radius: 20,
            showShadow: true,
            artworkLoader: context.read<LibraryService>().artworkFor,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text(
                  'PICK UP WHERE YOU LEFT',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: GlassTheme.textTertiary,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  song.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    letterSpacing: -0.3,
                    color: GlassTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  song.displayArtist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: GlassTheme.textTertiary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    _PillButton(
                      icon: Icons.play_arrow_rounded,
                      label: 'Play',
                      filled: true,
                      onTap: onPlay,
                    ),
                    const SizedBox(width: 8),
                    _PillButton(
                      icon: Icons.shuffle_rounded,
                      label: 'Shuffle',
                      onTap: onShuffle,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100),
          gradient: filled ? GlassTheme.accentGradient : null,
          color: filled ? null : Colors.white.withValues(alpha: 0.10),
          border: Border.all(
            color: Colors.white.withValues(alpha: filled ? 0.28 : 0.14),
            width: 0.9,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 15, color: Colors.white),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Shelf extends StatelessWidget {
  const _Shelf({
    required this.title,
    required this.songs,
    required this.lib,
    required this.player,
  });

  final String title;
  final List<Song> songs;
  final LibraryService lib;
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 10),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: GlassTheme.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
        ),
        SizedBox(
          height: 168,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            itemCount: songs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (BuildContext context, int i) {
              final Song s = songs[i];
              return GestureDetector(
                onTap: () {
                  player.playQueue(songs, startIndex: i);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const PlayerScreen()),
                  );
                },
                child: SizedBox(
                  width: 118,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      AlbumArt(
                        song: s,
                        size: 118,
                        radius: 18,
                        artworkLoader: lib.artworkFor,
                        showShadow: true,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: GlassTheme.textPrimary,
                        ),
                      ),
                      Text(
                        s.displayArtist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: GlassTheme.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ScanningView extends StatelessWidget {
  const _ScanningView({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(
            width: 54,
            height: 54,
            child: CircularProgressIndicator(
              value: progress > 0 && progress < 1 ? progress : null,
              strokeWidth: 2.4,
              color: GlassTheme.accentAlt,
              backgroundColor: Colors.white.withValues(alpha: 0.10),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Scanning your device\u2026',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: GlassTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Reading local audio files',
            style: TextStyle(fontSize: 12, color: GlassTheme.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.onTap,
    this.spinning = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final bool spinning;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        margin: const EdgeInsets.only(bottom: 2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.08),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: spinning
            ? const Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: GlassTheme.accentAlt,
                ),
              )
            : Icon(icon, size: 20, color: GlassTheme.textSecondary),
      ),
    );
  }
}
