import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/glass_theme.dart';

/// The core Liquid Glass surface.
///
/// Layers, bottom to top:
///   1. a real backdrop blur (what is behind the panel),
///   2. a translucent gradient fill,
///   3. a specular sheen across the top third,
///   4. a hairline gradient border that is brightest top-left.
///
/// This is what gives the "liquid" read: the panel is not a flat colour, it
/// refracts whatever sits behind it.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = GlassTheme.radiusLg,
    this.blur = GlassTheme.blur,
    this.padding = EdgeInsets.zero,
    this.margin,
    this.border = true,
    this.sheen = true,
    this.tint,
    this.tintOpacity = 0.18,
    this.shadow = true,
    this.width,
    this.height,
    this.onTap,
  });

  final Widget child;
  final double radius;
  final double blur;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final bool border;
  final bool sheen;
  final Color? tint;
  final double tintOpacity;
  final bool shadow;
  final double? width;
  final double? height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius br = BorderRadius.circular(radius);

    Widget panel = ClipRRect(
      borderRadius: br,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: br,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: tint != null
                  ? <Color>[
                      tint!.withValues(alpha: tintOpacity),
                      tint!.withValues(alpha: tintOpacity * 0.35),
                    ]
                  : GlassTheme.glassFill,
            ),
          ),
          child: Stack(
            children: <Widget>[
              if (sheen)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: br,
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment(0, -0.15),
                          colors: GlassTheme.sheen,
                        ),
                      ),
                    ),
                  ),
                ),
              Padding(padding: padding, child: child),
            ],
          ),
        ),
      ),
    );

    if (border) {
      panel = CustomPaint(
        foregroundPainter: _GlassBorderPainter(radius: radius),
        child: panel,
      );
    }

    if (shadow) {
      panel = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: br,
          boxShadow: GlassTheme.softShadow,
        ),
        child: panel,
      );
    }

    if (width != null || height != null) {
      panel = SizedBox(width: width, height: height, child: panel);
    }

    if (margin != null) {
      panel = Padding(padding: margin!, child: panel);
    }

    if (onTap != null) {
      panel = _Pressable(onTap: onTap!, radius: radius, child: panel);
    }

    return panel;
  }
}

/// Paints a 1px gradient stroke that fades from bright (top-left) to nothing.
class _GlassBorderPainter extends CustomPainter {
  const _GlassBorderPainter({required this.radius});

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final RRect rrect = RRect.fromRectAndRadius(
      rect.deflate(0.5),
      Radius.circular(radius),
    );

    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: GlassTheme.glassBorder,
        stops: <double>[0, 0.55, 1],
      ).createShader(rect);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_GlassBorderPainter oldDelegate) =>
      oldDelegate.radius != radius;
}

/// Scales down slightly while pressed — the tactile part of the glass feel.
class _Pressable extends StatefulWidget {
  const _Pressable({
    required this.child,
    required this.onTap,
    required this.radius,
  });

  final Widget child;
  final VoidCallback onTap;
  final double radius;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.975 : 1.0,
        duration: GlassTheme.fast,
        curve: GlassTheme.easeOut,
        child: widget.child,
      ),
    );
  }
}
