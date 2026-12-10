import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/elements/painters.dart';

/// A live preview of the challenge being created. It uses the same ring and
/// look as the Today screen, so what you design is what you get.
class ChallengePreviewCard extends StatelessWidget {
  const ChallengePreviewCard({
    super.key,
    required this.title,
    required this.emoji,
    required this.days,
    required this.colors,
    required this.startLabel,
    this.reminderLabel,
  });

  final String title;
  final String emoji;
  final int days;
  final ChallengeColors colors;
  final String startLabel;

  /// Null when there is no reminder.
  final String? reminderLabel;

  @override
  Widget build(BuildContext context) {
    final name = title.trim();

    return AnimatedContainer(
      duration: Dz.slow,
      curve: Dz.curve,
      decoration: BoxDecoration(
        gradient: colors.linear,
        borderRadius: BorderRadius.circular(34),
        boxShadow: [
          BoxShadow(
            color: colors.end.withValues(alpha: 0.4),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: Stack(
          children: [
            const Positioned.fill(child: CustomPaint(painter: _ArtPainter())),
            Positioned(
              right: -18,
              bottom: -34,
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.16,
                  child: Transform.rotate(
                    angle: -0.2,
                    child: AnimatedSwitcher(
                      duration: Dz.base,
                      child: Text(
                        emoji,
                        key: ValueKey(emoji),
                        style: const TextStyle(fontSize: 170),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.center,
                    colors: [
                      Colors.white.withValues(alpha: 0.26),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
              child: LayoutBuilder(
                builder: (context, box) {
                  final showRing = box.maxWidth >= 360;

                  final info = Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _EmojiBubble(emoji: emoji),
                          const SizedBox(width: 10),
                          const _Tag(text: 'Preview'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        name.isEmpty ? 'Name your challenge' : name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: glassFont(
                          size: 26,
                          weight: FontWeight.w900,
                          color: Colors.white.withValues(
                            alpha: name.isEmpty ? 0.62 : 1,
                          ),
                          letterSpacing: -0.7,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _MetaChip(
                            icon: DzI.calendar,
                            label: '$days ${days == 1 ? 'day' : 'days'}',
                          ),
                          _MetaChip(icon: DzI.sun, label: startLabel),
                          if (reminderLabel != null)
                            _MetaChip(icon: DzI.bell, label: reminderLabel!),
                        ],
                      ),
                    ],
                  );

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(child: info),
                          if (showRing) ...[
                            const SizedBox(width: 16),
                            _MiniRing(days: days),
                          ],
                        ],
                      ),
                      const SizedBox(height: 22),
                      _DayStrip(days: days),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmojiBubble extends StatelessWidget {
  const _EmojiBubble({required this.emoji});

  final String emoji;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.22),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      alignment: Alignment.center,
      child: AnimatedSwitcher(
        duration: Dz.base,
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: Text(
          emoji,
          key: ValueKey(emoji),
          style: const TextStyle(fontSize: 27),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: glassFont(
          size: 11.5,
          weight: FontWeight.w800,
          color: Colors.white.withValues(alpha: 0.9),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final DzI icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DzIcon(icon, size: 15, color: Colors.white, stroke: 2),
          const SizedBox(width: 6),
          Text(
            label,
            style: glassFont(
              size: 12.5,
              weight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// The ring from the Today screen, empty, with day one glowing.
class _MiniRing extends StatelessWidget {
  const _MiniRing({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 108,
      height: 108,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size.square(108),
            painter: SegmentRingPainter(
              flags: List<bool>.filled(days, false),
              progress: 1,
              colors: const [Colors.white, Color(0xB3FFFFFF)],
              track: Colors.white.withValues(alpha: 0.28),
              strokeWidth: 9,
              currentIndex: 0,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: Dz.base,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(scale: animation, child: child),
                ),
                child: Text(
                  '$days',
                  key: ValueKey(days),
                  style: glassFont(
                    size: 30,
                    weight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -1,
                    height: 1,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                days == 1 ? 'day' : 'days',
                style: glassFont(
                  size: 11.5,
                  weight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One thin bar per day (up to 31), the first one lit.
class _DayStrip extends StatelessWidget {
  const _DayStrip({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    final label = glassFont(
      size: 11.5,
      weight: FontWeight.w700,
      color: Colors.white.withValues(alpha: 0.85),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 8,
          child: CustomPaint(painter: _StripPainter(days)),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text('Day 1', style: label),
            const Spacer(),
            Text('Day $days', style: label),
          ],
        ),
      ],
    );
  }
}

class _StripPainter extends CustomPainter {
  const _StripPainter(this.days);

  final int days;

  @override
  void paint(Canvas canvas, Size size) {
    final n = math.min(math.max(days, 1), 31);
    const gap = 3.0;
    final w = (size.width - gap * (n - 1)) / n;

    for (var i = 0; i < n; i++) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(i * (w + gap), 0, w, size.height),
        Radius.circular(size.height / 2),
      );

      canvas.drawRRect(
        rect,
        Paint()..color = Colors.white.withValues(alpha: i == 0 ? 1 : 0.3),
      );
    }
  }

  @override
  bool shouldRepaint(_StripPainter old) => old.days != days;
}

/// Soft rings in the corner for depth.
class _ArtPainter extends CustomPainter {
  const _ArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.92, -size.height * 0.04);

    for (final r in const [70.0, 120.0, 170.0, 220.0, 270.0]) {
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = Colors.white.withValues(alpha: 0.13),
      );
    }
  }

  @override
  bool shouldRepaint(_ArtPainter old) => false;
}
