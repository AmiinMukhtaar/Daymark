import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/utils/haptics.dart';
import '../../services/photo_storage_service.dart';

/// What the camera screen gives back.
class CameraOutcome {
  const CameraOutcome({this.file, this.useGallery = false});

  /// The photo that was taken.
  final XFile? file;

  /// The camera was not available (or the user asked for the gallery).
  final bool useGallery;
}

/// A live camera with a faint copy of the previous photo on top, so every
/// daily shot lines up with the last one.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key, this.ghostPath, this.title = 'Take your photo'});

  /// Relative path of the photo to show as a ghost, or null.
  final String? ghostPath;
  final String title;

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  List<CameraDescription> _cameras = const [];
  CameraController? _controller;
  int _cameraIndex = 0;
  bool _loading = true;
  bool _taking = false;
  String? _error;

  bool _ghostOn = true;
  double _ghostOpacity = 0.35;
  bool _gridOn = false;
  FlashMode _flash = FlashMode.off;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ghostOn = widget.ghostPath != null;
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed) {
      _open(_cameraIndex);
    }
  }

  Future<void> _start() async {
    try {
      _cameras = await availableCameras();

      if (_cameras.isEmpty) {
        _fallToGallery();
        return;
      }

      // Back camera first.
      final back = _cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      await _open(back < 0 ? 0 : back);
    } catch (_) {
      _fallToGallery();
    }
  }

  Future<void> _open(int index) async {
    final old = _controller;
    final controller = CameraController(
      _cameras[index],
      ResolutionPreset.high,
      enableAudio: false,
    );

    try {
      await controller.initialize();
      await controller.setFlashMode(_flash);
    } on CameraException catch (e) {
      await controller.dispose();
      if (!mounted) return;

      if (e.code.toLowerCase().contains('permission')) {
        setState(() {
          _loading = false;
          _error = 'Camera permission was denied. Allow it in your phone settings, or use the gallery.';
        });
      } else {
        _fallToGallery();
      }
      return;
    }

    if (!mounted) {
      await controller.dispose();
      return;
    }

    setState(() {
      _controller = controller;
      _cameraIndex = index;
      _loading = false;
      _error = null;
    });

    await old?.dispose();
  }

  void _fallToGallery() {
    if (!mounted) return;
    Navigator.of(context).pop(const CameraOutcome(useGallery: true));
  }

  Future<void> _flip() async {
    if (_cameras.length < 2) return;
    Haptics.tap();
    setState(() => _loading = true);
    await _open((_cameraIndex + 1) % _cameras.length);
  }

  Future<void> _toggleFlash() async {
    final controller = _controller;
    if (controller == null) return;

    final next = _flash == FlashMode.off ? FlashMode.auto : (_flash == FlashMode.auto ? FlashMode.always : FlashMode.off);
    Haptics.tap();

    try {
      await controller.setFlashMode(next);
      if (mounted) setState(() => _flash = next);
    } catch (_) {}
  }

  Future<void> _shoot() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _taking) return;

    setState(() => _taking = true);
    Haptics.medium();

    try {
      final file = await controller.takePicture();
      if (!mounted) return;
      Navigator.of(context).pop(CameraOutcome(file: file));
    } catch (_) {
      if (!mounted) return;
      setState(() => _taking = false);
      DzToast.show(context, 'Could not take the photo. Please try again.', error: true);
    }
  }

  String get _flashLabel => _flash == FlashMode.off
      ? 'Flash off'
      : (_flash == FlashMode.auto ? 'Flash auto' : 'Flash on');

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final ready = controller != null && controller.value.isInitialized;

    final ghostFile = widget.ghostPath == null
        ? null
        : PhotoStorageService.instance.fileFor(widget.ghostPath!);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  _RoundButton(
                    icon: DzI.close,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: glassFont(
                        size: 17,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  _Pill(
                    label: _flashLabel,
                    onTap: ready ? _toggleFlash : null,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: ColoredBox(
                    color: const Color(0xFF111114),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (ready)
                          FittedBox(
                            fit: BoxFit.cover,
                            clipBehavior: Clip.hardEdge,
                            child: SizedBox(
                              width: controller.value.previewSize?.height ?? 1080,
                              height: controller.value.previewSize?.width ?? 1440,
                              child: CameraPreview(controller),
                            ),
                          )
                        else if (_error != null)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(28),
                              child: Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: glassFont(
                                  size: 14.5,
                                  weight: FontWeight.w600,
                                  color: Colors.white70,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          )
                        else if (_loading)
                          const Center(
                            child: CircularProgressIndicator(color: Colors.white),
                          ),
                        if (ready && ghostFile != null && _ghostOn)
                          IgnorePointer(
                            child: Opacity(
                              opacity: _ghostOpacity,
                              child: Image.file(
                                ghostFile,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                                errorBuilder: (_, _, _) => const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        if (ready && _gridOn)
                          const IgnorePointer(
                            child: CustomPaint(painter: _GridPainter()),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (ghostFile != null && _ghostOn)
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 10, 28, 0),
                child: Row(
                  children: [
                    Text(
                      'Ghost',
                      style: glassFont(
                        size: 12.5,
                        weight: FontWeight.w800,
                        color: Colors.white70,
                      ),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: Colors.white,
                          inactiveTrackColor: Colors.white24,
                          thumbColor: Colors.white,
                          overlayColor: Colors.white12,
                        ),
                        child: Slider(
                          value: _ghostOpacity,
                          min: 0.1,
                          max: 0.8,
                          onChanged: (v) => setState(() => _ghostOpacity = v),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      _RoundButton(
                        icon: DzI.photo,
                        onTap: () => Navigator.of(context).pop(
                          const CameraOutcome(useGallery: true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _RoundButton(
                        icon: DzI.grid,
                        active: _gridOn,
                        onTap: () => setState(() => _gridOn = !_gridOn),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: _shoot,
                    child: AnimatedContainer(
                      duration: Dz.fast,
                      width: 78,
                      height: 78,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3.5),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _taking ? Colors.white54 : Colors.white,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      if (ghostFile != null) ...[
                        _RoundButton(
                          icon: DzI.sparkle,
                          active: _ghostOn,
                          onTap: () => setState(() => _ghostOn = !_ghostOn),
                        ),
                        const SizedBox(width: 10),
                      ],
                      _RoundButton(
                        icon: DzI.flip,
                        onTap: _cameras.length > 1 ? _flip : null,
                      ),
                    ],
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

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap, this.active = false});

  final DzI icon;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              Haptics.tap();
              onTap!();
            },
      child: AnimatedContainer(
        duration: Dz.fast,
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.white.withValues(alpha: 0.16),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
        ),
        alignment: Alignment.center,
        child: DzIcon(
          icon,
          size: 22,
          color: active
              ? Colors.black
              : Colors.white.withValues(alpha: onTap == null ? 0.35 : 1),
          stroke: 1.9,
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
        ),
        child: Text(
          label,
          style: glassFont(
            size: 12.5,
            weight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..strokeWidth = 1;

    for (var i = 1; i < 3; i++) {
      canvas.drawLine(
        Offset(size.width * i / 3, 0),
        Offset(size.width * i / 3, size.height),
        paint,
      );
      canvas.drawLine(
        Offset(0, size.height * i / 3),
        Offset(size.width, size.height * i / 3),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => false;
}
