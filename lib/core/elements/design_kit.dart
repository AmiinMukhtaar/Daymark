import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/haptics.dart';
import 'glass_kit.dart';
import 'icons.dart';
import 'painters.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Daymark design kit
//
// Everything visual that more than one screen uses lives here. Each piece has
// sensible defaults and named parameters (height, radius, colours, ...) so a
// single screen can restyle it without touching the others.
// ═══════════════════════════════════════════════════════════════════════════

/// Design tokens: radii, spacing and motion.
abstract final class Dz {
  // Radii
  static const double rSm = 14;
  static const double rMd = 20;
  static const double rLg = 26;
  static const double rXl = 32;

  // Spacing
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;

  // Motion
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration base = Duration(milliseconds: 280);
  static const Duration slow = Duration(milliseconds: 520);
  static const Curve curve = Curves.easeOutCubic;
  static const Curve spring = Curves.easeOutBack;
}

// Responsive layout

enum DzSize { compact, medium, expanded }

@immutable
class DzLayout {
  const DzLayout.fromWidth(this.width);

  factory DzLayout.of(BuildContext context) =>
      DzLayout.fromWidth(MediaQuery.sizeOf(context).width);

  final double width;

  DzSize get size => width < 600
      ? DzSize.compact
      : width < 900
      ? DzSize.medium
      : DzSize.expanded;

  bool get isCompact => size == DzSize.compact;
  bool get isExpanded => size == DzSize.expanded;

  double get pagePadding => switch (size) {
    DzSize.compact => 18.0,
    DzSize.medium => 28.0,
    DzSize.expanded => 36.0,
  };

  double get maxContentWidth => switch (size) {
    DzSize.compact => double.infinity,
    DzSize.medium => 860.0,
    DzSize.expanded => 1180.0,
  };

  /// The width available to content inside the page padding.
  double get contentWidth =>
      math.min(width, maxContentWidth) - pagePadding * 2;

  int columns({int compact = 1, int medium = 2, int expanded = 3}) =>
      switch (size) {
        DzSize.compact => compact,
        DzSize.medium => medium,
        DzSize.expanded => expanded,
      };
}

/// A scrolling page: safe area, centred column with a max width and padding
/// that follows the screen size.
class DzScrollPage extends StatelessWidget {
  const DzScrollPage({
    super.key,
    required this.builder,
    this.bottomPadding = 132,
    this.topPadding = 10,
    this.controller,
  });

  final Widget Function(BuildContext context, DzLayout layout) builder;
  final double bottomPadding;
  final double topPadding;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final layout = DzLayout.fromWidth(box.maxWidth);

        return SafeArea(
          bottom: false,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(
              context,
            ).copyWith(scrollbars: false),
            child: SingleChildScrollView(
              controller: controller,
              physics: const BouncingScrollPhysics(),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: layout.maxContentWidth),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      layout.pagePadding,
                      topPadding,
                      layout.pagePadding,
                      bottomPadding,
                    ),
                    child: builder(context, layout),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A full screen page with a back button and a title.
class DzSubPage extends StatelessWidget {
  const DzSubPage({
    super.key,
    required this.title,
    required this.builder,
    this.trailing,
  });

  final String title;
  final Widget? trailing;
  final Widget Function(BuildContext context, DzLayout layout) builder;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(
        child: DzScrollPage(
          bottomPadding: 40,
          builder: (context, layout) {
            final p = GlassPalette.of(context);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    DzIconButton(
                      icon: DzI.back,
                      tooltip: 'Back',
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: glassFont(
                          size: 26,
                          weight: FontWeight.w900,
                          color: p.textPrimary,
                          letterSpacing: -0.8,
                        ),
                      ),
                    ),
                    if (trailing != null) trailing!,
                  ],
                ),
                const SizedBox(height: 20),
                builder(context, layout),
              ],
            );
          },
        ),
      ),
    );
  }
}

// Challenge colours

@immutable
class ChallengeColors {
  const ChallengeColors(this.start, this.end);

  final Color start;
  final Color end;

