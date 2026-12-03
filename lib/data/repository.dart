import 'dart:convert';

import 'package:sqflite/sqflite.dart' as sqflite;

import 'models.dart';

/// 纯数据访问层：每条记录以 JSON 存在 `data` 列里，同时保留可排序的时间列。
class Repository {
  Repository(this._db);

  final sqflite.Database _db;

  static Map<String, dynamic> _decode(Object? raw) {
    final text = raw as String?;
    if (text == null || text.isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(text);
    return decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
  }

  // -- 菜谱 ----------------------------------------------------------------

  Future<List<Recipe>> recipes() async {
    final rows = await _db.query('recipes', orderBy: 'updated_at DESC');
    return [for (final row in rows) Recipe.fromJson(_decode(row['data']))];
  }

  Future<void> saveRecipe(Recipe recipe) async {
    await _db.insert('recipes', {
      'id': recipe.id,
      'data': jsonEncode(recipe.toJson()),
      'created_at': recipe.createdAt.millisecondsSinceEpoch,
      'updated_at': recipe.updatedAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
  }

  Future<void> deleteRecipe(String id) async {
    await _db.delete('recipes', where: 'id = ?', whereArgs: [id]);
  }

  // -- 外卖 ----------------------------------------------------------------

  Future<List<Takeout>> takeouts() async {
    final rows = await _db.query('takeouts', orderBy: 'ordered_at DESC');
    return [for (final row in rows) Takeout.fromJson(_decode(row['data']))];
  }

  Future<void> saveTakeout(Takeout takeout) async {
    await _db.insert('takeouts', {
      'id': takeout.id,
      'data': jsonEncode(takeout.toJson()),
      'ordered_at': takeout.orderedAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
  }

  Future<void> deleteTakeout(String id) async {
    await _db.delete('takeouts', where: 'id = ?', whereArgs: [id]);
  }

  // -- 小店 ----------------------------------------------------------------

  Future<List<Shop>> shops() async {
    final rows = await _db.query('shops', orderBy: 'created_at DESC');
    return [for (final row in rows) Shop.fromJson(_decode(row['data']))];
  }

  Future<void> saveShop(Shop shop) async {
    await _db.insert('shops', {
      'id': shop.id,
      'data': jsonEncode(shop.toJson()),
      'created_at': shop.createdAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
  }

  Future<void> deleteShop(String id) async {
    await _db.delete('shops', where: 'id = ?', whereArgs: [id]);
  }

  // -- 全局 ----------------------------------------------------------------

  Future<void> clearAll() async {
    for (final table in ['recipes', 'takeouts', 'shops']) {
      await _db.delete(table);
    }
  }
}
