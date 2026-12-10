import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/elements/reveal.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/haptics.dart';
import '../../data/models/challenge.dart';
import '../../data/repositories/daymark_store.dart';
import '../../services/app_preferences.dart';
import '../../services/notification_service.dart';
import 'challenge_preview_card.dart';

/// A ready-made starting point shown on the empty Today screen.
class ChallengePreset {
  const ChallengePreset(
    this.title,
    this.emoji,
    this.days, {
    this.colorIndex,
    this.allowRest = false,
    this.metricName,
    this.metricUnit,
    this.category = 'Popular',
    this.tagline = '',
  });

  final String title;
  final String emoji;
  final int days;
  final int? colorIndex;
  final bool allowRest;
  final String? metricName;
  final String? metricUnit;

  /// Used by the templates screen.
  final String category;
  final String tagline;
}

const List<ChallengePreset> kChallengePresets = [
  ChallengePreset('7-day reset', '🌱', 7),
  ChallengePreset('21-day habit', '🔥', 21),
  ChallengePreset('30-day glow-up', '✨', 30),
];

class _Idea {
  const _Idea(this.title, this.emoji);

  final String title;
  final String emoji;
}

class CreateChallengeScreen extends ConsumerStatefulWidget {
  const CreateChallengeScreen({super.key, this.preset, this.challenge});

  final ChallengePreset? preset;

  /// When set, the screen edits this challenge instead of creating one.
  final Challenge? challenge;

  @override
  ConsumerState<CreateChallengeScreen> createState() =>
      _CreateChallengeScreenState();
}

class _CreateChallengeScreenState extends ConsumerState<CreateChallengeScreen> {
  static const List<int> _durations = [7, 14, 21, 30, 60, 90];
  static const List<String> _durationNames = [
    '1 week',
    '2 weeks',
    '3 weeks',
    '1 month',
    '2 months',
    '3 months',
  ];

  /// Quick reminder times, in minutes since midnight.
  static const List<int> _reminderPresets = [420, 720, 1080, 1200, 1320];

  static const List<_Idea> _ideas = [
    _Idea('Morning run', '🏃'),
    _Idea('Skincare', '🧴'),
    _Idea('Drawing', '🎨'),
    _Idea('Reading', '📚'),
    _Idea('Workout', '💪'),
    _Idea('Meditation', '🧘'),
    _Idea('Drink water', '💧'),
    _Idea('Sleep early', '😴'),
    _Idea('Healthy meals', '🥗'),
    _Idea('Guitar', '🎸'),
    _Idea('Journaling', '✍️'),
  ];

  static const Map<String, List<String>> _emojiGroups = {
    'Popular': ['✨', '🔥', '💪', '🏃', '🧘', '🎨', '📚', '🥗', '💧', '😴', '🌱', '📷'],
    'Fitness': ['🏋️', '🚴', '🏊', '🤸', '⚽', '🥊', '🧗', '🚶', '🏀', '🎾', '🏐', '🛹'],
    'Mind': ['🧠', '📖', '✍️', '🎧', '🧩', '♟️', '🙏', '☀️', '🌙', '🕯️', '💭', '🎯'],
    'Health': ['🦷', '🧴', '💊', '🍎', '🥦', '🩺', '🧼', '💤', '🚰', '🥗', '🍵', '❤️'],
    'Create': ['🎨', '🎸', '🎹', '📷', '🎬', '✏️', '🧵', '🪴', '🍳', '🎤', '💻', '🛠️'],
  };

  final TextEditingController _title = TextEditingController();

  String _emoji = '✨';
  int _emojiGroup = 0;
  int _days = 30;
  bool _custom = false;
  int _startMode = 0; // 0 today, 1 tomorrow, 2 picked date
  DateTime? _pickedDate;
  bool _reminder = true;
  late int _minutes = appPreferences.defaultReminderMinutes;
  late int _color = math.Random().nextInt(ChallengeColors.all.length);
  bool _allowRest = false;
  bool _trackNumber = false;
  final TextEditingController _metricName = TextEditingController();
  final TextEditingController _metricUnit = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();

    final existing = widget.challenge;
    if (existing != null) {
      _title.text = existing.title;
      _emoji = existing.emoji;
      _days = existing.totalDays;
      _custom = !_durations.contains(existing.totalDays);
      _color = existing.colorIndex % ChallengeColors.all.length;
      _reminder = existing.reminderMinutes != null;
      if (existing.reminderMinutes != null) {
        _minutes = existing.reminderMinutes!;
      }
      _allowRest = existing.allowRest;
      _trackNumber = existing.hasMetric;
      _metricName.text = existing.metricName ?? '';
      _metricUnit.text = existing.metricUnit ?? '';
    }