  List<Color> get gradient => [start, end];

  LinearGradient get linear => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: gradient,
  );

  static const List<ChallengeColors> all = [
    ChallengeColors(Color(0xFFFF7A5C), Color(0xFFE8433C)),
    ChallengeColors(Color(0xFFFFC857), Color(0xFFF5A623)),
    ChallengeColors(Color(0xFFFF7FA3), Color(0xFFEB4D7A)),
    ChallengeColors(Color(0xFF6CB6EE), Color(0xFF3D8FE0)),
    ChallengeColors(Color(0xFF707BEA), Color(0xFF4B55D7)),
    ChallengeColors(Color(0xFFA56BE4), Color(0xFF8048C9)),
    ChallengeColors(Color(0xFF59C7BD), Color(0xFF25A99D)),
    ChallengeColors(Color(0xFF70C980), Color(0xFF43A85B)),
    // More colours. Kept after the first eight so saved challenges keep
    // their colour.
    ChallengeColors(Color(0xFFFFA94D), Color(0xFFF76707)),
    ChallengeColors(Color(0xFFF06595), Color(0xFFAE3EC9)),
    ChallengeColors(Color(0xFF38D9A9), Color(0xFF1098AD)),
    ChallengeColors(Color(0xFF4DABF7), Color(0xFF364FC7)),
    ChallengeColors(Color(0xFFFFB199), Color(0xFFFF6F91)),
    ChallengeColors(Color(0xFF868E96), Color(0xFF343A40)),
    ChallengeColors(Color(0xFFB197FC), Color(0xFF7048E8)),
    ChallengeColors(Color(0xFF51CF66), Color(0xFF087F5B)),
  ];

  static const List<String> names = [
    'Sunset',
    'Honey',
    'Rose',
    'Ocean',
    'Indigo',
    'Orchid',
    'Lagoon',
    'Meadow',
    'Ember',
    'Berry',
    'Mint',
    'Cobalt',
    'Peach',
    'Slate',
    'Lilac',
    'Forest',
  ];

  static String nameOf(int index) => names[index.abs() % names.length];

  static ChallengeColors of(int index) => all[index.abs() % all.length];
}

// Routes

/// The page transition used everywhere: a soft fade with a small lift.
Route<T> dzRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 420),
    reverseTransitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

// Buttons

enum DzButtonKind { primary, secondary, ghost, danger }

class DzButton extends StatelessWidget {
  const DzButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.kind = DzButtonKind.primary,
    this.height = 54,
    this.radius,
    this.expand = true,
    this.background,
    this.foreground,
    this.gradient,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onTap;
  final DzI? icon;
  final DzButtonKind kind;
  final double height;
  final double? radius;

  /// Fill the available width (true) or only wrap the content (false).
  final bool expand;
  final Color? background;
  final Color? foreground;
  final Gradient? gradient;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final enabled = onTap != null && !loading;

    final Color bg;
    final Color fg;
    Color? border;

    switch (kind) {
      case DzButtonKind.primary:
        bg = background ?? p.textPrimary;
        fg = foreground ?? p.onInk;
        break;
      case DzButtonKind.secondary:
        bg = background ?? p.chipFill;
        fg = foreground ?? p.textPrimary;
        border = p.chipBorder;
        break;
      case DzButtonKind.ghost:
        bg = background ?? Colors.transparent;
        fg = foreground ?? p.textPrimary;
        break;
      case DzButtonKind.danger:
        bg = background ?? p.danger.withValues(alpha: 0.14);
        fg = foreground ?? p.danger;
        border = p.danger.withValues(alpha: 0.3);
        break;
    }

