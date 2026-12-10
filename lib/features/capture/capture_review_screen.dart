import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/elements/mood_picker.dart';
import '../../core/elements/reveal.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/haptics.dart';
import '../../data/repositories/daymark_store.dart';
import '../../services/photo_storage_service.dart';
import '../../services/streak_service.dart';
import '../celebration/celebration_screen.dart';
import 'capture_flow.dart';

class CaptureReviewScreen extends ConsumerStatefulWidget {
  const CaptureReviewScreen({
    super.key,
    required this.challengeId,
    required this.dayNumber,
    required this.file,
  });

  final String challengeId;
  final int dayNumber;
  final XFile file;

  @override
  ConsumerState<CaptureReviewScreen> createState() =>
      _CaptureReviewScreenState();
}

class _CaptureReviewScreenState extends ConsumerState<CaptureReviewScreen> {
  final TextEditingController _note = TextEditingController();
  final TextEditingController _metric = TextEditingController();
  int? _mood;
  late XFile _file = widget.file;
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    _metric.dispose();
    super.dispose();
  }

  Future<void> _retake({bool gallery = false}) async {
    final next = await CaptureFlow.pick(
      context,
      gallery: gallery,
      ghostPath: CaptureFlow.ghostFor(
        ref.read(daymarkStoreProvider),
        widget.challengeId,
        widget.dayNumber,
      ),
      title: 'Day ${widget.dayNumber}',
    );
    if (next == null || !mounted) return;
    setState(() => _file = next);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);

    final navigator = Navigator.of(context);
    final store = ref.read(daymarkStoreProvider.notifier);

    try {
      final relative = await PhotoStorageService.instance.save(
        source: _file,
        challengeId: widget.challengeId,
        dayNumber: widget.dayNumber,
      );

      await store.addCheckIn(
        challengeId: widget.challengeId,
        dayNumber: widget.dayNumber,
        photo: relative,
        note: _note.text,
        mood: _mood,
        metric: double.tryParse(_metric.text.trim().replaceAll(',', '.')),
      );

      final data = ref.read(daymarkStoreProvider);
      final challenge = data.challenges.firstWhere(
        (c) => c.id == widget.challengeId,
      );
      final stats = StreakService.compute(challenge, data.checkIns);

      Haptics.success();

      final milestone = StreakService.milestoneAfterPhoto(stats);

      if (stats.completed) {
        navigator.pushReplacement(
          dzRoute(CelebrationScreen(challengeId: widget.challengeId)),
        );
      } else if (milestone != null) {
        navigator.pushReplacement(
          dzRoute(
            CelebrationScreen(
              challengeId: widget.challengeId,
              title: milestone.title,
              message: milestone.message,
            ),
          ),
        );
      } else {
        navigator.pop();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      DzToast.show(
        context,
        'Could not save the photo. Please try again.',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final data = ref.watch(daymarkStoreProvider);
    final matches = data.challenges.where((c) => c.id == widget.challengeId);
    final challenge = matches.isEmpty ? null : matches.first;
    final date = challenge == null
        ? DateTime.now()
        : addDays(challenge.startDate, widget.dayNumber - 1);

    final preview = ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: p.chipFill),
          Image.file(
            File(_file.path),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Center(
              child: DzIcon(DzI.photo, size: 40, color: p.textSecondary),
            ),
          ),
        ],
      ),
    );

    final panel = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Day ${widget.dayNumber}',
          style: glassFont(
            size: 30,
            weight: FontWeight.w900,
            color: p.textPrimary,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${challenge?.emoji ?? ''} ${challenge?.title ?? ''} · ${shortDate(date)}'
              .trim(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: glassFont(
            size: 14,
            weight: FontWeight.w600,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 18),
        DzTextField(
          controller: _note,
          label: 'Note (optional)',
          hint: 'How did today go?',
          maxLength: 140,
        ),
        const SizedBox(height: 14),
        MoodPicker(value: _mood, onChanged: (v) => setState(() => _mood = v)),
        if (challenge != null && challenge.hasMetric) ...[
          const SizedBox(height: 14),
          DzTextField(
            controller: _metric,
            label:
                '${challenge.metricName}${(challenge.metricUnit ?? '').isEmpty ? '' : ' (${challenge.metricUnit})'}',
            hint: 'For example 72.5',
            maxLength: 8,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textCapitalization: TextCapitalization.none,
          ),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: DzButton(
                label: 'Retake',
                icon: DzI.camera,
                kind: DzButtonKind.secondary,
                onTap: _saving ? null : () => _retake(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: DzButton(
                label: 'Save photo',
                icon: DzI.check,
                loading: _saving,
                onTap: _save,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        DzButton(
          label: 'Choose from gallery instead',
          kind: DzButtonKind.ghost,
          height: 44,
          onTap: _saving ? null : () => _retake(gallery: true),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final wide = box.maxWidth >= 820;

              final top = Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                child: Row(
                  children: [
                    DzIconButton(
                      icon: DzI.close,
                      tooltip: 'Close',
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      'Review your photo',
                      style: glassFont(
                        size: 20,
                        weight: FontWeight.w900,
                        color: p.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
              );

              if (wide) {
                return Column(
                  children: [
                    top,
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(flex: 5, child: Reveal(child: preview)),
                            const SizedBox(width: 28),
                            SizedBox(
                              width: 400,
                              child: Center(
                                child: SingleChildScrollView(
                                  child: Reveal(index: 1, child: panel),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              }

              return Column(
                children: [
                  top,
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Reveal(child: preview),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: box.maxHeight * 0.55),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                      child: Reveal(index: 1, child: panel),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
