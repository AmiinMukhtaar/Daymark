import 'package:flutter/material.dart';

import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/elements/photo_image.dart';

/// Drag the handle to reveal the first photo over the latest one.
class BeforeAfterSlider extends StatefulWidget {
  const BeforeAfterSlider({
    super.key,
    required this.before,
    required this.after,
    required this.beforeLabel,
    required this.afterLabel,
  });

  final String before;
  final String after;
  final String beforeLabel;
  final String afterLabel;

  @override
  State<BeforeAfterSlider> createState() => _BeforeAfterSliderState();
}

class _BeforeAfterSliderState extends State<BeforeAfterSlider> {
  double _t = 0.5;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 3 / 4,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            final h = box.maxHeight;

            void move(double dx) {
              setState(() => _t = (dx / w).clamp(0.0, 1.0));
            }

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (d) => move(d.localPosition.dx),
              onHorizontalDragUpdate: (d) => move(d.localPosition.dx),
              onTapDown: (d) => move(d.localPosition.dx),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PhotoImage(path: widget.after, cacheWidth: 900),
                  ClipRect(
                    clipper: _FractionClipper(_t),
                    child: PhotoImage(path: widget.before, cacheWidth: 900),
                  ),
                  Positioned(
                    left: w * _t - 1,
                    top: 0,
                    bottom: 0,
                    width: 2,
                    child: const ColoredBox(color: Colors.white),
                  ),
                  Positioned(
                    left: w * _t - 21,
                    top: h / 2 - 21,
                    width: 42,
                    height: 42,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.3),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DzIcon(DzI.back, size: 14, color: Color(0xFF1B1B21), stroke: 2.2),
                          DzIcon(DzI.chevron, size: 14, color: Color(0xFF1B1B21), stroke: 2.2),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    top: 14,
                    child: _Tag(text: widget.beforeLabel),
                  ),
                  Positioned(
                    right: 14,
                    top: 14,
                    child: _Tag(text: widget.afterLabel),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FractionClipper extends CustomClipper<Rect> {
  const _FractionClipper(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * fraction, size.height);

  @override
  bool shouldReclip(_FractionClipper old) => old.fraction != fraction;
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: glassFont(
          size: 12,
          weight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}
