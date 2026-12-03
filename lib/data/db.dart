import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

import 'models.dart';

/// SQLite 封装。移动端走原生插件，桌面端走 ffi。
///
/// v1：recipes / takeouts / shops
/// v2：外卖并入店铺体系，takeouts → shops + meals
/// v3：新增 brands（连锁品牌），店铺可挂品牌并覆盖单品价格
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
      version: 3,
      onConfigure: (db) async {
        await db.execute('PRAGMA journal_mode = WAL');
      },
      onCreate: _create,
      onUpgrade: _upgrade,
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
  }

  static Future<void> _upgrade(
    sqflite.Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await migrateV1ToV2(db);
    }
    if (oldVersion < 3) {
      await migrateV2ToV3(db);
    }
  }

  static Future<void> migrateV2ToV3(sqflite.Database db) async {
    await db.execute(
      'CREATE TABLE IF NOT EXISTS brands ('
      'id TEXT PRIMARY KEY, data TEXT NOT NULL, '
      'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)',
    );
  }

  /// 把 v1 的外卖记录拆成「店铺 + 一顿」：同名的店合并，渠道从平台推断。
  static Future<void> migrateV1ToV2(sqflite.Database db) async {
    await db.execute(
      'CREATE TABLE IF NOT EXISTS meals ('
      'id TEXT PRIMARY KEY, data TEXT NOT NULL, eaten_at INTEGER NOT NULL, '
      "shop_id TEXT NOT NULL DEFAULT '')",
    );

    final columns = await db.rawQuery('PRAGMA table_info(shops)');
    final hasUpdatedAt = columns.any((c) => c['name'] == 'updated_at');
    if (!hasUpdatedAt) {
      await db.execute(
        'ALTER TABLE shops ADD COLUMN updated_at INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute('UPDATE shops SET updated_at = created_at');
    }

    final hasTakeouts = (await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'takeouts'",
    )).isNotEmpty;
    if (!hasTakeouts) return;

    final shops = <String, Shop>{};
    for (final row in await db.query('shops')) {
      final shop = Shop.fromJson(_decode(row['data']));
      shops[shop.name] = shop;
    }

    final pendingShops = <String, Shop>{};
    final meals = <Meal>[];

    for (final row in await db.query('takeouts')) {
      final data = _decode(row['data']);
      final rawName = (data['shopName']?.toString() ?? '').trim();
      final name = rawName.isEmpty ? '未命名小店' : rawName;
      final platform = data['platform']?.toString() ?? '';
      final channel = MealChannel.parse(
        data['channel'] ??
            ((platform == '美团' || platform == '饿了么')
                ? MealChannel.delivery.code
                : MealChannel.dineIn.code),
      );

      var shop = shops[name];
      if (shop == null) {
        shop = Shop(
          name: name,
          delivery: channel == MealChannel.delivery,
          dineIn: channel == MealChannel.dineIn,
          createdAt: _legacyDate(data['orderedAt']),
        );
      } else if (!shop.supports(channel)) {
        shop = _withChannel(shop, channel);
      }
      shops[name] = shop;
      pendingShops[name] = shop;

      meals.add(
        Meal(
          id: data['id']?.toString(),
          shopId: shop.id,
          shopName: name,
          title: data['dishes']?.toString() ?? '',
          total: _legacyDouble(data['price']),
          rating: _legacyDouble(data['rating']),
          channel: channel,
          platform: channel == MealChannel.delivery ? platform : '',
          eatenAt: _legacyDate(data['orderedAt']),
          note: data['note']?.toString() ?? '',
          image: _legacyString(data['image']),
          favorite: data['favorite'] == true,
        ),
      );
    }

    for (final shop in pendingShops.values) {
      await db.insert('shops', {
        'id': shop.id,
        'data': jsonEncode(shop.toJson()),
        'created_at': shop.createdAt.millisecondsSinceEpoch,
        'updated_at': shop.updatedAt.millisecondsSinceEpoch,
      }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
    }

    for (final meal in meals) {
      await db.insert('meals', {
        'id': meal.id,
        'data': jsonEncode(meal.toJson()),
        'eaten_at': meal.eatenAt.millisecondsSinceEpoch,
        'shop_id': meal.shopId,
      }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
    }

    await db.execute('DROP TABLE takeouts');
  }

  static Shop _withChannel(Shop shop, MealChannel channel) => Shop(
    id: shop.id,
    name: shop.name,
    category: shop.category,
    address: shop.address,
    phone: shop.phone,
    rating: shop.rating,
    note: shop.note,
    images: shop.images,
    dishes: shop.dishes,
    favorite: shop.favorite,
    delivery: shop.delivery || channel == MealChannel.delivery,
    dineIn: shop.dineIn || channel == MealChannel.dineIn,
    createdAt: shop.createdAt,
    updatedAt: shop.updatedAt,
  );

  static Map<String, dynamic> _decode(Object? raw) {
    if (raw is! String || raw.isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(raw);
    return decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
  }

  static String _legacyString(Object? value) => value?.toString() ?? '';

  static double _legacyDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime _legacyDate(Object? value) {
    if (value is num) return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    return DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now();
  }
}
