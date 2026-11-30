import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/glass_theme.dart';
import '../widgets/glass_surface.dart';
import '../widgets/song_actions.dart';
import 'player_screen.dart';
import 'screen_scaffold.dart';
import 'widgets/empty_state.dart';
import 'widgets/song_tile.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  List<Song> _results(LibraryService lib) {
    final String q = _query.trim().toLowerCase();
    if (q.isEmpty) return <Song>[];
    return lib.songs.where((Song s) {
      return s.title.toLowerCase().contains(q) ||
          s.displayArtist.toLowerCase().contains(q) ||
          s.displayAlbum.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final LibraryService lib = context.watch<LibraryService>();
    final PlayerService player = context.watch<PlayerService>();
    final List<Song> results = _results(lib);

    return ScreenScaffold(
      title: 'Search',
      subtitle: 'Find anything in your library',
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
            child: GlassSurface(
              radius: GlassTheme.radiusMd,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: GlassTheme.textTertiary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focus,
                      onChanged: (String v) => setState(() => _query = v),
                      style: const TextStyle(
                        fontSize: 14.5,
                        color: GlassTheme.textPrimary,
                      ),
                      cursorColor: GlassTheme.accentAlt,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 14),
                        hintText: 'Songs, artists, albums\u2026',
                        hintStyle: TextStyle(
                          fontSize: 14,
                          color: GlassTheme.textTertiary,
                        ),
                      ),
                    ),
                  ),
                  if (_query.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _controller.clear();
                        setState(() => _query = '');
                      },
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: GlassTheme.textTertiary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _query.isEmpty
                ? _Browse(lib: lib, player: player)
                : results.isEmpty
                    ? const EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No matches',
                        message: 'Try a different title, artist or album name.',
                      )
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.only(
                          bottom: bottomDockPadding(context),
                        ),
                        itemCount: results.length,
                        itemBuilder: (BuildContext context, int i) {
                          final Song s = results[i];
                          return SongTile(
                            song: s,
                            index: i + 1,
                            isCurrent: player.current?.key == s.key,
                            isPlaying:
                                player.current?.key == s.key && player.isPlaying,
                            artworkLoader: lib.artworkFor,
                            onLongPress: () => SongActions.show(context, s),
                            onTap: () {
                              player.playQueue(results, startIndex: i);
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const PlayerScreen(),
                                ),
                              );
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _Browse extends StatelessWidget {
  const _Browse({required this.lib, required this.player});

  final LibraryService lib;
  final PlayerService player;

  @override
  Widget build(BuildContext context) {
    final List<String> artists = lib.artists.take(12).toList();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18, 4, 18, bottomDockPadding(context)),
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            'ARTISTS',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
              color: GlassTheme.textTertiary,
            ),
          ),
        ),
        if (artists.isEmpty)
          const Padding(
            padding: EdgeInsets.only(left: 4),
            child: Text(
              'Scan your library to browse artists.',
              style: TextStyle(fontSize: 12.5, color: GlassTheme.textTertiary),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: artists.map((String a) {
              return GestureDetector(
                onTap: () {
                  final List<Song> songs = lib.songsOfArtist(a);
                  if (songs.isNotEmpty) {
                    player.playQueue(songs, startIndex: 0);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PlayerScreen(),
                      ),
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(100),
                    color: Colors.white.withValues(alpha: 0.07),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Text(
                    a,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: GlassTheme.textSecondary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}
