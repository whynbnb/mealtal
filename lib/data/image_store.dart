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

  static File? resolve(String? name) {
    if (name == null || name.isEmpty) return null;
    final base = _base;
    if (base == null) return null;
    final file = File(p.join(base, name));
    return file.existsSync() ? file : null;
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
    final file = File(p.join(base, name));
    await file.writeAsBytes(bytes, flush: true);
    return name;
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
}
