import 'package:flutter/material.dart';

import '../../services/photo_storage_service.dart';
import 'glass_kit.dart';
import 'icons.dart';

/// Shows a photo saved by [PhotoStorageService] from its relative [path].
/// [cacheWidth] keeps memory low for thumbnails.
class PhotoImage extends StatelessWidget {
  const PhotoImage({
    super.key,
    required this.path,
    this.cacheWidth = 600,
    this.fit = BoxFit.cover,
  });

  final String path;
  final int? cacheWidth;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final file = PhotoStorageService.instance.fileFor(path);

    return Image.file(
      file,
      fit: fit,
      cacheWidth: cacheWidth,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => ColoredBox(
        color: p.chipFill,
        child: Center(child: DzIcon(DzI.photo, color: p.textSecondary)),
      ),
    );
  }
}
