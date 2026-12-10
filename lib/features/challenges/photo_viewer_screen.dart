import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/elements/mood_picker.dart';
import '../../core/elements/photo_image.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/format_utils.dart';
import '../../data/models/challenge.dart';
import '../../data/models/check_in.dart';
import '../../data/repositories/daymark_store.dart';

/// Swipe through every photo of a challenge, pinch to zoom.
class PhotoViewerScreen extends ConsumerStatefulWidget {
  const PhotoViewerScreen({
    super.key,
    required this.challengeId,
    required this.initialDay,
  });

  final String challengeId;
  final int initialDay;

  @override
  ConsumerState<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends ConsumerState<PhotoViewerScreen> {
  late final PageController _controller;
  late int _page;

  List<CheckIn> _items() {
    final list = ref
        .read(daymarkStoreProvider)
        .checkIns
        .where((c) => c.challengeId == widget.challengeId)
        .toList()
      ..sort((a, b) => a.dayNumber.compareTo(b.dayNumber));
    return list;
  }

  @override
  void initState() {
    super.initState();

    final items = _items();
    final index = items.indexWhere((c) => c.dayNumber == widget.initialDay);
    _page = index < 0 ? 0 : index;
    _controller = PageController(initialPage: _page);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _delete(CheckIn item) async {
    final ok = await DzConfirm.show(
      context,
      title: 'Delete this photo?',
      message:
          'Day ${item.dayNumber} will become empty. If it is still today, you can take a new photo.',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (!ok || !mounted) return;

    final remaining = _items().length - 1;
    final navigator = Navigator.of(context);

    await ref.read(daymarkStoreProvider.notifier).removeCheckIn(item.id);

    if (remaining <= 0) navigator.pop();
  }

  Future<void> _editDetails(CheckIn item, Challenge? challenge) async {
    final note = TextEditingController(text: item.note);
    final metric = TextEditingController(
      text: item.metric == null ? '' : formatNumber(item.metric!),
    );
    int? mood = item.mood;

    final saved = await showDzSheet<bool>(
      context,
      builder: (ctx) {
        final p = GlassPalette.of(ctx);

        return StatefulBuilder(
          builder: (ctx, setSheet) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Day ${item.dayNumber}',
                style: glassFont(
                  size: 21,
                  weight: FontWeight.w900,
                  color: p.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 14),
              DzTextField(
                controller: note,
                label: 'Note',
                hint: 'How did this day go?',
                maxLength: 140,
                maxLines: 3,
              ),
              const SizedBox(height: 14),
              MoodPicker(
                value: mood,
                onChanged: (v) => setSheet(() => mood = v),
              ),
              if (challenge != null && challenge.hasMetric) ...[
                const SizedBox(height: 14),
                DzTextField(
                  controller: metric,
                  label:
                      '${challenge.metricName}${(challenge.metricUnit ?? '').isEmpty ? '' : ' (${challenge.metricUnit})'}',
                  hint: 'For example 72.5',
                  maxLength: 8,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textCapitalization: TextCapitalization.none,
                ),
              ],
              const SizedBox(height: 16),
              DzButton(
                label: 'Save',
                icon: DzI.check,
                onTap: () => Navigator.pop(ctx, true),
              ),
            ],
          ),
        );
      },
    );

    if (saved == true && mounted) {
      await ref
          .read(daymarkStoreProvider.notifier)
          .updateDetails(
            item.id,
            note: note.text,
            mood: mood,
            metric: double.tryParse(metric.text.trim().replaceAll(',', '.')),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(daymarkStoreProvider);
    final items = data.checkIns
        .where((c) => c.challengeId == widget.challengeId)
        .toList()
      ..sort((a, b) => a.dayNumber.compareTo(b.dayNumber));

    if (items.isEmpty) {
      return const Scaffold(backgroundColor: Colors.black);
    }

    final index = math.min(_page, items.length - 1);
    final current = items[index];

    final owners = data.challenges.where((c) => c.id == widget.challengeId);
    final challenge = owners.isEmpty ? null : owners.first;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: items.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) => InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Center(
                child: PhotoImage(
                  path: items[i].photo,
                  cacheWidth: 1600,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    _ViewerButton(
                      icon: DzI.close,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const Spacer(),
                    Text(
                      '${index + 1} / ${items.length}',
                      style: glassFont(
                        size: 13,
                        weight: FontWeight.w800,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              ignoring: false,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.78),
                    ],
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 40, 16, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Day ${current.dayNumber}',
                                style: glassFont(
                                  size: 26,
                                  weight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: -0.6,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                longDate(current.date),
                                style: glassFont(
                                  size: 13.5,
                                  weight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.75),
                                ),
                              ),
                              if (current.mood != null || current.metric != null) ...[
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (current.mood != null)
                                      Text(
                                        moodEmoji(current.mood)!,
                                        style: const TextStyle(fontSize: 20),
                                      ),
                                    if (current.mood != null &&
                                        current.metric != null)
                                      const SizedBox(width: 12),
                                    if (current.metric != null)
                                      Text(
                                        '${challenge?.metricName ?? 'Value'}: ${formatNumber(current.metric!)}${(challenge?.metricUnit ?? '').isEmpty ? '' : ' ${challenge!.metricUnit}'}',
                                        style: glassFont(
                                          size: 14,
                                          weight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                              if (current.note.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  current.note,
                                  style: glassFont(
                                    size: 14.5,
                                    weight: FontWeight.w500,
                                    color: Colors.white,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        _ViewerButton(
                          icon: DzI.edit,
                          onTap: () => _editDetails(current, challenge),
                        ),
                        const SizedBox(width: 10),
                        _ViewerButton(
                          icon: DzI.trash,
                          onTap: () => _delete(current),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewerButton extends StatelessWidget {
  const _ViewerButton({required this.icon, required this.onTap});

  final DzI icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapScale(
      onTap: onTap,
      hoverScale: 1.08,
      pressScale: 0.9,
      borderRadius: BorderRadius.circular(23),
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
        ),
        alignment: Alignment.center,
        child: DzIcon(icon, size: 22, color: Colors.white, stroke: 1.9),
      ),
    );
  }
}
