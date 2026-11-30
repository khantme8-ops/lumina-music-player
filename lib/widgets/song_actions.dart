import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/song.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/glass_theme.dart';
import 'glass_surface.dart';

/// The long-press action sheet for a track.
///
/// Four actions, each doing real work rather than showing a toast:
///
///  * **Rename** — edits the title shown in the app.
///  * **Delete** — removes the file from the device, after confirmation.
///  * **Share** — hands the file to the system share sheet.
///  * **Save** — copies the file into `Download/Lumina` via MediaStore, so it
///    is visible in any file manager and survives uninstalling the app.
class SongActions {
  SongActions._();

  static const MethodChannel _files =
      MethodChannel('com.lumina.lumina/files');

  static Future<void> show(BuildContext context, Song song) async {
    final LibraryService lib = context.read<LibraryService>();
    final PlayerService player = context.read<PlayerService>();

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            12,
            0,
            12,
            12 + MediaQuery.of(sheetContext).padding.bottom * 0.4,
          ),
          child: GlassSurface(
            radius: GlassTheme.radiusXl,
            blur: GlassTheme.blurHeavy,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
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
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: GlassTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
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
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    _ActionTile(
                      icon: Icons.drive_file_rename_outline_rounded,
                      label: 'Name edit',
                      color: GlassTheme.accentAlt,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        _rename(context, lib, player, song);
                      },
                    ),
                    _ActionTile(
                      icon: Icons.ios_share_rounded,
                      label: 'Share',
                      color: GlassTheme.accent,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        _share(context, song);
                      },
                    ),
                    _ActionTile(
                      icon: Icons.download_rounded,
                      label: 'Save',
                      color: const Color(0xFF4ADE80),
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        _save(context, song);
                      },
                    ),
                    _ActionTile(
                      icon: Icons.delete_outline_rounded,
                      label: 'Delete',
                      color: const Color(0xFFFF6B6B),
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        _delete(context, lib, player, song);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Rename
  // ---------------------------------------------------------------------------
  static Future<void> _rename(
    BuildContext context,
    LibraryService lib,
    PlayerService player,
    Song song,
  ) async {
    final TextEditingController controller =
        TextEditingController(text: song.title);
    controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: song.title.length,
    );

    final String? result = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: GlassTheme.inkSoft,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(GlassTheme.radiusMd),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
          ),
          title: const Text(
            'Rename track',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: GlassTheme.textPrimary,
            ),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 120,
            style: const TextStyle(
              fontSize: 14.5,
              color: GlassTheme.textPrimary,
            ),
            cursorColor: GlassTheme.accentAlt,
            decoration: InputDecoration(
              hintText: 'Track title',
              hintStyle: const TextStyle(color: GlassTheme.textTertiary),
              counterStyle: const TextStyle(
                fontSize: 10,
                color: GlassTheme.textTertiary,
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.06),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            onSubmitted: (String v) =>
                Navigator.of(dialogContext).pop(v.trim()),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(color: GlassTheme.textTertiary),
              ),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              child: const Text(
                'Save',
                style: TextStyle(
                  color: GlassTheme.accentAlt,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (result == null || result.isEmpty || result == song.title) return;

    lib.rename(song, result);
    player.replaceSong(song.copyWith(title: result));

    if (context.mounted) {
      _toast(context, 'Renamed to "$result"');
    }
  }

  // ---------------------------------------------------------------------------
  // Delete
  // ---------------------------------------------------------------------------
  static Future<void> _delete(
    BuildContext context,
    LibraryService lib,
    PlayerService player,
    Song song,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: GlassTheme.inkSoft,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(GlassTheme.radiusMd),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
          ),
          title: const Text(
            'Delete this file?',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: GlassTheme.textPrimary,
            ),
          ),
          content: Text(
            '"${song.title}" will be permanently removed from this device. '
            'This cannot be undone.',
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: GlassTheme.textSecondary,
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Cancel',
                style: TextStyle(color: GlassTheme.textTertiary),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(
                'Delete',
                style: TextStyle(
                  color: Color(0xFFFF6B6B),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    // Remove from the queue first so the player never points at a dead file.
    await player.removeSong(song);

    bool ok = await lib.deleteSong(song);

    // On Android 11+ a file owned by another app cannot be unlinked directly;
    // ask MediaStore to delete it instead.
    if (!ok) {
      try {
        final bool? viaMediaStore = await _files.invokeMethod<bool>(
          'deleteMedia',
          <String, dynamic>{'path': song.path},
        );
        if (viaMediaStore == true) {
          await lib.scan();
          ok = true;
        }
      } catch (_) {
        ok = false;
      }
    }

    if (!context.mounted) return;
    _toast(
      context,
      ok
          ? 'Deleted "${song.title}"'
          : 'Could not delete this file — it may be on read-only storage.',
    );
  }

  // ---------------------------------------------------------------------------
  // Share
  // ---------------------------------------------------------------------------
  static Future<void> _share(BuildContext context, Song song) async {
    try {
      final File file = File(song.path);
      if (!await file.exists()) {
        if (context.mounted) _toast(context, 'File not found on this device');
        return;
      }
      await Share.shareXFiles(
        <XFile>[XFile(song.path, mimeType: _mimeFor(song.path))],
        subject: song.title,
        text: '${song.title} — ${song.displayArtist}',
      );
    } catch (e) {
      if (context.mounted) _toast(context, 'Could not share this file');
    }
  }

  // ---------------------------------------------------------------------------
  // Save
  // ---------------------------------------------------------------------------
  static Future<void> _save(BuildContext context, Song song) async {
    try {
      final File file = File(song.path);
      if (!await file.exists()) {
        if (context.mounted) _toast(context, 'File not found on this device');
        return;
      }

      final String fileName = _fileNameFor(song);
      final String? savedPath = await _files.invokeMethod<String>(
        'saveToDownloads',
        <String, dynamic>{
          'path': song.path,
          'fileName': fileName,
          'mimeType': _mimeFor(song.path),
        },
      );

      if (!context.mounted) return;
      _toast(
        context,
        savedPath == null
            ? 'Could not save this file'
            : 'Saved to Download/Lumina/$fileName',
      );
    } catch (e) {
      if (context.mounted) _toast(context, 'Could not save this file');
    }
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------
  static String _fileNameFor(Song song) {
    final String ext = song.path.contains('.')
        ? song.path.substring(song.path.lastIndexOf('.'))
        : '.mp3';
    final String safe = song.title
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final String base = safe.isEmpty ? 'track' : safe;
    return '$base$ext';
  }

  static String _mimeFor(String path) {
    final int dot = path.lastIndexOf('.');
    final String ext = dot < 0 ? '' : path.substring(dot + 1).toLowerCase();
    switch (ext) {
      case 'mp3':
        return 'audio/mpeg';
      case 'm4a':
      case 'm4b':
      case 'aac':
        return 'audio/mp4';
      case 'flac':
        return 'audio/flac';
      case 'wav':
        return 'audio/wav';
      case 'ogg':
      case 'opus':
        return 'audio/ogg';
      case 'wma':
        return 'audio/x-ms-wma';
      case 'aiff':
      case 'aif':
        return 'audio/aiff';
      default:
        return 'audio/*';
    }
  }

  static void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: GlassTheme.inkSoft,
          duration: const Duration(seconds: 3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }
}

/// One square action in the long-press sheet: a tinted glass icon over a label.
class _ActionTile extends StatefulWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  State<_ActionTile> createState() => _ActionTileState();
}

class _ActionTileState extends State<_ActionTile> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? 0.93 : 1.0,
          duration: GlassTheme.fast,
          curve: GlassTheme.easeOut,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AnimatedContainer(
                duration: GlassTheme.normal,
                curve: GlassTheme.easeOut,
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      widget.color.withValues(alpha: _down ? 0.34 : 0.22),
                      widget.color.withValues(alpha: 0.08),
                    ],
                  ),
                  border: Border.all(
                    color: widget.color.withValues(alpha: 0.38),
                    width: 1,
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: widget.color.withValues(alpha: 0.22),
                      blurRadius: 18,
                      spreadRadius: -6,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(widget.icon, size: 24, color: widget.color),
              ),
              const SizedBox(height: 8),
              Text(
                widget.label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: GlassTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
