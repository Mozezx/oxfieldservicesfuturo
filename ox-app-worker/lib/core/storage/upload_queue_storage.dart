import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Copies capture files from temp camera storage into app documents so the
/// outbox can upload after the preview route is disposed or the app restarts.
class UploadQueueStorage {
  UploadQueueStorage._();

  static const _subDir = 'upload_queue';

  static Future<Directory> _queueDir() async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(root.path, _subDir));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Returns a new path under [upload_queue/] with a unique name.
  static Future<String> stageFromSource(String sourcePath) async {
    final src = File(sourcePath);
    if (!await src.exists()) {
      throw StateError('Ficheiro de origem não existe: $sourcePath');
    }
    final ext = p.extension(sourcePath).isEmpty ? '.bin' : p.extension(sourcePath);
    final name =
        '${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(1 << 20)}$ext';
    final dir = await _queueDir();
    final destPath = p.join(dir.path, name);
    await src.copy(destPath);
    return destPath;
  }

  static Future<void> deleteIfQueued(String? path) async {
    if (path == null || path.isEmpty) return;
    if (!path.contains(_subDir)) return;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
