import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

TextStyle glassFont({
  double size = 14,
  FontWeight weight = FontWeight.w500,
  Color? color,
  double? height,
  double? letterSpacing,
  FontStyle? fontStyle,
  TextDecoration? decoration,
}) {
  return GoogleFonts.plusJakartaSans(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
    fontStyle: fontStyle,
    decoration: decoration,
  );
}

// Palette

class GlassPalette {
  const GlassPalette._(this._p);

  final AppPalette _p;

  /// Palette of the active theme (Light / Dark).
  factory GlassPalette.of(BuildContext context) {
    return GlassPalette._(AppTheme.paletteOf(context));
  }

  /// Palette of a specific theme, used by the theme chooser previews.
  factory GlassPalette.forVariant(AppThemeVariant variant) {
    return GlassPalette._(AppPalette.forVariant(variant));
  }

  AppPalette get raw => _p;
  AppThemeVariant get variant => _p.variant;
  bool get isDark => _p.isDark;

  Color get textPrimary => _p.textPrimary;
  Color get textSecondary => _p.textSecondary;

  /// Text / icon colour for anything drawn on a [textPrimary] fill.
  Color get onInk => _p.onInk;

  /// Flat fill for small controls that sit inside a glass panel.
  Color get chipFill => _p.chipFill;
  Color get chipBorder => _p.chipBorder;
  Color get hairline => _p.hairline;

  Color get glassBorder => _p.glassBorder;
  Color get shadow => _p.shadow;

  Color get success => _p.success;
  Color get warning => _p.warning;
  Color get danger => _p.danger;

  Color glassTop([double strength = 1]) {
    final a = _p.glassTopAlpha * strength;
    return Colors.white.withValues(alpha: a.clamp(0.0, 1.0).toDouble());
  }

  Color glassBottom([double strength = 1]) {
    final a = _p.glassBottomAlpha * strength;
    return Colors.white.withValues(alpha: a.clamp(0.0, 1.0).toDouble());
  }

  List<Color> get backgroundGradient => _p.backgroundGradient;
}

// Background

class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: p.backgroundGradient,
                  ),
                ),
              ),
              Positioned(
                top: -140,
                left: -100,
                child: _Glow(
                  color: p.raw.glowA,
                  size: 380,
                  opacity: p.raw.glowOpacityA,
                ),
              ),
              Positioned(
                top: 260,
                right: -160,
                child: _Glow(
                  color: p.raw.glowB,
                  size: 360,
                  opacity: p.raw.glowOpacityB,
                ),
              ),
              Positioned(
                bottom: -160,
                left: -60,
                child: _Glow(
                  color: p.raw.glowC,
                  size: 340,
                  opacity: p.raw.glowOpacityC,
                ),
              ),
            ],
          ),
        ),
        child,
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size, required this.opacity});

  final Color color;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}

// Glass panel

class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.padding,
    this.radius = 24,
    this.borderRadius,
    this.blur = 20,
    this.strength = 1,
    this.tint,
    this.borderColor,
    this.borderWidth = 1,
    this.width,
    this.height,
    this.shadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final BorderRadius? borderRadius;
  final double blur;
  final double strength;
  final Color? tint;
  final Color? borderColor;
  final double borderWidth;
  final double? width;
  final double? height;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final br = borderRadius ?? BorderRadius.circular(radius);

    var top = p.glassTop(strength);
    var bottom = p.glassBottom(strength);

    if (tint != null) {
      final wash = tint!.withValues(alpha: p.isDark ? 0.13 : 0.12);
      top = Color.alphaBlend(wash, top);
      bottom = Color.alphaBlend(wash, bottom);
    }

    // Dark mode gets a real glass edge: a rim that catches light along the
    // top-left and fades out, instead of an even outline.
    final useRim = p.isDark && borderColor == null;

    Widget box = Container(
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: br,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [top, bottom],
        ),
        border: useRim
            ? null
            : Border.all(
                color: borderColor ?? p.glassBorder,
                width: borderWidth,
              ),
      ),
      child: child,
    );

    if (useRim) {
      box = CustomPaint(
        foregroundPainter: _RimPainter(br, borderWidth),
        child: box,
      );
    }

    if (blur > 0) {
      box = ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: box,
        ),
      );
    }

    if (shadow) {
      if (p.isDark) {
        box = CustomPaint(
          painter: _OuterShadowPainter(
            radius: br,
            color: p.shadow,
            blur: 24,
            offset: const Offset(0, 8),
          ),
          child: box,
        );
      } else {
        box = DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: br,
            boxShadow: [
              BoxShadow(
                color: p.shadow,
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: box,
        );
      }
    }

    return box;
  }
}

