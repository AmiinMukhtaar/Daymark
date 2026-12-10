import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/models/challenge.dart';
import '../data/models/check_in.dart';
import 'photo_storage_service.dart';

/// Makes a picture of your progress (a photo collage or a before and after)
/// and opens the share sheet.
abstract final class ShareService {
  static const double _w = 1080;

  static Future<ui.Image> _load(String relative, int width) async {
    final bytes = await PhotoStorageService.instance.fileFor(relative).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: width);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  static void _cover(Canvas canvas, ui.Image img, Rect dst, double radius) {
    final srcAspect = img.width / img.height;
    final dstAspect = dst.width / dst.height;

    final Rect src;
    if (srcAspect > dstAspect) {
      final w = img.height * dstAspect;
      src = Rect.fromLTWH((img.width - w) / 2, 0, w, img.height.toDouble());
    } else {
      final h = img.width / dstAspect;
      src = Rect.fromLTWH(0, (img.height - h) / 2, img.width.toDouble(), h);
    }

    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(dst, Radius.circular(radius)));
    canvas.drawImageRect(img, src, dst, Paint()..filterQuality = FilterQuality.medium);
    canvas.restore();
  }

  static double _text(
    Canvas canvas,
    String text,
    Offset at, {
    required double size,
    FontWeight weight = FontWeight.w700,
    Color color = Colors.white,
    double maxWidth = 960,
    TextAlign align = TextAlign.left,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: size, fontWeight: weight, color: color, height: 1.15),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);

    tp.paint(canvas, at);
    return tp.height;
  }

  static void _badge(Canvas canvas, String text, Offset at) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final rect = Rect.fromLTWH(at.dx, at.dy, tp.width + 20, tp.height + 10);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(14)),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
    tp.paint(canvas, Offset(at.dx + 10, at.dy + 5));
  }

  static void _background(Canvas canvas, double h, Color a, Color b) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, _w, h),
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(_w, h), [a, b]),
    );
  }

  static Future<File> _save(ui.Picture picture, double h, String name) async {
    final image = await picture.toImage(_w.toInt(), h.toInt());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw Exception('Could not create the image.');

    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, name));
    await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
    return file;
  }

  /// Every photo in one grid, with the challenge name on top.
  static Future<File> buildCollage(
    Challenge challenge,
    List<CheckIn> items,
    Color start,
    Color end,
  ) async {
    final sorted = [...items]..sort((a, b) => a.dayNumber.compareTo(b.dayNumber));

    // Up to 36 photos, spread evenly when there are more.
    var shown = sorted;
    if (sorted.length > 36) {
      shown = [
        for (var i = 0; i < 36; i++) sorted[(i * (sorted.length - 1) / 35).round()],
      ];
    }

    final n = shown.length;
    final cols = n <= 4 ? 2 : (n <= 9 ? 3 : (n <= 16 ? 4 : (n <= 25 ? 5 : 6)));
    const margin = 48.0;
    const gap = 14.0;
    final cellW = (_w - margin * 2 - gap * (cols - 1)) / cols;
    final cellH = cellW * 1.25;
    final rows = (n / cols).ceil();

    const headerH = 250.0;
    const footerH = 120.0;
    final height = headerH + rows * cellH + (rows - 1) * gap + footerH;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    _background(canvas, height, start, end);

    _text(canvas, '${challenge.emoji}  ${challenge.title}', const Offset(margin, 70), size: 62, weight: FontWeight.w900);
    _text(
      canvas,
      '${challenge.totalDays} days · ${items.length} photos',
      const Offset(margin, 152),
      size: 34,
      weight: FontWeight.w600,
      color: Colors.white.withValues(alpha: 0.85),
    );

    for (var i = 0; i < n; i++) {
      final col = i % cols;
      final row = i ~/ cols;
      final dst = Rect.fromLTWH(
        margin + col * (cellW + gap),
        headerH + row * (cellH + gap),
        cellW,
        cellH,
      );

      final img = await _load(shown[i].photo, (cellW * 1.4).toInt());
      _cover(canvas, img, dst, 22);
      img.dispose();
      _badge(canvas, 'Day ${shown[i].dayNumber}', Offset(dst.left + 12, dst.top + 12));
    }

    _text(
      canvas,
      'Made with Daymark',
      Offset(0, height - 86),
      size: 30,
      weight: FontWeight.w800,
      color: Colors.white.withValues(alpha: 0.8),
      maxWidth: _w,
      align: TextAlign.center,
    );

    return _save(recorder.endRecording(), height, 'daymark-collage.png');
  }

  /// The first and the latest photo side by side.
  static Future<File> buildBeforeAfter(
    Challenge challenge,
    CheckIn before,
    CheckIn after,
    Color start,
    Color end,
  ) async {
    const margin = 48.0;
    const gap = 24.0;
    final cellW = (_w - margin * 2 - gap) / 2;
    final cellH = cellW * 1.45;
    const headerH = 230.0;
    const footerH = 160.0;
    final height = headerH + cellH + footerH;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    _background(canvas, height, start, end);

    _text(canvas, '${challenge.emoji}  ${challenge.title}', const Offset(margin, 64), size: 60, weight: FontWeight.w900);
    _text(
      canvas,
      'Day ${before.dayNumber} to day ${after.dayNumber}',
      const Offset(margin, 144),
      size: 34,
      weight: FontWeight.w600,
      color: Colors.white.withValues(alpha: 0.85),
    );

    final left = Rect.fromLTWH(margin, headerH, cellW, cellH);
    final right = Rect.fromLTWH(margin + cellW + gap, headerH, cellW, cellH);

    final a = await _load(before.photo, (cellW * 1.4).toInt());
    _cover(canvas, a, left, 28);
    a.dispose();

    final b = await _load(after.photo, (cellW * 1.4).toInt());
    _cover(canvas, b, right, 28);
    b.dispose();

    _badge(canvas, 'Day ${before.dayNumber}', Offset(left.left + 16, left.top + 16));
    _badge(canvas, 'Day ${after.dayNumber}', Offset(right.left + 16, right.top + 16));

    _text(
      canvas,
      'Made with Daymark',
      Offset(0, height - 100),
      size: 30,
      weight: FontWeight.w800,
      color: Colors.white.withValues(alpha: 0.8),
      maxWidth: _w,
      align: TextAlign.center,
    );

    return _save(recorder.endRecording(), height, 'daymark-before-after.png');
  }

  static Future<void> share(File file, String text) async {
    await Share.shareXFiles([XFile(file.path)], text: text);
  }
}
