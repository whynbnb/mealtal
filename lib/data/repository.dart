import 'dart:convert';

import 'package:sqflite/sqflite.dart' as sqflite;

import 'models.dart';

/// 纯数据访问层：每条记录以 JSON 存在 `data` 列里，同时保留可排序/可关联的列。
class Repository {
  Repository(this._db);

  final sqflite.Database _db;

  static Map<String, dynamic> _decode(Object? raw) {
    final text = raw as String?;
    if (text == null || text.isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(text);
    return decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : <String, dynamic>{};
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

  // -- 店铺 ----------------------------------------------------------------

  Future<List<Shop>> shops() async {
    final rows = await _db.query('shops', orderBy: 'updated_at DESC');
    return [for (final row in rows) Shop.fromJson(_decode(row['data']))];
  }

  Future<void> saveShop(Shop shop) async {
    await _db.insert('shops', {
      'id': shop.id,
      'data': jsonEncode(shop.toJson()),
      'created_at': shop.createdAt.millisecondsSinceEpoch,
      'updated_at': shop.updatedAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
  }

  /// 删店时一并删掉这家店的用餐记录。
  Future<void> deleteShop(String id) async {
    await _db.transaction((txn) async {
      await txn.delete('meals', where: 'shop_id = ?', whereArgs: [id]);
      await txn.delete('shops', where: 'id = ?', whereArgs: [id]);
    });
  }

  // -- 品牌 ----------------------------------------------------------------

  Future<List<Brand>> brands() async {
    final rows = await _db.query('brands', orderBy: 'updated_at DESC');
    return [for (final row in rows) Brand.fromJson(_decode(row['data']))];
  }

  Future<void> saveBrand(Brand brand) async {
    await _db.insert('brands', {
      'id': brand.id,
      'data': jsonEncode(brand.toJson()),
      'created_at': brand.createdAt.millisecondsSinceEpoch,
      'updated_at': brand.updatedAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
  }

  Future<void> deleteBrand(String id) async {
    await _db.delete('brands', where: 'id = ?', whereArgs: [id]);
  }

  // -- 用餐 ----------------------------------------------------------------

  Future<List<Meal>> meals() async {
    final rows = await _db.query('meals', orderBy: 'eaten_at DESC');
    return [for (final row in rows) Meal.fromJson(_decode(row['data']))];
  }

  Future<void> saveMeal(Meal meal) async {
    await _db.insert('meals', {
      'id': meal.id,
      'data': jsonEncode(meal.toJson()),
      'eaten_at': meal.eatenAt.millisecondsSinceEpoch,
      'shop_id': meal.shopId,
    }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
  }

  Future<void> deleteMeal(String id) async {
    await _db.delete('meals', where: 'id = ?', whereArgs: [id]);
  }

  // -- 购物清单 ------------------------------------------------------------

  Future<ShoppingList> shoppingList() async {
    final rows = await _db.query('shopping', limit: 1);
    if (rows.isEmpty) return ShoppingList();
    return ShoppingList.fromJson(_decode(rows.first['data']));
  }

  Future<void> saveShoppingList(ShoppingList list) async {
    await _db.insert('shopping', {
      'id': list.id,
      'data': jsonEncode(list.toJson()),
      'updated_at': list.updatedAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
  }

  // -- 回收站 ---------------------------------------------------------------

  Future<List<TrashEntry>> trashEntries() async {
    final rows = await _db.query('trash', orderBy: 'deleted_at DESC');
    return [for (final row in rows) TrashEntry.fromJson(_decode(row['data']))];
  }

  Future<void> saveTrash(TrashEntry entry) async {
    await _db.insert('trash', {
      'id': entry.id,
      'kind': entry.kind,
      'data': jsonEncode(entry.toJson()),
      'deleted_at': entry.deletedAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
  }

  Future<void> deleteTrash(String id) async {
    await _db.delete('trash', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearTrash() async {
    await _db.delete('trash');
  }

  Future<void> pruneTrash(int limit) async {
    if (limit <= 0) return;
    final rows = await _db.query(
      'trash',
      columns: ['id'],
      orderBy: 'deleted_at DESC',
    );
    final ids = rows.skip(limit).map((row) => row['id']).toList();
    if (ids.isEmpty) return;
    await _db.transaction((txn) async {
      for (final id in ids) {
        await txn.delete('trash', where: 'id = ?', whereArgs: [id]);
      }
    });
  }

  Future<List<DiceHistoryEntry>> diceHistory({int limit = 20}) async {
    final rows = await _db.query(
      'dice_history',
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return [
      for (final row in rows) DiceHistoryEntry.fromJson(_decode(row['data'])),
    ];
  }

  Future<void> saveDiceHistory(DiceHistoryEntry entry) async {
    await _db.insert('dice_history', {
      'id': entry.id,
      'data': jsonEncode(entry.toJson()),
      'created_at': entry.createdAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
  }

  Future<void> clearDiceHistory() async {
    await _db.delete('dice_history');
  }

  // -- 设置 ----------------------------------------------------------------

  Future<String?> pref(String key) async {
    final rows = await _db.query('prefs', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value']?.toString();
  }

  Future<void> setPref(String key, String value) async {
    await _db.insert('prefs', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
  }

  // -- 全局 ----------------------------------------------------------------

  Future<void> clearAll() async {
    await _db.transaction((txn) async {
      for (final table in [
        'recipes',
        'brands',
        'shops',
        'meals',
        'shopping',
        'trash',
        'dice_history',
      ]) {
        await txn.delete(table);
      }
    });
  }
}
