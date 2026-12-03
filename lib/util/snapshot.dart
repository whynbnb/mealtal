import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;

import '../data/db.dart';
import 'format.dart';

/// 把当前画面存成 PNG，落在应用数据目录的 exports/ 下。
Future<String> saveSnapshot(GlobalKey key, String baseName) async {
  final context = key.currentContext;
  if (context == null) throw StateError('画面还没准备好，稍后再试');
  final boundary = context.findRenderObject();
  if (boundary is! RenderRepaintBoundary) {
    throw StateError('这个页面没有可导出的画面');
  }
  final image = await boundary.toImage(pixelRatio: 2);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  if (bytes == null) throw StateError('图片生成失败');

  final safe = baseName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  final dir = Directory(p.join(AppDb.root, 'exports'));
  if (!dir.existsSync()) await dir.create(recursive: true);
  final file = File(
    p.join(dir.path, '$safe-${fmtFileStamp(DateTime.now())}.png'),
  );
  await file.writeAsBytes(bytes.buffer.asUint8List());
  return file.path;
}
