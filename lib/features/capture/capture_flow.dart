import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../data/database/local_database.dart';
import '../../data/models/challenge.dart';
import '../../data/models/check_in.dart';
import '../../data/repositories/daymark_store.dart';
import '../../services/streak_service.dart';
import 'camera_screen.dart';
import 'capture_review_screen.dart';

/// "Take today's photo": opens the camera (with a faint ghost of the last
/// photo to line the shot up), then a review screen where it is saved.
abstract final class CaptureFlow {
  static final ImagePicker _picker = ImagePicker();

  /// The in-app camera runs on phones. Other platforms use the gallery.
  static bool get _cameraSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// The most recent photo from an earlier day, used as the ghost.
  static String? ghostFor(DaymarkData data, String challengeId, int day) {
    CheckIn? best;

    for (final c in data.checkIns) {
      if (c.challengeId == challengeId &&
          c.dayNumber < day &&
          (best == null || c.dayNumber > best.dayNumber)) {
        best = c;
      }
    }

    return best?.photo;
  }

  /// Camera first. If the camera is not available, or the user taps the
  /// gallery button, it uses the photo gallery.
  static Future<XFile?> pick(
    BuildContext context, {
    bool gallery = false,
    String? ghostPath,
    String title = 'Take your photo',
  }) async {
    if (!gallery && _cameraSupported) {
      final outcome = await Navigator.of(context).push<CameraOutcome>(
        dzRoute<CameraOutcome>(CameraScreen(ghostPath: ghostPath, title: title)),
      );

      // Closed without a photo.
      if (outcome == null) return null;
      if (outcome.file != null) return outcome.file;
    }

    try {
      return await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1800,
        imageQuality: 90,
      );
    } catch (_) {
      return null;
    }
  }

  /// Adds a photo to a day that was missed (or any past day), from the
  /// camera or the gallery.
  static Future<void> startForDay(
    BuildContext context,
    WidgetRef ref,
    Challenge challenge,
    int day,
  ) async {
    final navigator = Navigator.of(context);

    final useCamera = await showDzSheet<bool>(
      context,
      builder: (ctx) => _SourceSheet(day: day),
    );
    if (useCamera == null) return;

    if (!context.mounted) return;

    final file = await pick(
      context,
      gallery: !useCamera,
      ghostPath: ghostFor(ref.read(daymarkStoreProvider), challenge.id, day),
      title: 'Day $day',
    );
    if (file == null) return;

    navigator.push(
      dzRoute(
        CaptureReviewScreen(
          challengeId: challenge.id,
          dayNumber: day,
          file: file,
        ),
      ),
    );
  }

  static Future<void> start(
    BuildContext context,
    WidgetRef ref,
    Challenge challenge,
  ) async {
    final navigator = Navigator.of(context);
    final data = ref.read(daymarkStoreProvider);
    final stats = StreakService.compute(challenge, data.checkIns);

    if (!stats.canCapture) {
      DzToast.show(
        context,
        stats.doneToday
            ? "Today's photo is already saved."
            : "This challenge isn't open for photos right now.",
        icon: DzI.sparkle,
      );
      return;
    }

    final file = await pick(
      context,
      ghostPath: ghostFor(data, challenge.id, stats.rawDay),
      title: 'Day ${stats.rawDay}',
    );
    if (file == null) return;

    navigator.push(
      dzRoute(
        CaptureReviewScreen(
          challengeId: challenge.id,
          dayNumber: stats.rawDay,
          file: file,
        ),
      ),
    );
  }
}

class _SourceSheet extends StatelessWidget {
  const _SourceSheet({required this.day});

  final int day;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    Widget option(DzI icon, String title, String subtitle, bool camera) {
      return DzCard(
        onTap: () => Navigator.pop(context, camera),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: p.textPrimary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(15),
              ),
              alignment: Alignment.center,
              child: DzIcon(icon, size: 23, color: p.textPrimary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: glassFont(
                      size: 15.5,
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
            DzIcon(DzI.chevron, size: 20, color: p.textSecondary),
          ],
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Add a photo for day $day',
          style: glassFont(
            size: 21,
            weight: FontWeight.w900,
            color: p.textPrimary,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Take one now or pick one you already have.',
          style: glassFont(
            size: 13.5,
            weight: FontWeight.w500,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        option(DzI.photo, 'Choose from gallery', 'Use a photo from that day', false),
        const SizedBox(height: 10),
        option(DzI.camera, 'Take a photo', 'Open the camera', true),
      ],
    );
  }
}
