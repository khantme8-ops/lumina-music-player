import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../theme/glass_theme.dart';
import '../../widgets/glass_surface.dart';

/// The "Developer Connect" card in Settings.
///
/// Every row is a real action, not decoration:
///  * the email row opens the user's mail app with a pre-filled subject,
///  * the Telegram row opens the Telegram app (or the web client if the app
///    is not installed),
///  * the name row copies the name to the clipboard.
///
/// If a launcher is unavailable the row says so instead of failing silently.
class DeveloperConnect extends StatelessWidget {
  const DeveloperConnect({super.key});

  static const String developerName = 'Hein Min Khant';
  static const String developerEmail = 'heinminkhant001y@gmail.com';
  static const String developerTelegram = '@minkhant2031';

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      radius: GlassTheme.radiusMd,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: <Widget>[
          _ConnectRow(
            icon: Icons.person_outline_rounded,
            label: 'Name',
            value: developerName,
            accent: GlassTheme.accentAlt,
            onTap: () => _copy(context, developerName, 'Name copied'),
          ),
          const _ConnectDivider(),
          _ConnectRow(
            icon: Icons.alternate_email_rounded,
            label: 'Email',
            value: developerEmail,
            accent: GlassTheme.accent,
            onTap: () => _openEmail(context),
          ),
          const _ConnectDivider(),
          _ConnectRow(
            icon: Icons.send_rounded,
            label: 'Telegram',
            value: developerTelegram,
            accent: const Color(0xFF29A9EB),
            onTap: () => _openTelegram(context),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------
  static Future<void> _openEmail(BuildContext context) async {
    final Uri uri = Uri(
      scheme: 'mailto',
      path: developerEmail,
      query: 'subject=${Uri.encodeComponent('Lumina — hello from a user')}',
    );

    final bool ok = await _launch(uri);
    if (!ok && context.mounted) {
      _toast(context, 'No mail app found — write to $developerEmail');
    }
  }

  static Future<void> _openTelegram(BuildContext context) async {
    // `tg://` opens the installed app directly; the https form is the
    // fallback that also works in a browser.
    final String handle = developerTelegram.replaceFirst('@', '');
    final Uri appUri = Uri.parse('tg://resolve?domain=$handle');
    final Uri webUri = Uri.parse('https://t.me/$handle');

    if (await _launch(appUri)) return;
    if (await _launch(webUri)) return;

    if (context.mounted) {
      _toast(context, 'Could not open Telegram — search $developerTelegram');
    }
  }

  static Future<bool> _launch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<void> _copy(
    BuildContext context,
    String value,
    String message,
  ) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (context.mounted) _toast(context, message);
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

class _ConnectRow extends StatefulWidget {
  const _ConnectRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final VoidCallback onTap;

  @override
  State<_ConnectRow> createState() => _ConnectRowState();
}

class _ConnectRowState extends State<_ConnectRow> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: GlassTheme.fast,
        color: _down ? Colors.white.withValues(alpha: 0.05) : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    widget.accent.withValues(alpha: 0.26),
                    widget.accent.withValues(alpha: 0.08),
                  ],
                ),
                border: Border.all(
                  color: widget.accent.withValues(alpha: 0.34),
                  width: 0.9,
                ),
              ),
              child: Icon(widget.icon, size: 17, color: widget.accent),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    widget.label,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                      color: GlassTheme.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: GlassTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.open_in_new_rounded,
              size: 15,
              color: widget.accent.withValues(alpha: 0.75),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConnectDivider extends StatelessWidget {
  const _ConnectDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 63),
      child: Divider(
        height: 1,
        thickness: 0.6,
        color: Colors.white.withValues(alpha: 0.07),
      ),
    );
  }
}