class _RimPainter extends CustomPainter {
  const _RimPainter(this.radius, this.strokeWidth);

  final BorderRadius radius;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final rect = Offset.zero & size;
    final rrect = radius.toRRect(rect).deflate(strokeWidth / 2);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.34),
          Colors.white.withValues(alpha: 0.07),
          Colors.white.withValues(alpha: 0.07),
          Colors.white.withValues(alpha: 0.16),
        ],
        stops: const [0.0, 0.35, 0.7, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _RimPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.strokeWidth != strokeWidth;
}

/// Drop shadow that is clipped away from the panel's own area.
class _OuterShadowPainter extends CustomPainter {
  const _OuterShadowPainter({
    required this.radius,
    required this.color,
    required this.blur,
    required this.offset,
  });

  final BorderRadius radius;
  final Color color;
  final double blur;
  final Offset offset;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final rect = Offset.zero & size;
    final rrect = radius.toRRect(rect);

    final outside = Path.combine(
      PathOperation.difference,
      Path()..addRect(rect.inflate(blur * 3 + offset.distance)),
      Path()..addRRect(rrect),
    );

    canvas.save();
    canvas.clipPath(outside);
    canvas.drawRRect(
      rrect.shift(offset),
      Paint()
        ..color = color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur / 2),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OuterShadowPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.color != color ||
      oldDelegate.blur != blur ||
      oldDelegate.offset != offset;
}

// Hover and press animation

class TapScale extends StatefulWidget {
  const TapScale({
    super.key,
    required this.child,
    this.onTap,
    this.hoverScale = 1.05,
    this.pressScale = 0.93,
    this.hoverFill,
    this.glowColor,
    this.borderRadius,
    this.alignment = Alignment.center,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double hoverScale;
  final double pressScale;
  final Color? hoverFill;
  final Color? glowColor;
  final BorderRadius? borderRadius;
  final Alignment alignment;

  @override
  State<TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<TapScale> {
  bool _hovered = false;
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!mounted || _pressed == value) return;
    setState(() => _pressed = value);
  }

  void _setHovered(bool value) {
    if (!mounted || _hovered == value) return;
    setState(() => _hovered = value);
  }

  void _releaseSoon() {
    Future.delayed(const Duration(milliseconds: 90), () => _setPressed(false));
  }

  @override
  Widget build(BuildContext context) {
    final scale = _pressed
        ? widget.pressScale
        : _hovered
        ? widget.hoverScale
        : 1.0;

    final showFill = _hovered && widget.hoverFill != null;
    final showGlow = _hovered && !_pressed && widget.glowColor != null;

    Widget result = AnimatedScale(
      scale: scale,
      alignment: widget.alignment,
      duration: Duration(milliseconds: _pressed ? 90 : 220),
      curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: showFill ? widget.hoverFill : Colors.transparent,
          borderRadius: widget.borderRadius,
          boxShadow: showGlow
              ? [
                  BoxShadow(
                    color: widget.glowColor!.withValues(alpha: 0.35),
                    blurRadius: 18,
                  ),
                ]
              : const [],
        ),
        child: widget.child,
      ),
    );

    result = MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : MouseCursor.defer,
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: result,
    );

    if (widget.onTap != null) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _releaseSoon(),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: result,
      );
    }

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _releaseSoon(),
      onPointerCancel: (_) => _setPressed(false),
      child: result,
    );
  }
}
