import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/glass_theme.dart';
import '../widgets/album_art.dart';
import '../widgets/aurora_background.dart';
import '../widgets/glass_buttons.dart';
import '../widgets/song_actions.dart';
import 'player_screen.dart';
import 'screen_scaffold.dart';
import 'widgets/song_tile.dart';

class AlbumDetailScreen extends StatelessWidget {
  const AlbumDetailScreen({super.key, required this.album});

  final Album album;

  @override
  Widget build(BuildContext context) {
    final LibraryService lib = context.read<LibraryService>();
    final PlayerService player = context.watch<PlayerService>();
    final double top = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AuroraBackground(
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: <Widget>[
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(14, top > 0 ? 4 : 14, 14, 0),
                  child: Row(
                    children: <Widget>[
                      GlassIconButton(
                        icon: Icons.keyboard_arrow_down_rounded,
                        size: 42,
                        iconSize: 22,
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                      const Spacer(),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                  child: Column(
                    children: <Widget>[
                      AlbumArt(
                        song: album.songs.first,
                        size: 200,
                        radius: 26,
                        artworkLoader: lib.artworkFor,
                        showShadow: true,
                      ),
                      const SizedBox(height: 22),
                      Text(
                        album.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.7,
                          height: 1.2,
                          color: GlassTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        album.artist,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: GlassTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${album.songs.length} songs \u00b7 ${formatTotal(album.duration)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: GlassTheme.textTertiary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          GlassIconButton(
                            icon: Icons.play_arrow_rounded,
                            filled: true,
                            size: 58,
                            iconSize: 30,
                            onTap: () {
                              player.playQueue(album.songs, startIndex: 0);
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const PlayerScreen(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 14),
                          GlassIconButton(
                            icon: Icons.shuffle_rounded,
                            size: 50,
                            iconSize: 22,
                            onTap: () {
                              player.toggleShuffle();
                              player.playQueue(album.songs, startIndex: 0);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                    ],
                  ),
                ),
              ),
              SliverList.builder(
                itemCount: album.songs.length,
                itemBuilder: (BuildContext context, int i) {
                  final Song s = album.songs[i];
                  return SongTile(
                    song: s,
                    index: i + 1,
                    isCurrent: player.current?.key == s.key,
                    isPlaying: player.current?.key == s.key && player.isPlaying,
                    artworkLoader: lib.artworkFor,
                    onLongPress: () => SongActions.show(context, s),
                    onTap: () {
                      player.playQueue(album.songs, startIndex: i);
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PlayerScreen(),
                        ),
                      );
                    },
                  );
                },
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 40 + MediaQuery.of(context).padding.bottom,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
