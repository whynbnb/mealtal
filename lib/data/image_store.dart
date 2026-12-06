import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'models.dart';

/// 图片全部复制进应用数据目录，只保存文件名，卸载/迁移数据时一起带走。
class ImageStore {
  ImageStore._();

  static String? _base;

  static Future<void> init() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory(p.join(support.path, 'media'));
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    _base = dir.path;
  }

  static String get basePath => _base ?? '';

  /// 只拼出路径，不做同步存在性检查；界面渲染图片时交给 errorBuilder 兜底。
  static File? file(String? name) {
    if (name == null || name.isEmpty) return null;
    final base = _base;
    if (base == null) return null;
    return File(p.join(base, p.basename(name)));
  }

  static File? resolve(String? name) {
    final target = file(name);
    if (target == null) return null;
    return target.existsSync() ? target : null;
  }

  /// 读取用户选中的文件并复制到本地媒体库，返回文件名。
  static Future<String> save(PlatformFile picked) async {
    final base = _base;
    if (base == null) {
      throw StateError('图片目录尚未初始化');
    }
    final bytes = await picked.readAsBytes();
    var ext = (picked.extension ?? 'jpg').toLowerCase();
    if (ext.length > 6) ext = 'jpg';
    final name = '${newId()}.$ext';
    await writeBytes(name, bytes);
    return name;
  }

  static Future<void> writeBytes(String name, List<int> bytes) async {
    final base = _base;
    if (base == null) {
      throw StateError('图片目录尚未初始化');
    }
    final safe = p.basename(name);
    if (safe.isEmpty || safe == '.' || safe == '..') return;
    final file = File(p.join(base, safe));
    await file.writeAsBytes(bytes, flush: true);
  }

  /// 清空媒体库（只在「清空全部数据」时调用）。
  static Future<void> clearAll() async {
    final base = _base;
    if (base == null) return;
    final dir = Directory(base);
    if (!dir.existsSync()) return;
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      try {
        await entity.delete();
      } on FileSystemException {
        // 单个文件删不掉就跳过。
      }
    }
  }

  static Future<void> remove(String? name) async {
    final file = resolve(name);
    if (file == null) return;
    try {
      await file.delete();
    } on FileSystemException {
      // 文件已经不在就算了。
    }
  }

  static List<File> allFiles({String base = ''}) {
    final root = base.isEmpty ? basePath : base;
    if (root.isEmpty) return const <File>[];
    final dir = Directory(root);
    if (!dir.existsSync()) return const <File>[];
    return dir.listSync().whereType<File>().toList();
  }

  /// 图片清理页用异步扫描，避免大量文件时同步 IO 卡住界面。
  static Future<List<File>> allFilesAsync({String base = ''}) async {
    final root = base.isEmpty ? basePath : base;
    if (root.isEmpty) return const <File>[];
    final dir = Directory(root);
    if (!await dir.exists()) return const <File>[];
    return dir.list().where((entity) => entity is File).cast<File>().toList();
  }

  static List<File> orphanFiles(Set<String> referenced, {String base = ''}) {
    final root = base.isEmpty ? basePath : base;
    if (root.isEmpty) return const <File>[];
    final dir = Directory(root);
    if (!dir.existsSync()) return const <File>[];
    return [
      for (final entity in dir.listSync())
        if (entity is File && !referenced.contains(p.basename(entity.path)))
          entity,
    ];
  }

  static int directorySize({String base = ''}) {
    final root = base.isEmpty ? basePath : base;
    if (root.isEmpty) return 0;
    final dir = Directory(root);
    if (!dir.existsSync()) return 0;
    return dir.listSync().whereType<File>().fold<int>(
      0,
      (sum, file) => sum + file.lengthSync(),
    );
  }

  static Future<int> deleteFiles(
    Iterable<String> names, {
    String base = '',
  }) async {
    final root = base.isEmpty ? basePath : base;
    if (root.isEmpty) return 0;
    var deleted = 0;
    for (final name in names) {
      final file = File(p.join(root, name));
      if (!file.existsSync()) continue;
      try {
        await file.delete();
        deleted++;
      } on FileSystemException {
        // 单个文件删不掉就跳过。
      }
    }
    return deleted;
  }
}
