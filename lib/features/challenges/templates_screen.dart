import 'package:flutter/material.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/elements/reveal.dart';
import 'create_challenge_screen.dart';

const List<String> kTemplateCategories = [
  'Fitness',
  'Skin & body',
  'Mind',
  'Create',
  'Life',
];

/// Ready-made challenges. Tapping one opens the create screen filled in.
const List<ChallengePreset> kTemplates = [
  ChallengePreset(
    'Morning run',
    '🏃',
    30,
    colorIndex: 0,
    allowRest: true,
    category: 'Fitness',
    tagline: 'Lace up and log every run.',
  ),
  ChallengePreset(
    '30-day workout',
    '💪',
    30,
    colorIndex: 4,
    allowRest: true,
    metricName: 'Weight',
    metricUnit: 'kg',
    category: 'Fitness',
    tagline: 'Show up and watch your body change.',
  ),
  ChallengePreset(
    'Daily steps',
    '🚶',
    21,
    colorIndex: 7,
    metricName: 'Steps',
    metricUnit: 'steps',
    category: 'Fitness',
    tagline: 'A walk a day adds up.',
  ),
  ChallengePreset(
    'Yoga flow',
    '🧘',
    14,
    colorIndex: 5,
    allowRest: true,
    category: 'Fitness',
    tagline: 'Two weeks of calm and strength.',
  ),
  ChallengePreset(
    'Skincare routine',
    '🧴',
    30,
    colorIndex: 2,
    category: 'Skin & body',
    tagline: 'See what a month of care does.',
  ),
  ChallengePreset(
    'Weight loss',
    '⚖️',
    60,
    colorIndex: 10,
    allowRest: true,
    metricName: 'Weight',
    metricUnit: 'kg',
    category: 'Skin & body',
    tagline: 'Track the number and the photo.',
  ),
  ChallengePreset(
    'Smile care',
    '🦷',
    21,
    colorIndex: 3,
    category: 'Skin & body',
    tagline: 'Brush, floss, repeat.',
  ),
  ChallengePreset(
    'Meditation',
    '🧘',
    21,
    colorIndex: 14,
    metricName: 'Minutes',
    metricUnit: 'min',
    category: 'Mind',
    tagline: 'A few quiet minutes every day.',
  ),
  ChallengePreset(
    'Journaling',
    '✍️',
    30,
    colorIndex: 1,
    category: 'Mind',
    tagline: 'One page a day, one photo of it.',
  ),
  ChallengePreset(
    'Gratitude',
    '🙏',
    14,
    colorIndex: 12,
    category: 'Mind',
    tagline: 'Notice one good thing each day.',
  ),
  ChallengePreset(
    'Sleep early',
    '😴',
    21,
    colorIndex: 4,
    category: 'Mind',
    tagline: 'Lights out on time.',
  ),
  ChallengePreset(
    'Daily drawing',
    '🎨',
    30,
    colorIndex: 9,
    allowRest: true,
    category: 'Create',
    tagline: 'One sketch a day. See yourself improve.',
  ),
  ChallengePreset(
    'Photo a day',
    '📷',
    30,
    colorIndex: 3,
    category: 'Create',
    tagline: 'Find something worth photographing.',
  ),
  ChallengePreset(
    'Learn guitar',
    '🎸',
    30,
    colorIndex: 8,
    allowRest: true,
    metricName: 'Practice',
    metricUnit: 'min',
    category: 'Create',
    tagline: 'Practice, then show your progress.',
  ),
  ChallengePreset(
    'Read every day',
    '📚',
    30,
    colorIndex: 11,
    metricName: 'Pages',
    metricUnit: 'pages',
    category: 'Create',
    tagline: 'Finish a book this month.',
  ),
  ChallengePreset(
    'Drink water',
    '💧',
    21,
    colorIndex: 3,
    category: 'Life',
    tagline: 'Keep a bottle close.',
  ),
  ChallengePreset(
    'Healthy meals',
    '🥗',
    30,
    colorIndex: 7,
    allowRest: true,
    category: 'Life',
    tagline: 'Photograph every good meal.',
  ),
  ChallengePreset(
    'Plant growth',
    '🌱',
    30,
    colorIndex: 15,
    category: 'Life',
    tagline: 'Watch something grow.',
  ),
  ChallengePreset(
    'Tidy home',
    '🧹',
    14,
    colorIndex: 13,
    category: 'Life',
    tagline: 'Fifteen minutes, one corner a day.',
  ),
];

class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final shown = _category == null
        ? kTemplates
        : kTemplates.where((t) => t.category == _category).toList();

    return DzSubPage(
      title: 'Templates',
      builder: (context, layout) {
        const gap = 12.0;
        final columns = layout.columns();
        final width = (layout.contentWidth - gap * (columns - 1)) / columns;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  DzChip(
                    label: 'All',
                    selected: _category == null,
                    onTap: () => setState(() => _category = null),
                  ),
                  for (final c in kTemplateCategories) ...[
                    const SizedBox(width: 8),
                    DzChip(
                      label: c,
                      selected: _category == c,
                      onTap: () => setState(() => _category = c),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            AnimatedSwitcher(
              duration: Dz.base,
              child: Wrap(
                key: ValueKey(_category),
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var i = 0; i < shown.length; i++)
                    SizedBox(
                      width: width,
                      child: Reveal(
                        index: i < 8 ? i : 8,
                        child: _TemplateCard(template: shown[i]),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({required this.template});

  final ChallengePreset template;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final colors = ChallengeColors.of(template.colorIndex ?? 0);

    return DzCard(
      radius: 26,
      tint: colors.start,
      padding: const EdgeInsets.all(12),
      onTap: () => Navigator.of(context).push(
        dzRoute(CreateChallengeScreen(preset: template)),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              gradient: colors.linear,
              borderRadius: BorderRadius.circular(19),
              boxShadow: [
                BoxShadow(
                  color: colors.end.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(template.emoji, style: const TextStyle(fontSize: 28)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  template.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: glassFont(
                    size: 16,
                    weight: FontWeight.w900,
                    color: p.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  template.tagline,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: glassFont(
                    size: 12.5,
                    weight: FontWeight.w500,
                    color: p.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: p.chipFill,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.chipBorder),
            ),
            child: Text(
              '${template.days}d',
              style: glassFont(
                size: 12.5,
                weight: FontWeight.w800,
                color: p.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 4),
          DzIcon(DzI.chevron, size: 20, color: p.textSecondary),
        ],
      ),
    );
  }
}
