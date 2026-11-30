import 'package:flutter/material.dart';

import '../theme/glass_theme.dart';

/// A draggable, liquid-glass seek bar.
///
/// Interaction contract (this is what makes scrubbing feel right):
///
///  * [onScrub] fires continuously while the finger moves — the caller uses it
///    only to update the *displayed* time, never to seek.
///  * [onScrubEnd] fires once, with the final fraction — that is the only
///    moment audio is actually seeked.
///
/// Seeking on every drag update is what made the old bar feel broken: the
/// position stream kept overwriting the drag value, so the thumb jumped back
/// and the track restarted from wherever the player happened to be.
class LiquidSeekBar extends StatefulWidget {
  const LiquidSeekBar({
    super.key,
    required this.progress,
    required this.onScrub,
    required this.onScrubEnd,
    this.onScrubStart,
    this.accent = GlassTheme.accent,
    this.height = 34,
    this.showThumb = true,
    this.enabled = true,
  });

  /// Playback position as 0..1. Ignored while the user is dragging.
  final double progress;

  /// Called continuously during a drag with the fraction under the finger.
  final ValueChanged<double> onScrub;

  /// Called once when the finger lifts, with the fraction to seek to.
  final ValueChanged<double> onScrubEnd;

  final VoidCallback? onScrubStart;
  final Color accent;
  final double height;
  final bool showThumb;
  final bool enabled;

  @override
  State<LiquidSeekBar> createState() => _LiquidSeekBarState();
}

class _LiquidSeekBarState extends State<LiquidSeekBar> {
  bool _dragging = false;
  double _dragValue = 0;

  /// Thumb radius at rest / while dragging. The track is inset by this much on
  /// both sides so the thumb is never clipped at 0% or 100%.
  static const double _thumbRest = 7;
  static const double _thumbActive = 10;

  double get _value =>
      _dragging ? _dragValue : widget.progress.clamp(0.0, 1.0);

  double _fractionFor(Offset local, double width) {
    final double inset = _thumbActive + 2;
    final double usable = (width - inset * 2).clamp(1.0, double.infinity);
    return ((local.dx - inset) / usable).clamp(0.0, 1.0);
  }

  void _begin(Offset local, double width) {
    if (!widget.enabled) return;
    setState(() {
      _dragging = true;
      _dragValue = _fractionFor(local, width);
    });
    widget.onScrubStart?.call();
    widget.onScrub(_dragValue);
  }

  void _move(Offset local, double width) {
    if (!_dragging) return;
    final double v = _fractionFor(local, width);
    setState(() => _dragValue = v);
    widget.onScrub(v);
  }

  void _end() {
    if (!_dragging) return;
    final double v = _dragValue;
    setState(() => _dragging = false);
    widget.onScrubEnd(v);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          // A horizontal drag anywhere on the bar scrubs; a tap jumps there.
          onHorizontalDragStart: (DragStartDetails d) =>
              _begin(d.localPosition, width),
          onHorizontalDragUpdate: (DragUpdateDetails d) =>
              _move(d.localPosition, width),
          onHorizontalDragEnd: (_) => _end(),
          onHorizontalDragCancel: _end,
          onTapDown: (TapDownDetails d) => _begin(d.localPosition, width),
          onTapUp: (_) => _end(),
          onTapCancel: _end,
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: CustomPaint(
              painter: _SeekPainter(
                value: _value,
                accent: widget.accent,
                dragging: _dragging,
                showThumb: widget.showThumb,
                enabled: widget.enabled,
                thumbRest: _thumbRest,
                thumbActive: _thumbActive,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SeekPainter extends CustomPainter {
  const _SeekPainter({
    required this.value,
    required this.accent,
    required this.dragging,
    required this.showThumb,
    required this.enabled,
    required this.thumbRest,
    required this.thumbActive,
  });

  final double value;
  final Color accent;
  final bool dragging;
  final bool showThumb;
  final bool enabled;
  final double thumbRest;
  final double thumbActive;

  @override
  void paint(Canvas canvas, Size size) {
    final double cy = size.height / 2;
    final double inset = thumbActive + 2;
    final double trackW = (size.width - inset * 2).clamp(0.0, size.width);
    if (trackW <= 0) return;

    final double trackH = dragging ? 8 : 5;
    final double filled = trackW * value.clamp(0.0, 1.0);

    // Unplayed track — always drawn, so the bar is visible even at 0%.
    final RRect bg = RRect.fromRectAndRadius(
      Rect.fromLTWH(inset, cy - trackH / 2, trackW, trackH),
      Radius.circular(trackH),
    );
    canvas.drawRRect(
      bg,
      Paint()..color = Colors.white.withValues(alpha: enabled ? 0.16 : 0.08),
    );

    if (filled > 0.5) {
      final RRect fg = RRect.fromRectAndRadius(
        Rect.fromLTWH(inset, cy - trackH / 2, filled, trackH),
        Radius.circular(trackH),
      );

      // Soft glow under the played portion.
      canvas.drawRRect(
        fg,
        Paint()
          ..color = accent.withValues(alpha: dragging ? 0.50 : 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      );

      canvas.drawRRect(
        fg,
        Paint()
          ..shader = LinearGradient(
            colors: <Color>[
              accent.withValues(alpha: 0.80),
              accent,
              Color.lerp(accent, GlassTheme.accentAlt, 0.7)!,
            ],
          ).createShader(Rect.fromLTWH(inset, 0, trackW, trackH)),
      );
    }

    if (showThumb) {
      final double r = dragging ? thumbActive : thumbRest;
      final Offset c = Offset(inset + filled, cy);

      // Halo.
      canvas.drawCircle(
        c,
        r + (dragging ? 7 : 4),
        Paint()
          ..color = accent.withValues(alpha: dragging ? 0.40 : 0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      // Glass rim.
      canvas.drawCircle(
        c,
        r,
        Paint()..color = Colors.white.withValues(alpha: enabled ? 1 : 0.5),
      );
      // Accent core.
      canvas.drawCircle(c, r * 0.52, Paint()..color = accent);
    }
  }

  @override
  bool shouldRepaint(_SeekPainter old) =>
      old.value != value ||
      old.dragging != dragging ||
      old.accent != accent ||
      old.enabled != enabled;
}
