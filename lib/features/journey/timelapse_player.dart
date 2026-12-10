import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../services/photo_storage_service.dart';

/// Plays a challenge's photos one after another, like a flip book.
class TimelapsePlayer extends StatefulWidget {
  const TimelapsePlayer({super.key, required this.photos, required this.labels});

  final List<String> photos;
  final List<String> labels;

  @override
  State<TimelapsePlayer> createState() => _TimelapsePlayerState();
}

class _TimelapsePlayerState extends State<TimelapsePlayer> {
  int _index = 0;
  bool _playing = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    _timer = Timer.periodic(const Duration(milliseconds: 420), (_) {
      if (!mounted || !_playing || widget.photos.length < 2) return;

      final next = (_index + 1) % widget.photos.length;

      // Warm up the frame after this one so playback never stutters.
      precacheImage(_provider((next + 1) % widget.photos.length), context);

      setState(() => _index = next);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  ImageProvider _provider(int i) => ResizeImage(
    FileImage(PhotoStorageService.instance.fileFor(widget.photos[i])),
    width: 720,
  );

  @override
  Widget build(BuildContext context) {
    if (widget.photos.isEmpty) return const SizedBox.shrink();

    final index = _index >= widget.photos.length ? 0 : _index;
    final progress = (index + 1) / widget.photos.length;

    return AspectRatio(
      aspectRatio: 3 / 4,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image(
              image: _provider(index),
              fit: BoxFit.cover,
              gaplessPlayback: true,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.center,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.6),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        widget.labels[index],
                        style: glassFont(
                          size: 18,
                          weight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _playing = !_playing),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: DzIcon(
                            _playing ? DzI.pause : DzI.play,
                            size: 20,
                            color: Colors.white,
                            stroke: 2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      height: 4,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: ColoredBox(
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor: progress,
                            child: const ColoredBox(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
