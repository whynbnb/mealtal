import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;

/// 把 JSON 备份与图片目录打成一个 ZIP。
class BackupZip {
  static Uint8List build(
    Map<String, dynamic> data, {
    String mediaPath = '',
  }) {
    final encoder = JsonEncoder.withIndent('  ');
    final archive = Archive()
      ..addFile(
        ArchiveFile.bytes('mealtal.json', utf8.encode(encoder.convert(data))),
      );

    if (mediaPath.isNotEmpty) {
      final dir = Directory(mediaPath);
      if (dir.existsSync()) {
        for (final entity in dir.listSync()) {
          if (entity is! File) continue;
          archive.addFile(
            ArchiveFile.bytes(
              'media/${p.basename(entity.path)}',
              entity.readAsBytesSync(),
            ),
          );
        }
      }
    }

    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  /// 从整包 ZIP 中取出 JSON 与图片文件。
  static ({
    Map<String, dynamic> data,
    List<({String name, Uint8List bytes})> media,
  }) extract(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    ArchiveFile? jsonFile;
    for (final file in archive.files) {
      if (!file.isFile) continue;
      final name = p.basename(file.name).toLowerCase();
      if (name == 'mealtal.json' || name.endsWith('.json')) {
        jsonFile = file;
        break;
      }
    }
    if (jsonFile == null) {
      throw const FormatException('ZIP 里没有找到 mealtal.json');
    }
    final decoded = jsonDecode(utf8.decode(jsonFile.content as List<int>));
    if (decoded is! Map) {
      throw const FormatException('备份文件格式不对');
    }
    final media = <({String name, Uint8List bytes})>[];
    for (final file in archive.files) {
      if (!file.isFile) continue;
      final normalized = file.name.replaceAll('\\', '/');
      if (!normalized.startsWith('media/')) continue;
      final name = p.basename(normalized);
      if (name.isEmpty) continue;
      media.add(
        (name: name, bytes: Uint8List.fromList(file.content as List<int>)),
      );
    }
    return (
      data: Map<String, dynamic>.from(decoded),
      media: media,
    );
  }
}