    final r = radius ?? height / 2;
    final glow = kind == DzButtonKind.primary && enabled;
    final grad = gradient;
    final glowColor = grad is LinearGradient ? grad.colors.first : bg;

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: fg),
          )
        else ...[
          if (icon != null) ...[
            DzIcon(icon!, size: 20, color: fg, stroke: 2),
            const SizedBox(width: 9),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: glassFont(
                size: 15.5,
                weight: FontWeight.w800,
                color: fg,
                letterSpacing: -0.1,
              ),
            ),
          ),
        ],
      ],
    );

    return AnimatedOpacity(
      opacity: enabled ? 1 : 0.5,
      duration: Dz.fast,
      child: TapScale(
        onTap: enabled
            ? () {
                Haptics.tap();
                onTap!();
              }
            : null,
        hoverScale: 1.02,
        pressScale: 0.96,
        borderRadius: BorderRadius.circular(r),
        child: Container(
          width: expand ? double.infinity : null,
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          decoration: BoxDecoration(
            color: grad == null ? bg : null,
            gradient: grad,
            borderRadius: BorderRadius.circular(r),
            border: border == null ? null : Border.all(color: border),
            boxShadow: glow
                ? [
                    BoxShadow(
                      color: glowColor.withValues(alpha: 0.28),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: content,
        ),
      ),
    );
  }
}

class DzIconButton extends StatelessWidget {
  const DzIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = 46,
    this.filled = false,
    this.iconColor,
    this.background,
  });

  final DzI icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  final bool filled;
  final Color? iconColor;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final bg = background ?? (filled ? p.textPrimary : p.chipFill);
    final fg = iconColor ?? (filled ? p.onInk : p.textPrimary);

    final button = TapScale(
      onTap: onTap == null
          ? null
          : () {
              Haptics.tap();
              onTap!();
            },
      hoverScale: 1.08,
      pressScale: 0.9,
      borderRadius: BorderRadius.circular(size / 2),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          border: filled ? null : Border.all(color: p.chipBorder),
        ),
        alignment: Alignment.center,
        child: DzIcon(icon, size: size * 0.48, color: fg, stroke: 1.9),
      ),
    );

    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

// Cards, chips, labels

class DzCard extends StatelessWidget {
  const DzCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.radius = Dz.rLg,
    this.tint,
    this.elevated = false,
    this.borderColor,
    this.width,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? tint;

  /// Elevated cards blur what is behind them and cast a shadow; flat ones
  /// are cheaper and good for long lists.
  final bool elevated;
  final Color? borderColor;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final card = GlassContainer(
      width: width,
      radius: radius,
      tint: tint,
      blur: elevated ? 20 : 0,
      shadow: elevated,
      borderColor: borderColor,
      padding: padding,
      child: child,
    );

    if (onTap == null) return card;

    return TapScale(
      onTap: () {
        Haptics.tap();
        onTap!();
      },
      hoverScale: 1.01,
      pressScale: 0.98,
      borderRadius: BorderRadius.circular(radius),
      child: card,
    );
  }
}

class DzChip extends StatelessWidget {
  const DzChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.emoji,
    this.height = 42,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? emoji;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final fg = selected ? p.onInk : p.textPrimary;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Haptics.tap();
        onTap();
      },
      child: AnimatedContainer(
        duration: Dz.base,
        curve: Dz.curve,
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selected ? p.textPrimary : p.chipFill,
          borderRadius: BorderRadius.circular(height / 2),
          border: Border.all(
            color: selected ? Colors.transparent : p.chipBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (emoji != null) ...[
              Text(emoji!, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 7),
            ],
            Text(
              label,
              style: glassFont(size: 13.5, weight: FontWeight.w800, color: fg),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small status badge, for example the streak counter.
class DzBadge extends StatelessWidget {
  const DzBadge({super.key, required this.label, this.icon, this.color});

  final String label;
  final DzI? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final c = color ?? p.textPrimary;

    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            DzIcon(icon!, size: 18, color: c, stroke: 1.9, fill: true),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: glassFont(size: 14, weight: FontWeight.w900, color: c),
          ),
        ],
      ),
    );
  }
}

