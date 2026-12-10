import 'package:flutter/material.dart';

import '../utils/haptics.dart';
import 'design_kit.dart';
import 'glass_kit.dart';

/// Five faces, from rough (1) to great (5).
const List<String> kMoodEmojis = ['😞', '🙁', '😐', '🙂', '😄'];

const List<String> kMoodNames = ['Rough', 'Low', 'Okay', 'Good', 'Great'];

String? moodEmoji(int? mood) =>
    (mood == null || mood < 1 || mood > 5) ? null : kMoodEmojis[mood - 1];

/// A row of five faces. Tap one to choose, tap it again to clear.
class MoodPicker extends StatelessWidget {
  const MoodPicker({super.key, required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            value == null ? 'How did today feel?' : 'Feeling ${kMoodNames[value! - 1].toLowerCase()}',
            style: glassFont(
              size: 13,
              weight: FontWeight.w800,
              color: p.textSecondary,
            ),
          ),
        ),
        Row(
          children: [
            for (var i = 1; i <= 5; i++) ...[
              if (i > 1) const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    Haptics.tap();
                    onChanged(value == i ? null : i);
                  },
                  child: AnimatedContainer(
                    duration: Dz.base,
                    curve: Dz.curve,
                    height: 46,
                    decoration: BoxDecoration(
                      color: value == i
                          ? p.textPrimary.withValues(alpha: 0.12)
                          : p.chipFill,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: value == i ? p.textPrimary : p.chipBorder,
                        width: value == i ? 1.6 : 1,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: AnimatedScale(
                      scale: value == i ? 1.2 : 1,
                      duration: Dz.base,
                      curve: Dz.spring,
                      child: Text(
                        kMoodEmojis[i - 1],
                        style: const TextStyle(fontSize: 22),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
