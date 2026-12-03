import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

/// SQLite 封装。移动端走原生插件，桌面端走 ffi。
class AppDb {
  AppDb._();

  static sqflite.Database? _instance;
  static String? _root;

  /// 应用数据根目录（数据库、图片、备份都在这里）。
  static String get root => _root ?? '';

  static Future<sqflite.Database> instance() async {
    final existing = _instance;
    if (existing != null) return existing;

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      ffi.sqfliteFfiInit();
      sqflite.databaseFactory = ffi.databaseFactoryFfi;
    }

    final support = await getApplicationSupportDirectory();
    _root = support.path;
    final dir = Directory(p.join(support.path, 'data'));
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }

    final db = await sqflite.openDatabase(
      p.join(dir.path, 'mealtal.db'),
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA journal_mode = WAL');
      },
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE recipes ('
          'id TEXT PRIMARY KEY, data TEXT NOT NULL, '
          'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE takeouts ('
          'id TEXT PRIMARY KEY, data TEXT NOT NULL, ordered_at INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE shops ('
          'id TEXT PRIMARY KEY, data TEXT NOT NULL, created_at INTEGER NOT NULL)',
        );
      },
    );

    _instance = db;
    return db;
  }
}