class DzLabel extends StatelessWidget {
  const DzLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 0, 10),
      child: Text(
        text,
        style: glassFont(
          size: 13,
          weight: FontWeight.w800,
          color: p.textSecondary,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

class DzPill extends StatelessWidget {
  const DzPill({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return TapScale(
      onTap: () {
        Haptics.tap();
        onTap();
      },
      hoverScale: 1.06,
      pressScale: 0.94,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.fromLTRB(13, 7, 7, 7),
        decoration: BoxDecoration(
          color: p.chipFill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.chipBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: glassFont(
                size: 12,
                weight: FontWeight.w800,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(width: 2),
            DzIcon(DzI.chevron, size: 16, color: p.textPrimary),
          ],
        ),
      ),
    );
  }
}

class DzSectionHeader extends StatelessWidget {
  const DzSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: glassFont(
                    size: 22,
                    weight: FontWeight.w900,
                    color: p.textPrimary,
                    letterSpacing: -0.6,
                  ),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(width: 10),
                Text(
                  subtitle!,
                  maxLines: 1,
                  style: glassFont(
                    size: 12.5,
                    weight: FontWeight.w700,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          DzPill(label: actionLabel!, onTap: onAction!),
      ],
    );
  }
}

// Controls

/// A sliding segmented control.
class DzSegmented extends StatelessWidget {
  const DzSegmented({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.height = 46,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.chipFill,
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(color: p.chipBorder),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final segment = box.maxWidth / labels.length;

          return Stack(
            fit: StackFit.expand,
            children: [
              AnimatedPositioned(
                duration: Dz.base,
                curve: Dz.curve,
                left: segment * index,
                top: 0,
                bottom: 0,
                width: segment,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.textPrimary,
                    borderRadius: BorderRadius.circular((height - 8) / 2),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (i == index) return;
                          Haptics.tap();
                          onChanged(i);
                        },
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: Dz.base,
                            style: glassFont(
                              size: 13.5,
                              weight: FontWeight.w800,
                              color: i == index ? p.onInk : p.textSecondary,
                            ),
                            child: Text(labels[i]),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class DzSwitch extends StatelessWidget {
  const DzSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Haptics.tap();
        onChanged(!value);
      },
      child: AnimatedContainer(
        duration: Dz.base,
        curve: Dz.curve,
        width: 54,
        height: 32,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value ? p.textPrimary : p.chipFill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: value ? Colors.transparent : p.chipBorder,
            width: 1.2,
          ),
        ),
        child: AnimatedAlign(
          duration: Dz.base,
          curve: Dz.spring,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: AnimatedContainer(
            duration: Dz.base,
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: value ? p.onInk : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class DzTextField extends StatefulWidget {
  const DzTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.maxLength = 40,
    this.onChanged,
    this.textCapitalization = TextCapitalization.sentences,
    this.maxLines = 1,
    this.keyboardType,
  });

  final TextInputType? keyboardType;
  final TextEditingController controller;
  final String label;
  final String? hint;
  final int maxLength;
  final ValueChanged<String>? onChanged;
  final TextCapitalization textCapitalization;
  final int maxLines;

  @override
  State<DzTextField> createState() => _DzTextFieldState();
}

class _DzTextFieldState extends State<DzTextField> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final focused = _focus.hasFocus;
    final multi = widget.maxLines > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            widget.label,
            style: glassFont(
              size: 13,
              weight: FontWeight.w800,
              color: p.textSecondary,
            ),
          ),
        ),
        AnimatedContainer(
          duration: Dz.fast,
          constraints: BoxConstraints(minHeight: multi ? 90 : 54),
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: multi ? 14 : 0),
          alignment: multi ? Alignment.topLeft : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: p.chipFill,
            borderRadius: BorderRadius.circular(multi ? 22 : 27),
            border: Border.all(
              color: focused ? p.textPrimary : p.chipBorder,
              width: focused ? 1.6 : 1,
            ),
          ),
          child: TextField(
            controller: widget.controller,
            focusNode: _focus,
            maxLength: widget.maxLength,
            maxLines: widget.maxLines,
            onChanged: widget.onChanged,
            keyboardType: widget.keyboardType,
            textCapitalization: widget.textCapitalization,
            cursorColor: p.textPrimary,
            style: glassFont(
              size: 16,
              weight: FontWeight.w700,
              color: p.textPrimary,
            ),
            decoration: InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              counterText: '',
              hintText: widget.hint,
              hintStyle: glassFont(
                size: 16,
                weight: FontWeight.w500,
                color: p.textSecondary.withValues(alpha: 0.7),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Ring

/// The segmented progress ring that sweeps in when it appears.
class DzRing extends StatelessWidget {
  const DzRing({
    super.key,
    required this.flags,
    required this.size,
    this.stroke = 10,
    this.colors,
    this.currentIndex,
    this.child,
  });

  final List<bool> flags;
  final double size;
  final double stroke;
  final List<Color>? colors;
  final int? currentIndex;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final ringColors = colors ?? [p.textPrimary, p.textSecondary];
    final signature = flags.map((f) => f ? '1' : '0').join();

    return TweenAnimationBuilder<double>(
      key: ValueKey(signature),
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(size),
                painter: SegmentRingPainter(
                  flags: flags,
                  progress: value,
                  colors: ringColors,
                  track: p.textPrimary.withValues(alpha: p.isDark ? 0.12 : 0.09),
                  strokeWidth: stroke,
                  currentIndex: currentIndex,
                ),
              ),
              if (child != null) child!,
            ],
          ),
        );
      },
    );
  }
}

