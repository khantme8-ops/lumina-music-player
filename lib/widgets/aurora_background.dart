import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/glass_theme.dart';

/// The animated aurora backdrop every screen sits on.
///
/// Three large, slowly drifting radial blobs plus a fine grain overlay. It is
/// what the glass panels actually refract, so it must never be a flat colour.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({
    super.key,
    required this.child,
    this.accent,
    this.intensity = 1.0,
  });

  final Widget child;

  /// Optional colour pulled from the current album artwork.
  final Color? accent;
  final double intensity;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 26),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color a = widget.accent ?? GlassTheme.accent;
    final Color b = Color.lerp(widget.accent ?? GlassTheme.accentAlt, GlassTheme.accentAlt, 0.5)!;

    return ColoredBox(
      color: GlassTheme.ink,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (BuildContext context, Widget? _) {
                final double t = _controller.value * 2 * math.pi;
                return CustomPaint(
                  painter: _AuroraPainter(
                    t: t,
                    colorA: a,
                    colorB: b,
                    intensity: widget.intensity,
                  ),
                );
              },
            ),
          ),
          // Vignette keeps the edges dark so glass panels read as lit objects.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.2),
                  radius: 1.15,
                  colors: <Color>[
                    Colors.transparent,
                    GlassTheme.ink.withValues(alpha: 0.55),
                    GlassTheme.ink.withValues(alpha: 0.92),
                  ],
                  stops: const <double>[0.0, 0.62, 1.0],
                ),
              ),
            ),
          ),
          Positioned.fill(child: widget.child),
        ],
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  const _AuroraPainter({
    required this.t,
    required this.colorA,
    required this.colorB,
    required this.intensity,
  });

  final double t;
  final Color colorA;
  final Color colorB;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    void blob(Offset center, double radius, Color color, double opacity) {
      final Paint paint = Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            color.withValues(alpha: opacity * intensity),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    blob(
      Offset(w * (0.22 + 0.10 * math.sin(t)), h * (0.18 + 0.06 * math.cos(t * 0.8))),
      w * 0.78,
      colorA,
      0.55,
    );
    blob(
      Offset(w * (0.85 + 0.08 * math.cos(t * 0.7)), h * (0.34 + 0.08 * math.sin(t * 0.9))),
      w * 0.70,
      colorB,
      0.42,
    );
    blob(
      Offset(w * (0.45 + 0.12 * math.sin(t * 0.6 + 1.2)), h * (0.86 + 0.05 * math.cos(t * 0.5))),
      w * 0.85,
      GlassTheme.accentWarm,
      0.26,
    );
  }

  @override
  bool shouldRepaint(_AuroraPainter old) =>
      old.t != t || old.colorA != colorA || old.colorB != colorB;
}

/// A soft, breathing glow used behind the album art on the player screen.
class BreathingGlow extends StatefulWidget {
  const BreathingGlow({
    super.key,
    required this.color,
    required this.child,
    this.size = 320,
  });

  final Color color;
  final Widget child;
  final double size;

  @override
  State<BreathingGlow> createState() => _BreathingGlowState();
}

class _BreathingGlowState extends State<BreathingGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (BuildContext context, Widget? child) {
        final double v = Curves.easeInOut.transform(_c.value);
        return Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Container(
              width: widget.size * (0.92 + 0.10 * v),
              height: widget.size * (0.92 + 0.10 * v),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.30 + 0.18 * v),
                    blurRadius: 90 + 30 * v,
                    spreadRadius: 4,
                  ),
                ],
              ),
            ),
            child!,
          ],
        );
      },
      child: widget.child,
    );
  }
}
