import 'package:flutter/material.dart';

import '../theme/glass_theme.dart';

/// A draggable, liquid-glass seek bar.
///
/// While dragging it shows a floating time bubble and the thumb grows, so the
/// interaction feels physical rather than like a stock Slider.
class LiquidSeekBar extends StatefulWidget {
  const LiquidSeekBar({
    super.key,
    required this.progress,
    required this.onSeek,
    this.onSeekStart,
    this.onSeekEnd,
    this.accent = GlassTheme.accent,
    this.height = 34,
    this.showThumb = true,
  });

  final double progress; // 0..1
  final ValueChanged<double> onSeek;
  final VoidCallback? onSeekStart;
  final VoidCallback? onSeekEnd;
  final Color accent;
  final double height;
  final bool showThumb;

  @override
  State<LiquidSeekBar> createState() => _LiquidSeekBarState();
}

class _LiquidSeekBarState extends State<LiquidSeekBar> {
  bool _dragging = false;
  double _dragValue = 0;

  double get _value => _dragging ? _dragValue : widget.progress.clamp(0.0, 1.0);

  void _update(Offset local, double width) {
    final double v = (local.dx / width).clamp(0.0, 1.0);
    setState(() => _dragValue = v);
    widget.onSeek(v);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (DragStartDetails d) {
            setState(() {
              _dragging = true;
              _dragValue = widget.progress;
            });
            widget.onSeekStart?.call();
            _update(d.localPosition, width);
          },
          onHorizontalDragUpdate: (DragUpdateDetails d) => _update(d.localPosition, width),
          onHorizontalDragEnd: (_) {
            setState(() => _dragging = false);
            widget.onSeekEnd?.call();
          },
          onHorizontalDragCancel: () {
            setState(() => _dragging = false);
            widget.onSeekEnd?.call();
          },
          onTapDown: (TapDownDetails d) => _update(d.localPosition, width),
          child: SizedBox(
            height: widget.height,
            child: CustomPaint(
              painter: _SeekPainter(
                value: _value,
                accent: widget.accent,
                dragging: _dragging,
                showThumb: widget.showThumb,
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
  });

  final double value;
  final Color accent;
  final bool dragging;
  final bool showThumb;

  @override
  void paint(Canvas canvas, Size size) {
    final double trackH = dragging ? 7 : 5;
    final double cy = size.height / 2;
    final double w = size.width;
    final double filled = (w * value).clamp(0.0, w);

    final RRect bg = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, cy - trackH / 2, w, trackH),
      Radius.circular(trackH),
    );
    canvas.drawRRect(
      bg,
      Paint()..color = Colors.white.withValues(alpha: 0.13),
    );

    if (filled > 0) {
      final RRect fg = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, cy - trackH / 2, filled, trackH),
        Radius.circular(trackH),
      );
      canvas.drawRRect(
        fg,
        Paint()
          ..shader = LinearGradient(
            colors: <Color>[accent.withValues(alpha: 0.85), accent],
          ).createShader(Rect.fromLTWH(0, 0, w, trackH)),
      );

      // Glow under the filled portion.
      canvas.drawRRect(
        fg,
        Paint()
          ..color = accent.withValues(alpha: dragging ? 0.45 : 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }

    if (showThumb) {
      final double r = dragging ? 9 : 6.5;
      final Offset c = Offset(filled, cy);

      canvas.drawCircle(
        c,
        r + 4,
        Paint()
          ..color = accent.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      canvas.drawCircle(c, r, Paint()..color = Colors.white);
      canvas.drawCircle(
        c,
        r * 0.55,
        Paint()..color = accent,
      );
    }
  }

  @override
  bool shouldRepaint(_SeekPainter old) =>
      old.value != value || old.dragging != dragging || old.accent != accent;
}