    final preset = widget.preset;
    if (preset != null) {
      _title.text = preset.title;
      _emoji = preset.emoji;
      _days = preset.days;
      _custom = !_durations.contains(preset.days);
      if (preset.colorIndex != null) {
        _color = preset.colorIndex! % ChallengeColors.all.length;
      }
      _allowRest = preset.allowRest;
      _trackNumber = preset.metricName != null;
      _metricName.text = preset.metricName ?? '';
      _metricUnit.text = preset.metricUnit ?? '';
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _metricName.dispose();
    _metricUnit.dispose();
    super.dispose();
  }

  ChallengeColors get _colors => ChallengeColors.of(_color);

  bool get _editing => widget.challenge != null;

  /// When editing: the last day that already has a photo. The challenge
  /// can't be shorter than this.
  int get _minDays {
    final c = widget.challenge;
    if (c == null) return 1;

    var last = 1;
    for (final x in ref.read(daymarkStoreProvider).checkIns) {
      if (x.challengeId == c.id && x.dayNumber > last) last = x.dayNumber;
    }
    return last;
  }

  DateTime get _startDate {
    final today = dateOnly(DateTime.now());

    switch (_startMode) {
      case 0:
        return today;
      case 1:
        return addDays(today, 1);
      default:
        return _pickedDate ?? today;
    }
  }

  String get _startLabel {
    final existing = widget.challenge;
    if (existing != null) {
      final today = dateOnly(DateTime.now());
      return existing.startDate.isAfter(today)
          ? 'Starts ${shortDate(existing.startDate)}'
          : 'Started ${shortDate(existing.startDate)}';
    }

    switch (_startMode) {
      case 0:
        return 'Starts today';
      case 1:
        return 'Starts tomorrow';
      default:
        return 'Starts ${shortDate(_startDate)}';
    }
  }

