import 'dart:io';

import 'package:image_picker/image_picker.dart' show XFile;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Keeps every daily photo in the app's private folder, one sub-folder per
/// challenge. Check-ins only store the short relative path.
class PhotoStorageService {
  PhotoStorageService._();

  static final PhotoStorageService instance = PhotoStorageService._();

  late Directory _root;

  Future<void> init() async {
    final docs = await getApplicationDocumentsDirectory();
    _root = Directory(p.join(docs.path, 'daymark_photos'));
    await _root.create(recursive: true);
  }

  /// The folder that holds every photo.
  Directory get root => _root;

  File fileFor(String relativePath) => File(p.join(_root.path, relativePath));

  /// Copies [source] into the app folder and returns its relative path.
  Future<String> save({
    required XFile source,
    required String challengeId,
    required int dayNumber,
  }) async {
    final dir = Directory(p.join(_root.path, challengeId));
    await dir.create(recursive: true);

    var ext = p.extension(source.path).toLowerCase();
    if (ext.isEmpty) ext = '.jpg';

    // The timestamp makes every file name new, so Flutter never shows an
    // older cached picture after a retake.
    final name = 'day_${dayNumber}_${DateTime.now().millisecondsSinceEpoch}$ext';
    final relative = p.join(challengeId, name);

    await source.saveTo(p.join(_root.path, relative));
    return relative;
  }

  Future<void> delete(String relativePath) async {
    try {
      final file = fileFor(relativePath);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  Future<void> deleteChallenge(String challengeId) async {
    try {
      final dir = Directory(p.join(_root.path, challengeId));
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }
}
