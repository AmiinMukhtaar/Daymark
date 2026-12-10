import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_selector/file_selector.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/database/local_database.dart';
import 'photo_storage_service.dart';

/// Backs everything up into one zip file (data plus photos) and restores it.
/// The zip is shared with the system share sheet, so the user can save it to
/// Google Drive, Files, email or another phone.
class BackupService {
  static const String dataEntry = 'daymark_data.json';
  static const String photosPrefix = 'photos/';

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// Builds the backup file and opens the share sheet.
  static Future<void> backupAndShare(DaymarkData data) async {
    final archive = Archive();

    final json = utf8.encode(jsonEncode(data.toJson()));
    archive.addFile(ArchiveFile(dataEntry, json.length, json));

    for (final c in data.checkIns) {
      final file = PhotoStorageService.instance.fileFor(c.photo);
      if (!await file.exists()) continue;

      final bytes = await file.readAsBytes();
      final name = '$photosPrefix${c.photo.replaceAll('\\', '/')}';
      archive.addFile(ArchiveFile(name, bytes.length, bytes));
    }

    final encoded = ZipEncoder().encode(archive);
    if (encoded == null) {
      throw Exception('Could not create the backup file.');
    }

    final dir = await getTemporaryDirectory();
    final now = DateTime.now();
    final stamp = '${now.year}${_two(now.month)}${_two(now.day)}';
    final out = File(p.join(dir.path, 'daymark-backup-$stamp.zip'));
    await out.writeAsBytes(encoded, flush: true);

    await Share.shareXFiles(
      [XFile(out.path)],
      text: 'Daymark backup',
      subject: 'Daymark backup',
    );
  }

  /// Lets the user pick a backup file and restores it. Returns the restored
  /// data, or null if the user cancelled. Throws a [FormatException] when
  /// the file is not a Daymark backup.
  static Future<DaymarkData?> pickAndRestore() async {
    const group = XTypeGroup(
      label: 'Daymark backup',
      extensions: ['zip'],
      mimeTypes: ['application/zip'],
    );

    final picked = await openFile(acceptedTypeGroups: [group]);
    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);

    ArchiveFile? dataFile;
    for (final f in archive) {
      if (f.isFile && f.name == dataEntry) dataFile = f;
    }

    if (dataFile == null) {
      throw const FormatException('This is not a Daymark backup.');
    }

    final map =
        jsonDecode(utf8.decode(dataFile.content as List<int>))
            as Map<String, dynamic>;
    final data = DaymarkData.fromJson(map);

    // Replace the photos with the ones from the backup.
    final root = PhotoStorageService.instance.root;
    if (await root.exists()) await root.delete(recursive: true);
    await root.create(recursive: true);

    for (final f in archive) {
      if (!f.isFile || !f.name.startsWith(photosPrefix)) continue;

      final rel = f.name.substring(photosPrefix.length);
      if (rel.isEmpty || rel.contains('..')) continue;

      final out = File(p.join(root.path, rel));
      await out.parent.create(recursive: true);
      await out.writeAsBytes(f.content as List<int>, flush: true);
    }

    return data;
  }
}
