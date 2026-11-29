import 'package:flutter/material.dart';

import '../theme/glass_theme.dart';

/// A circular glass transport button with a spring press and a glow when active.
class GlassIconButton extends StatefulWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 52,
    this.iconSize = 24,
    this.accent,
    this.filled = false,
    this.tooltip,
    this.enabled = true,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final Color? accent;
  final bool filled;
  final String? tooltip;
  final bool enabled;

  @override
  State<GlassIconButton> createState() => _GlassIconButtonState();
}

class _GlassIconButtonState extends State<GlassIconButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final Color accent = widget.accent ?? GlassTheme.accent;

    Widget button = AnimatedScale(
      scale: _down ? 0.90 : 1.0,
      duration: GlassTheme.fast,
      curve: GlassTheme.easeOut,
      child: AnimatedContainer(
        duration: GlassTheme.normal,
        curve: GlassTheme.easeOut,
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: widget.filled
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    accent.withValues(alpha: 0.95),
                    Color.lerp(accent, GlassTheme.accentAlt, 0.55)!
                        .withValues(alpha: 0.95),
                  ],
                )
              : null,
          color: widget.filled ? null : Colors.white.withValues(alpha: 0.10),
          border: Border.all(
            color: Colors.white.withValues(alpha: widget.filled ? 0.30 : 0.16),
            width: 1,
          ),
          boxShadow: widget.filled
              ? <BoxShadow>[
                  BoxShadow(
                    color: accent.withValues(alpha: 0.50),
                    blurRadius: 26,
                    spreadRadius: -4,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Icon(
          widget.icon,
          size: widget.iconSize,
          color: widget.enabled
              ? (widget.filled ? Colors.white : GlassTheme.textPrimary)
              : GlassTheme.textTertiary,
        ),
      ),
    );

    if (!widget.enabled) {
      return Opacity(opacity: 0.45, child: button);
    }

    button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: button,
    );

    if (widget.tooltip != null) {
      button = Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}

/// A glass toggle used for shuffle / repeat, with an active accent state.
class GlassToggle extends StatelessWidget {
  const GlassToggle({
    super.key,
    required this.icon,
    required this.active,
    required this.onTap,
    this.activeColor = GlassTheme.accent,
    this.size = 44,
    this.badge,
  });

  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  final Color activeColor;
  final double size;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: GlassTheme.normal,
        curve: GlassTheme.easeOut,
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active
              ? activeColor.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.06),
          border: Border.all(
            color: active
                ? activeColor.withValues(alpha: 0.55)
                : Colors.white.withValues(alpha: 0.10),
            width: 1,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            AnimatedSwitcher(
              duration: GlassTheme.fast,
              child: Icon(
                icon,
                key: ValueKey<bool>(active),
                size: size * 0.44,
                color: active ? activeColor : GlassTheme.textSecondary,
              ),
            ),
            if (badge != null)
              Positioned(
                right: size * 0.16,
                bottom: size * 0.14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 3.5, vertical: 0.5),
                  decoration: BoxDecoration(
                    color: activeColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    badge!,
                    style: const TextStyle(
                      fontSize: 7.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
