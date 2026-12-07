import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// 本地文件存储：简历库、头像、导出临时文件。
class StorageService {
  Future<Directory> _root() => getApplicationDocumentsDirectory();

  Future<File> _libraryFile() async {
    final dir = await _root();
    return File('${dir.path}/library.json');
  }

  Future<Map<String, dynamic>?> readLibrary() async {
    try {
      final file = await _libraryFile();
      if (!await file.exists()) return null;
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      return decoded is Map ? decoded.cast<String, dynamic>() : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> writeLibrary(Map<String, dynamic> data) async {
    final file = await _libraryFile();
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(jsonEncode(data), flush: true);
    try {
      await tmp.rename(file.path);
    } catch (_) {
      // 某些文件系统不支持覆盖重命名，退化为直接写入。
      await file.writeAsString(jsonEncode(data), flush: true);
      await tmp.delete();
    }
  }

  Future<String> saveAsset(List<int> bytes, String extension) async {
    final root = await _root();
    final dir = Directory('${root.path}/assets');
    await dir.create(recursive: true);
    final safeExt = extension.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    final file = File(
      '${dir.path}/bg_${DateTime.now().millisecondsSinceEpoch}.$safeExt',
    );
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<String> saveAvatar(
    String docId,
    List<int> bytes,
    String extension,
  ) async {
    final root = await _root();
    final dir = Directory('${root.path}/avatars');
    await dir.create(recursive: true);
    final safeId = docId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final safeExt = extension.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    final file = File(
      '${dir.path}/${safeId}_${DateTime.now().millisecondsSinceEpoch}.$safeExt',
    );
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}
