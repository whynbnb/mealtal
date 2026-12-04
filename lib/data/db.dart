import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

/// SQLite 封装。移动端走原生插件，桌面端走 ffi。
///
/// 表结构只有当前这一版：recipes / shops / meals / brands / shopping / prefs。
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
      onCreate: _create,
      // 早期开发库可能被打开成更高的版本号；表结构不变，直接沿用数据。
      onDowngrade: (db, oldVersion, newVersion) async {},
    );

    // 老的开发库直接补上新增的表，不需要版本迁移。
    await db.execute(
      'CREATE TABLE IF NOT EXISTS shopping ('
      'id TEXT PRIMARY KEY, data TEXT NOT NULL, updated_at INTEGER NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS prefs (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS trash ('
      'id TEXT PRIMARY KEY, kind TEXT NOT NULL, data TEXT NOT NULL, '
      'deleted_at INTEGER NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS dice_history ('
      'id TEXT PRIMARY KEY, data TEXT NOT NULL, created_at INTEGER NOT NULL)',
    );

    _instance = db;
    return db;
  }

  static Future<void> _create(sqflite.Database db, int version) async {
    await db.execute(
      'CREATE TABLE recipes ('
      'id TEXT PRIMARY KEY, data TEXT NOT NULL, '
      'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE shops ('
      'id TEXT PRIMARY KEY, data TEXT NOT NULL, '
      'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE meals ('
      'id TEXT PRIMARY KEY, data TEXT NOT NULL, eaten_at INTEGER NOT NULL, '
      "shop_id TEXT NOT NULL DEFAULT '')",
    );
    await db.execute(
      'CREATE TABLE brands ('
      'id TEXT PRIMARY KEY, data TEXT NOT NULL, '
      'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE shopping ('
      'id TEXT PRIMARY KEY, data TEXT NOT NULL, updated_at INTEGER NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE prefs (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE trash ('
      'id TEXT PRIMARY KEY, kind TEXT NOT NULL, data TEXT NOT NULL, '
      'deleted_at INTEGER NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE dice_history ('
      'id TEXT PRIMARY KEY, data TEXT NOT NULL, created_at INTEGER NOT NULL)',
    );
  }
}