  Future<void> _setStart(int mode) async {
    if (mode < 2) {
      setState(() => _startMode = mode);
      return;
    }

    final today = dateOnly(DateTime.now());

    final picked = await showDatePicker(
      context: context,
      initialDate: _pickedDate ?? addDays(today, 2),
      firstDate: today,
      lastDate: addDays(today, 365),
    );

    if (picked != null && mounted) {
      setState(() {
        _pickedDate = dateOnly(picked);
        _startMode = 2;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _minutes ~/ 60, minute: _minutes % 60),
    );

    if (picked != null && mounted) {
      setState(() => _minutes = picked.hour * 60 + picked.minute);
    }
  }

  void _useIdea(_Idea idea) {
    _title.text = idea.title;
    _title.selection = TextSelection.collapsed(offset: idea.title.length);
    setState(() => _emoji = idea.emoji);
  }

  Future<void> _submit() async {
    if (_saving) return;

    final name = _title.text.trim();
    if (name.isEmpty) {
      DzToast.show(context, 'Give your challenge a name first.', error: true);
      return;
    }

    setState(() => _saving = true);

    final navigator = Navigator.of(context);
    final store = ref.read(daymarkStoreProvider.notifier);

    if (_reminder && appPreferences.notificationsEnabled) {
      await NotificationService.instance.requestPermission();
    }

    final existing = widget.challenge;

    if (existing != null) {
      await store.updateChallenge(
        id: existing.id,
        title: name,
        emoji: _emoji,
        totalDays: _days,
        colorIndex: _color,
        reminderMinutes: _reminder ? _minutes : null,
        allowRest: _allowRest,
        metricName: _trackNumber ? _metricName.text : null,
        metricUnit: _trackNumber ? _metricUnit.text : null,
      );
    } else {
      await store.createChallenge(
        title: name,
        emoji: _emoji,
        totalDays: _days,
        startDate: _startDate,
        colorIndex: _color,
        reminderMinutes: _reminder ? _minutes : null,
        allowRest: _allowRest,
        metricName: _trackNumber ? _metricName.text : null,
        metricUnit: _trackNumber ? _metricUnit.text : null,
      );
    }

    Haptics.success();
    navigator.pop();
  }

  // Sections

  Widget _nameSection() {
    final p = GlassPalette.of(context);
    final current = _title.text.trim();

    return _Section(
      step: 1,
      title: 'What are you building?',
      subtitle: 'Name it, or tap an idea to start fast.',
      colors: _colors,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DzTextField(
            controller: _title,
            label: 'Challenge name',
            hint: 'Morning run, skincare, drawing…',
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
          Text(
            'Ideas',
            style: glassFont(
              size: 12.5,
              weight: FontWeight.w800,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (final idea in _ideas) ...[
                  DzChip(
                    label: idea.title,
                    emoji: idea.emoji,
                    height: 40,
                    selected: current == idea.title,
                    onTap: () => _useIdea(idea),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconSection() {
    final p = GlassPalette.of(context);
    final groups = _emojiGroups.keys.toList();
    final emojis = _emojiGroups[groups[_emojiGroup]]!;

    return _Section(
      step: 2,
      title: 'Pick an icon',
      subtitle: 'It shows on your cards and in reminders.',
      colors: _colors,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (var i = 0; i < groups.length; i++) ...[
                  DzChip(
                    label: groups[i],
                    height: 38,
                    selected: _emojiGroup == i,
                    onTap: () => setState(() => _emojiGroup = i),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: Dz.base,
            child: Wrap(
              key: ValueKey(_emojiGroup),
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final e in emojis)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Haptics.tap();
                      setState(() => _emoji = e);
                    },
                    child: AnimatedContainer(
                      duration: Dz.base,
                      curve: Dz.curve,
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: e == _emoji ? _colors.linear : null,
                        color: e == _emoji ? null : p.chipFill,
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(
                          color: e == _emoji ? Colors.transparent : p.chipBorder,
                        ),
                        boxShadow: e == _emoji
                            ? [
                                BoxShadow(
                                  color: _colors.end.withValues(alpha: 0.35),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ]
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: AnimatedScale(
                        scale: e == _emoji ? 1.15 : 1,
                        duration: Dz.base,
                        curve: Dz.spring,
                        child: Text(e, style: const TextStyle(fontSize: 23)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _durationSection() {
    return _Section(
      step: 3,
      title: 'How long?',
      subtitle: _minDays > 1
          ? "Can't be shorter than day $_minDays, your last photo."
          : 'Seven days is a great start. Thirty builds a habit.',
      colors: _colors,
      child: LayoutBuilder(
        builder: (context, box) {
          final cols = box.maxWidth >= 440 ? 4 : 3;
          const gap = 10.0;
          final width = (box.maxWidth - gap * (cols - 1)) / cols;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var i = 0; i < _durations.length; i++)
                    _DurationTile(
                      width: width,
                      big: '${_durations[i]}',
                      label: _durationNames[i],
                      selected: !_custom && _days == _durations[i],
                      enabled: _durations[i] >= _minDays,
                      colors: _colors,
                      onTap: () => setState(() {
                        _custom = false;
                        _days = _durations[i];
                      }),
                    ),
                  _DurationTile(
                    width: width,
                    big: _custom ? '$_days' : '+',
                    label: 'Custom',
                    selected: _custom,
                    colors: _colors,
                    onTap: () => setState(() => _custom = true),
                  ),
                ],
              ),
              AnimatedSize(
                duration: Dz.base,
                curve: Dz.curve,
                alignment: Alignment.topCenter,
                child: _custom
                    ? Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: _Stepper(
                          min: _minDays,
                          value: _days,
                          onChanged: (v) => setState(() => _days = v),
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _whenSection() {
    final p = GlassPalette.of(context);
    final isPreset = _reminderPresets.contains(_minutes);

    return _Section(
      step: 4,
      title: _editing ? 'Reminder' : 'When?',
      subtitle: _editing
          ? 'Change the time of your daily reminder.'
          : 'Choose a start day and a daily reminder.',
      colors: _colors,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!_editing)
            DzSegmented(
              labels: [
                'Today',
                'Tomorrow',
                _startMode == 2 && _pickedDate != null
                    ? shortDate(_pickedDate!)
                    : 'Pick date',
              ],
              index: _startMode,
              onChanged: _setStart,
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: p.chipFill,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.chipBorder),
              ),
              child: Row(
                children: [
                  DzIcon(DzI.calendar, size: 19, color: p.textSecondary),
                  const SizedBox(width: 10),
                  Text(
                    _startLabel,
                    style: glassFont(
                      size: 13.5,
                      weight: FontWeight.w800,
                      color: p.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: p.chipFill,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: DzIcon(DzI.bell, size: 21, color: p.textPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily reminder',
                      style: glassFont(
                        size: 15,
                        weight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      _reminder
                          ? 'Every day at ${timeLabel(_minutes)}'
                          : 'Off for this challenge',
                      style: glassFont(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              DzSwitch(
                value: _reminder,
                onChanged: (v) => setState(() => _reminder = v),
              ),
            ],
          ),
          AnimatedSize(
            duration: Dz.base,
            curve: Dz.curve,
            alignment: Alignment.topCenter,
            child: _reminder
                ? Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final m in _reminderPresets)
                          DzChip(
                            label: timeLabel(m),
                            height: 38,
                            selected: _minutes == m,
                            onTap: () => setState(() => _minutes = m),
                          ),
                        DzChip(
                          label: isPreset ? 'Custom…' : timeLabel(_minutes),
                          height: 38,
                          selected: !isPreset,
                          onTap: _pickTime,
                        ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _extrasSection() {
    final p = GlassPalette.of(context);

    Widget toggle(
      DzI icon,
      String title,
      String subtitle,
      bool value,
      ValueChanged<bool> onChanged,
    ) {
      return Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: p.chipFill,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: DzIcon(icon, size: 21, color: p.textPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: glassFont(
                    size: 15,
                    weight: FontWeight.w800,
                    color: p.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: glassFont(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          DzSwitch(value: value, onChanged: onChanged),
        ],
      );
    }

    const numberIdeas = <List<String>>[
      ['Weight', 'kg'],
      ['Minutes', 'min'],
      ['Pages', 'pages'],
      ['Reps', 'reps'],
      ['Steps', 'steps'],
    ];

    return _Section(
      step: 5,
      title: 'Extras',
      subtitle: 'Optional. Make the challenge fit your life.',
      colors: _colors,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          toggle(
            DzI.moon,
            'Weekly rest day',
            'One day a week that keeps your streak alive.',
            _allowRest,
            (v) => setState(() => _allowRest = v),
          ),
          const SizedBox(height: 16),
          toggle(
            DzI.chart,
            'Track a number',
            'Weight, minutes, pages... saved with each photo.',
            _trackNumber,
            (v) => setState(() => _trackNumber = v),
          ),
          AnimatedSize(
            duration: Dz.base,
            curve: Dz.curve,
            alignment: Alignment.topCenter,
            child: _trackNumber
                ? Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: DzTextField(
                                controller: _metricName,
                                label: 'Name',
                                hint: 'Weight',
                                maxLength: 20,
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: DzTextField(
                                controller: _metricUnit,
                                label: 'Unit',
                                hint: 'kg',
                                maxLength: 8,
                                textCapitalization: TextCapitalization.none,
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final idea in numberIdeas)
                              DzChip(
                                label: '${idea[0]} · ${idea[1]}',
                                height: 36,
                                selected:
                                    _metricName.text.trim() == idea[0] &&
                                    _metricUnit.text.trim() == idea[1],
                                onTap: () {
                                  _metricName.text = idea[0];
                                  _metricUnit.text = idea[1];
                                  setState(() {});
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _colourSection() {
    final p = GlassPalette.of(context);

    return _Section(
      step: 6,
      title: 'Make it yours',
      subtitle: 'Pick a colour for the card, ring and button.',
      colors: _colors,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Colour',
                style: glassFont(
                  size: 12.5,
                  weight: FontWeight.w800,
                  color: p.textSecondary,
                ),
              ),
              const Spacer(),
              AnimatedSwitcher(
                duration: Dz.base,
                child: Text(
                  ChallengeColors.nameOf(_color),
                  key: ValueKey(_color),
                  style: glassFont(
                    size: 13.5,
                    weight: FontWeight.w900,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var i = 0; i < ChallengeColors.all.length; i++)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    Haptics.tap();
                    setState(() => _color = i);
                  },
                  child: AnimatedContainer(
                    duration: Dz.base,
                    curve: Dz.curve,
                    width: 46,
                    height: 46,
                    padding: const EdgeInsets.all(3.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: i == _color ? p.textPrimary : Colors.transparent,
                        width: 2.2,
                      ),
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: ChallengeColors.all[i].linear,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: AnimatedScale(
                          scale: i == _color ? 1 : 0,
                          duration: Dz.base,
                          curve: Dz.spring,
                          child: const DzIcon(
                            DzI.check,
                            size: 19,
                            color: Colors.white,
                            stroke: 2.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cta() {
    return DzButton(
      label: _editing ? 'Save changes' : 'Start challenge',
      icon: _editing ? DzI.check : DzI.flame,
      loading: _saving,
      gradient: _colors.linear,
      foreground: Colors.white,
      onTap: _title.text.trim().isEmpty ? null : _submit,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    final preview = ChallengePreviewCard(
      title: _title.text,
      emoji: _emoji,
      days: _days,
      colors: _colors,
      startLabel: _startLabel,
      reminderLabel: _reminder ? timeLabel(_minutes) : null,
    );

    final sections = <Widget>[
      _nameSection(),
      _iconSection(),
      _durationSection(),
      _whenSection(),
      _extrasSection(),
      _colourSection(),
    ];

    Widget list() => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < sections.length; i++) ...[
          Reveal(index: i + 1, child: sections[i]),
          const SizedBox(height: 14),
        ],
      ],
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final layout = DzLayout.fromWidth(box.maxWidth);
              final pad = layout.pagePadding;
              final wide = layout.isExpanded;

              final header = Padding(
                padding: EdgeInsets.fromLTRB(pad, 10, pad, 16),
                child: Row(
                  children: [
                    DzIconButton(
                      icon: DzI.back,
                      tooltip: 'Back',
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        _editing ? 'Edit challenge' : 'New challenge',
                        style: glassFont(
                          size: 26,
                          weight: FontWeight.w900,
                          color: p.textPrimary,
                          letterSpacing: -0.8,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              final Widget body;

              if (wide) {
                body = Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 420 + pad,
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(pad, 0, 0, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Reveal(child: preview),
                            const SizedBox(height: 18),
                            _cta(),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 28),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(0, 0, pad, 32),
                        child: list(),
                      ),
                    ),
                  ],
                );
              } else {
                body = Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(pad, 0, pad, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Reveal(child: preview),
                            const SizedBox(height: 16),
                            list(),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(pad, 8, pad, 12),
                      child: _cta(),
                    ),
                  ],
                );
              }

              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: layout.maxContentWidth),
                  child: Column(
                    children: [
                      header,
                      Expanded(child: body),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A card with a numbered header, used for each step of the form.
class _Section extends StatelessWidget {
  const _Section({
    required this.step,
    required this.title,
    required this.subtitle,
    required this.colors,
    required this.child,
  });

  final int step;
  final String title;
  final String subtitle;
  final ChallengeColors colors;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return DzCard(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AnimatedContainer(
                duration: Dz.slow,
                curve: Dz.curve,
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  gradient: colors.linear,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '$step',
                  style: glassFont(
                    size: 14,
                    weight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: glassFont(
                        size: 17,
                        weight: FontWeight.w900,
                        color: p.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: glassFont(
                        size: 12.5,
                        weight: FontWeight.w500,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

class _DurationTile extends StatelessWidget {
  const _DurationTile({
    required this.width,
    required this.big,
    required this.label,
    required this.selected,
    required this.colors,
    required this.onTap,
    this.enabled = true,
  });

  final bool enabled;
  final double width;
  final String big;
  final String label;
  final bool selected;
  final ChallengeColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return Opacity(
      opacity: enabled ? 1 : 0.35,
      child: TapScale(
      onTap: enabled
          ? () {
              Haptics.tap();
              onTap();
            }
          : null,
      hoverScale: 1.03,
      pressScale: 0.95,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: Dz.base,
        curve: Dz.curve,
        width: width,
        height: 78,
        decoration: BoxDecoration(
          gradient: selected ? colors.linear : null,
          color: selected ? null : p.chipFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? Colors.transparent : p.chipBorder,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: colors.end.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              big,
              style: glassFont(
                size: 26,
                weight: FontWeight.w900,
                color: selected ? Colors.white : p.textPrimary,
                letterSpacing: -0.8,
                height: 1.05,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: glassFont(
                size: 12,
                weight: FontWeight.w700,
                color: selected
                    ? Colors.white.withValues(alpha: 0.88)
                    : p.textSecondary,
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.onChanged,
    this.min = 1,
  });

  final int min;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: p.chipFill,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.chipBorder),
      ),
      child: Row(
        children: [
          DzIconButton(
            icon: DzI.minus,
            onTap: value > min ? () => onChanged(value - 1) : null,
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  '$value',
                  style: glassFont(
                    size: 28,
                    weight: FontWeight.w900,
                    color: p.textPrimary,
                    letterSpacing: -0.8,
                  ),
                ),
                Text(
                  value == 1 ? 'day' : 'days',
                  style: glassFont(
                    size: 12.5,
                    weight: FontWeight.w700,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          DzIconButton(
            icon: DzI.plus,
            onTap: value < 365 ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}
