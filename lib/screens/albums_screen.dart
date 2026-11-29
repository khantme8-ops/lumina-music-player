import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../services/library_service.dart';
import '../theme/glass_theme.dart';
import '../widgets/album_art.dart';
import 'album_detail_screen.dart';
import 'screen_scaffold.dart';
import 'widgets/empty_state.dart';

class AlbumsScreen extends StatelessWidget {
  const AlbumsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final LibraryService lib = context.watch<LibraryService>();
    final List<Album> albums = lib.albums;

    return ScreenScaffold(
      title: 'Albums',
      subtitle: '${albums.length} albums · ${lib.artists.length} artists',
      child: albums.isEmpty
          ? EmptyState(
              icon: Icons.album_outlined,
              title: 'No albums yet',
              message: 'Albums appear here once your library has been scanned.',
              actionLabel: 'Scan library',
              onAction: lib.scan,
            )
          : GridView.builder(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(18, 10, 18, bottomDockPadding(context)),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 18,
                crossAxisSpacing: 14,
                childAspectRatio: 0.76,
              ),
              itemCount: albums.length,
              itemBuilder: (BuildContext context, int i) {
                final Album album = albums[i];
                return _AlbumCard(album: album, lib: lib);
              },
            ),
    );
  }
}

class _AlbumCard extends StatefulWidget {
  const _AlbumCard({required this.album, required this.lib});

  final Album album;
  final LibraryService lib;

  @override
  State<_AlbumCard> createState() => _AlbumCardState();
}

class _AlbumCardState extends State<_AlbumCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final Album album = widget.album;
    final Song cover = album.songs.first;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => AlbumDetailScreen(album: album),
          ),
        );
      },
      child: AnimatedScale(
        scale: _down ? 0.96 : 1.0,
        duration: GlassTheme.fast,
        curve: GlassTheme.easeOut,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints c) {
                  return AlbumArt(
                    song: cover,
                    size: c.maxWidth,
                    radius: 20,
                    artworkLoader: widget.lib.artworkFor,
                    showShadow: true,
                  );
                },
              ),
            ),
            const SizedBox(height: 9),
            Text(
              album.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: GlassTheme.textPrimary,
                letterSpacing: -0.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${album.artist} · ${album.songs.length}',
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
  }
}
