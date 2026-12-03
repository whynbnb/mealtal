import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mealtal/data/db.dart';
import 'package:mealtal/data/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('v1 的外卖记录会迁移成店铺 + 用餐', () async {
    final db = await databaseFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: false,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE shops (id TEXT PRIMARY KEY, data TEXT NOT NULL, '
            'created_at INTEGER NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE takeouts (id TEXT PRIMARY KEY, data TEXT NOT NULL, '
            'ordered_at INTEGER NOT NULL)',
          );
        },
      ),
    );

    final oldCreatedAt = DateTime(2026, 1, 1);
    await db.insert('shops', {
      'id': 'shop-1',
      'data': jsonEncode({
        'id': 'shop-1',
        'name': '老面馆',
        'category': '面馆',
        'createdAt': oldCreatedAt.toIso8601String(),
      }),
      'created_at': oldCreatedAt.millisecondsSinceEpoch,
    });

    final eatenAt = DateTime(2026, 11, 20, 12);
    await db.insert('takeouts', {
      'id': 't1',
      'data': jsonEncode({
        'id': 't1',
        'shopName': '老面馆',
        'platform': '美团',
        'dishes': '牛肉面 + 卤蛋',
        'price': 32.0,
        'rating': 4.5,
        'orderedAt': eatenAt.toIso8601String(),
        'note': '汤头不错',
        'favorite': true,
      }),
      'ordered_at': eatenAt.millisecondsSinceEpoch,
    });
    await db.insert('takeouts', {
      'id': 't2',
      'data': jsonEncode({
        'id': 't2',
        'shopName': '新开的炒饭店',
        'platform': '堂食',
        'dishes': '扬州炒饭',
        'price': 20.0,
        'orderedAt': eatenAt.toIso8601String(),
      }),
      'ordered_at': eatenAt.millisecondsSinceEpoch,
    });

    await AppDb.migrateV1ToV2(db);

    final shopRows = await db.query('shops');
    expect(shopRows.length, 2, reason: '老店保留，新店从外卖记录里补出来');

    final oldShop = Shop.fromJson(
      jsonDecode(
            shopRows.firstWhere((row) => row['id'] == 'shop-1')['data']!
                as String,
          )
          as Map<String, dynamic>,
    );
    expect(oldShop.delivery, isTrue, reason: '旧数据默认两边都做');
    expect(oldShop.dineIn, isTrue);

    final newShopRow = shopRows.firstWhere((row) => row['id'] != 'shop-1');
    final newShop = Shop.fromJson(
      jsonDecode(newShopRow['data']! as String) as Map<String, dynamic>,
    );
    expect(newShop.name, '新开的炒饭店');
    expect(newShop.dineIn, isTrue);
    expect(newShop.delivery, isFalse, reason: '堂食记录不会给店铺加上外卖渠道');

    final mealRows = await db.query('meals');
    expect(mealRows.length, 2);

    final takeoutMeal = Meal.fromJson(
      jsonDecode(
            mealRows.firstWhere((row) => row['id'] == 't1')['data']! as String,
          )
          as Map<String, dynamic>,
    );
    expect(takeoutMeal.shopId, 'shop-1');
    expect(takeoutMeal.channel, MealChannel.delivery);
    expect(takeoutMeal.platform, '美团');
    expect(takeoutMeal.title, '牛肉面 + 卤蛋');
    expect(takeoutMeal.total, 32);
    expect(takeoutMeal.favorite, isTrue);
    expect(takeoutMeal.eatenAt.year, 2026);

    final dineInMeal = Meal.fromJson(
      jsonDecode(
            mealRows.firstWhere((row) => row['id'] == 't2')['data']! as String,
          )
          as Map<String, dynamic>,
    );
    expect(dineInMeal.channel, MealChannel.dineIn);
    expect(dineInMeal.shopId, newShop.id);
    expect(dineInMeal.platform, '', reason: '堂食不保留外卖平台');

    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    expect(
      tables.any((row) => row['name'] == 'takeouts'),
      isFalse,
      reason: '迁移完成后旧表应当被删掉',
    );

    // 迁移出来的店铺能直接用于新的用餐记录。
    expect(mealRows.first['shop_id'], isNotNull);
  });

  test('v2 数据库升级到 v3 会补上 brands 表且不动原有数据', () async {
    final db = await databaseFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 2,
        singleInstance: false,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE shops (id TEXT PRIMARY KEY, data TEXT NOT NULL, '
            'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE meals (id TEXT PRIMARY KEY, data TEXT NOT NULL, '
            "eaten_at INTEGER NOT NULL, shop_id TEXT NOT NULL DEFAULT '')",
          );
        },
      ),
    );

    await db.insert('shops', {
      'id': 'shop-1',
      'data': jsonEncode({
        'id': 'shop-1',
        'name': '老店',
        'createdAt': DateTime(2026, 1, 1).toIso8601String(),
        'updatedAt': DateTime(2026, 1, 1).toIso8601String(),
      }),
      'created_at': 1,
      'updated_at': 1,
    });

    await AppDb.migrateV2ToV3(db);

    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    expect(
      tables.any((row) => row['name'] == 'brands'),
      isTrue,
      reason: 'v3 需要 brands 表',
    );
    expect((await db.query('shops')).length, 1, reason: '原有店铺不受影响');
  });
}
