import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/glass_theme.dart';
import '../widgets/album_art.dart';
import '../widgets/aurora_background.dart';
import '../widgets/glass_buttons.dart';
import '../widgets/glass_surface.dart';
import '../widgets/liquid_seek_bar.dart';
import '../widgets/song_actions.dart';
import 'screen_scaffold.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  bool _showQueue = false;
  bool _scrubbing = false;
  double _scrubValue = 0;

  @override
  Widget build(BuildContext context) {
    final PlayerService player = context.watch<PlayerService>();
    final LibraryService lib = context.read<LibraryService>();
    final Song? song = player.current;

    if (song == null) {
      return const Scaffold(
        backgroundColor: GlassTheme.ink,
        body: Center(
          child: Text(
            'Nothing playing',
            style: TextStyle(color: GlassTheme.textSecondary),
          ),
        ),
      );
    }

    final double bottom = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AuroraBackground(
        intensity: 1.25,
        child: Stack(
          children: <Widget>[
            SafeArea(
              bottom: false,
              child: Column(
                children: <Widget>[
                  _TopBar(
                    onClose: () => Navigator.of(context).maybePop(),
                    onQueue: () => setState(() => _showQueue = !_showQueue),
                    queueOpen: _showQueue,
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(26, 4, 26, 20 + bottom),
                      child: Column(
                        children: <Widget>[
                          const SizedBox(height: 6),
                          _ArtworkStage(song: song, lib: lib),
                          const SizedBox(height: 30),
                          _TitleBlock(song: song),
                          const SizedBox(height: 22),
                          _SeekBlock(
                            player: player,
                            scrubbing: _scrubbing,
                            scrubValue: _scrubValue,
                            onScrubStart: () => setState(() => _scrubbing = true),
                            onScrub: (double v) => setState(() => _scrubValue = v),
                            onScrubEnd: (double v) {
                              // Seek exactly once, on release — never during
                              // the drag, or the position stream fights the
                              // finger and the thumb jumps back.
                              player.seekToFraction(v);
                              setState(() => _scrubbing = false);
                            },
                          ),
                          const SizedBox(height: 14),
                          _TransportRow(player: player),
                          const SizedBox(height: 22),
                          _SecondaryRow(player: player, song: song),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _QueueSheet(
              visible: _showQueue,
              player: player,
              lib: lib,
              onClose: () => setState(() => _showQueue = false),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.onClose,
    required this.onQueue,
    required this.queueOpen,
  });

  final VoidCallback onClose;
  final VoidCallback onQueue;
  final bool queueOpen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
      child: Row(
        children: <Widget>[
          _GlassSquare(icon: Icons.keyboard_arrow_down_rounded, onTap: onClose),
          const Spacer(),
          Column(
            children: <Widget>[
              const Text(
                'NOW PLAYING',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.0,
                  color: GlassTheme.textTertiary,
                ),
              ),
              const SizedBox(height: 3),
              Container(
                width: 26,
                height: 2.5,
                decoration: BoxDecoration(
                  color: GlassTheme.accentAlt.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
          const Spacer(),
          _GlassSquare(
            icon: Icons.queue_music_rounded,
            onTap: onQueue,
            active: queueOpen,
          ),
        ],
      ),
    );
  }
}

class _GlassSquare extends StatelessWidget {
  const _GlassSquare({
    required this.icon,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: GlassTheme.normal,
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: active
              ? GlassTheme.accent.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.08),
          border: Border.all(
            color: active
                ? GlassTheme.accent.withValues(alpha: 0.45)
                : Colors.white.withValues(alpha: 0.12),
          ),
        ),
        child: Icon(icon, size: 21, color: GlassTheme.textPrimary),
      ),
    );
  }
}

class _ArtworkStage extends StatelessWidget {
  const _ArtworkStage({required this.song, required this.lib});

  final Song song;
  final LibraryService lib;

  @override
  Widget build(BuildContext context) {
    final double size = MediaQuery.of(context).size.width - 78;

    return TweenAnimationBuilder<double>(
      key: ValueKey<String>(song.key),
      tween: Tween<double>(begin: 0.90, end: 1.0),
      duration: GlassTheme.slow,
      curve: GlassTheme.easeOut,
      builder: (BuildContext context, double scale, Widget? child) {
        return Transform.scale(
          scale: scale,
          child: Opacity(
            opacity: ((scale - 0.90) / 0.10).clamp(0.0, 1.0),
            child: child,
          ),
        );
      },
      child: BreathingGlow(
        color: GlassTheme.accent,
        size: size,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.55),
                blurRadius: 50,
                offset: const Offset(0, 26),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: Stack(
              children: <Widget>[
                AlbumArt(
                  song: song,
                  size: size,
                  radius: 30,
                  artworkLoader: lib.artworkFor,
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: <Color>[
                            Colors.white.withValues(alpha: 0.16),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.18),
                          ],
                          stops: const <double>[0, 0.45, 1],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                          width: 1,
                        ),
                      ),
                    ),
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

class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.song});

  final Song song;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Text(
          song.title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.7,
            height: 1.2,
            color: GlassTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          song.displayArtist,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: GlassTheme.textSecondary,
            letterSpacing: 0.1,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 7,
          runSpacing: 7,
          children: <Widget>[
            GlassChip(label: song.displayAlbum, icon: Icons.album_outlined),
            if (song.year != null && song.year! > 0)
              GlassChip(
                label: '${song.year}',
                icon: Icons.calendar_today_outlined,
              ),
            GlassChip(
              label: _formatLabel(song.path),
              icon: Icons.high_quality_outlined,
              color: GlassTheme.accentAlt,
            ),
          ],
        ),
      ],
    );
  }

  String _formatLabel(String path) {
    final int dot = path.lastIndexOf('.');
    if (dot == -1) return 'AUDIO';
    return path.substring(dot + 1).toUpperCase();
  }
}

class _SeekBlock extends StatelessWidget {
  const _SeekBlock({
    required this.player,
    required this.scrubbing,
    required this.scrubValue,
    required this.onScrubStart,
    required this.onScrub,
    required this.onScrubEnd,
  });

  final PlayerService player;
  final bool scrubbing;
  final double scrubValue;
  final VoidCallback onScrubStart;
  final ValueChanged<double> onScrub;
  final ValueChanged<double> onScrubEnd;

  @override
  Widget build(BuildContext context) {
    final double value = scrubbing ? scrubValue : player.progress;
    final Duration total = player.duration;
    final Duration shown = scrubbing
        ? Duration(milliseconds: (total.inMilliseconds * scrubValue).round())
        : player.position;

    return Column(
      children: <Widget>[
        // The bar is always laid out, even before a duration is known: it
        // renders as an empty track rather than disappearing, so the player
        // never looks broken while a track is still loading.
        LiquidSeekBar(
          progress: value,
          height: 34,
          enabled: player.hasDuration,
          onScrubStart: onScrubStart,
          onScrub: onScrub,
          onScrubEnd: onScrubEnd,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                formatDuration(shown),
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: GlassTheme.textSecondary,
                  fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
              Text(
                player.hasDuration ? formatDuration(total) : '--:--',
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
      ],
    );
  }
}

class _TransportRow extends StatelessWidget {
  const _TransportRow({required this.player});

  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: <Widget>[
        GlassToggle(
          icon: Icons.shuffle_rounded,
          active: player.shuffle,
          onTap: player.toggleShuffle,
          size: 46,
        ),
        GlassIconButton(
          icon: Icons.skip_previous_rounded,
          onTap: player.previous,
          size: 54,
          iconSize: 28,
        ),
        _PlayButton(player: player),
        GlassIconButton(
          icon: Icons.skip_next_rounded,
          onTap: player.next,
          size: 54,
          iconSize: 28,
        ),
        GlassToggle(
          icon: player.repeat == RepeatMode.one
              ? Icons.repeat_one_rounded
              : Icons.repeat_rounded,
          active: player.repeat != RepeatMode.off,
          onTap: player.cycleRepeat,
          size: 46,
        ),
      ],
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.player});

  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: player.togglePlayPause,
      child: AnimatedContainer(
        duration: GlassTheme.normal,
        curve: GlassTheme.easeOut,
        width: 78,
        height: 78,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: GlassTheme.accentGradient,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: GlassTheme.accent.withValues(alpha: 0.55),
              blurRadius: 34,
              spreadRadius: -4,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: AnimatedSwitcher(
          duration: GlassTheme.fast,
          transitionBuilder: (Widget child, Animation<double> a) =>
              ScaleTransition(scale: a, child: child),
          child: player.isLoading
              ? const Padding(
                  key: ValueKey<String>('loading'),
                  padding: EdgeInsets.all(26),
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white,
                  ),
                )
              : Icon(
                  player.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  key: ValueKey<bool>(player.isPlaying),
                  size: 40,
                  color: Colors.white,
                ),
        ),
      ),
    );
  }
}