/// The animated picture for empty screens.
class DzEmptyArt extends StatefulWidget {
  const DzEmptyArt({super.key, this.height = 230, this.accent});

  final double height;
  final Color? accent;

  @override
  State<DzEmptyArt> createState() => _DzEmptyArtState();
}

class _DzEmptyArtState extends State<DzEmptyArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final paper = AppTheme.surfaceOf(context);
    final accent = widget.accent ?? ChallengeColors.of(3).start;

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            size: Size.infinite,
            painter: EmptyFramesPainter(
              t: _controller.value,
              ink: p.textPrimary,
              paper: paper,
              accent: accent,
            ),
          ),
        ),
      ),
    );
  }
}

// Feedback: toast, sheet, confirm

abstract final class DzToast {
  static void show(
    BuildContext context,
    String message, {
    bool error = false,
    DzI? icon,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final p = GlassPalette.of(context);
    final color = error ? p.danger : p.textPrimary;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          elevation: 0,
          duration: const Duration(milliseconds: 2600),
          margin: const EdgeInsets.fromLTRB(18, 0, 18, 104),
          padding: EdgeInsets.zero,
          content: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceOf(context),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: p.chipBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DzIcon(
                      icon ?? (error ? DzI.close : DzI.check),
                      size: 20,
                      color: color,
                      stroke: 2,
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        message,
                        style: glassFont(
                          size: 14,
                          weight: FontWeight.w700,
                          color: p.textPrimary,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
  }
}

/// A bottom sheet with Daymark's rounded surface and drag handle.
Future<T?> showDzSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    constraints: const BoxConstraints(maxWidth: 520),
    builder: (ctx) {
      final p = GlassPalette.of(ctx);

      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.surfaceOf(ctx),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(32),
            ),
            border: Border.all(color: p.chipBorder),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            10,
            20,
            20 + MediaQuery.paddingOf(ctx).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.textSecondary.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              builder(ctx),
            ],
          ),
        ),
      );
    },
  );
}

abstract final class DzConfirm {
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    bool destructive = false,
  }) async {
    final result = await showDzSheet<bool>(
      context,
      builder: (ctx) {
        final p = GlassPalette.of(ctx);

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: glassFont(
                size: 21,
                weight: FontWeight.w900,
                color: p.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: glassFont(
                size: 14,
                weight: FontWeight.w500,
                color: p.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: DzButton(
                    label: 'Cancel',
                    kind: DzButtonKind.secondary,
                    onTap: () => Navigator.pop(ctx, false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DzButton(
                    label: confirmLabel,
                    kind: destructive
                        ? DzButtonKind.danger
                        : DzButtonKind.primary,
                    onTap: () => Navigator.pop(ctx, true),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );

    return result == true;
  }
}
