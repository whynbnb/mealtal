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
}