class _SecondaryRow extends StatelessWidget {
  const _SecondaryRow({required this.player, required this.song});

  final PlayerService player;
  final Song song;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      radius: GlassTheme.radiusMd,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: <Widget>[
          _Action(
            icon: Icons.favorite_border_rounded,
            label: 'Like',
            onTap: () => _toast(context, 'Added to favourites'),
          ),
          _Action(
            icon: Icons.playlist_add_rounded,
            label: 'Queue',
            onTap: () => _toast(context, 'Added to queue'),
          ),
          _Action(
            icon: Icons.info_outline_rounded,
            label: 'Info',
            onTap: () => _showInfo(context, song),
          ),
          _Action(
            icon: Icons.share_outlined,
            label: 'Share',
            onTap: () => SongActions.show(context, song),
          ),
        ],
      ),
    );
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: GlassTheme.inkSoft,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  void _showInfo(BuildContext context, Song song) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Padding(
          padding: const EdgeInsets.all(14),
          child: GlassSurface(
            radius: GlassTheme.radiusLg,
            blur: GlassTheme.blurHeavy,
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Track details',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: GlassTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                _InfoRow('Title', song.title),
                _InfoRow('Artist', song.displayArtist),
                _InfoRow('Album', song.displayAlbum),
                _InfoRow('Duration', formatDuration(song.duration)),
                if (song.year != null) _InfoRow('Year', '${song.year}'),
                if (song.size != null)
                  _InfoRow(
                    'Size',
                    '${(song.size! / 1048576).toStringAsFixed(1)} MB',
                  ),
                _InfoRow('Path', song.path, small: true),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, {this.small = false});

  final String label;
  final String value;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 74,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: GlassTheme.textTertiary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: small ? 10.5 : 12.5,
                color: GlassTheme.textSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 20, color: GlassTheme.textSecondary),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: GlassTheme.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueSheet extends StatelessWidget {
  const _QueueSheet({
    required this.visible,
    required this.player,
    required this.lib,
    required this.onClose,
  });

  final bool visible;
  final PlayerService player;
  final LibraryService lib;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final double bottom = MediaQuery.of(context).padding.bottom;

    return AnimatedPositioned(
      duration: GlassTheme.slow,
      curve: GlassTheme.easeOut,
      left: 0,
      right: 0,
      bottom: visible ? 0 : -MediaQuery.of(context).size.height,
      height: MediaQuery.of(context).size.height * 0.62,
      child: GestureDetector(
        onTap: onClose,
        child: Container(
          color: Colors.transparent,
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottom * 0.4),
            child: GlassSurface(
              radius: GlassTheme.radiusXl,
              blur: GlassTheme.blurHeavy,
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      const Text(
                        'Up next',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: GlassTheme.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${player.queue.length} tracks',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: GlassTheme.textTertiary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      itemCount: player.queue.length,
                      itemBuilder: (BuildContext context, int i) {
                        final Song s = player.queue[i];
                        final bool active = i == player.currentIndex;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () =>
                              player.playQueue(player.queue, startIndex: i),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: active
                                  ? GlassTheme.accent.withValues(alpha: 0.16)
                                  : Colors.transparent,
                            ),
                            child: Row(
                              children: <Widget>[
                                AlbumArt(
                                  song: s,
                                  size: 38,
                                  radius: 10,
                                  artworkLoader: lib.artworkFor,
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Text(
                                        s.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: active
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: active
                                              ? GlassTheme.accentAlt
                                              : GlassTheme.textPrimary,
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
                                Text(
                                  formatDuration(s.duration),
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
              ),
            ),
          ),
        ),
      ),
    );
  }
}
