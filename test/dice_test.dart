import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mealtal/data/models.dart';
import 'package:mealtal/data/repository.dart';
import 'package:mealtal/state/app_state.dart';
import 'package:mealtal/state/dice.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<AppState> _state() async {
  final db = await databaseFactory.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(version: 1, singleInstance: false),
  );
  await db.execute(
    'CREATE TABLE prefs (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
  );
    await db.execute(
    'CREATE TABLE trash (id TEXT PRIMARY KEY, kind TEXT NOT NULL, data TEXT NOT NULL, deleted_at INTEGER NOT NULL)',
  );
    await db.execute(
'CREATE TABLE dice_history (id TEXT PRIMARY KEY, data TEXT NOT NULL, created_at INTEGER NOT NULL)',
  );

  final brand = Brand(
    name: '某牌',
    category: '快餐',
    tags: const ['连锁'],
    dishes: [BrandDish(name: '招牌套餐', price: 25)],
  );
  final buffet = Shop(
    name: '海鲜自助',
    category: '自助餐',
    tags: const ['自助餐', '聚餐'],
    delivery: true,
    dineIn: true,
    dishes: [ShopDish(name: '自助餐券', price: 128)],
  );
  final noodle = Shop(
    name: '面馆',
    category: '面馆',
    delivery: true,
    dineIn: true,
    dishes: [
      ShopDish(name: '牛肉面', price: 22),
      ShopDish(name: '卤蛋', price: 3),
      ShopDish(name: '小菜', price: 8),
    ],
  );
  final brandShop = Shop(
    name: '某牌门店',
    brandId: brand.id,
    tags: const ['自助餐'],
    delivery: true,
    dineIn: false,
  );
  final closed = Shop(
    name: '关门的自助',
    category: '自助餐',
    tags: const ['自助餐'],
    closed: true,
    delivery: true,
    dineIn: true,
    dishes: [ShopDish(name: '旧菜', price: 9)],
  );

  final app = AppState(Repository(db));
  app.brands = [brand];
  app.shops = [buffet, noodle, brandShop, closed];
  app.recipes = [
    Recipe(title: '快手蛋炒饭', tags: const ['快手']),
    Recipe(title: '周末炖牛肉', tags: const ['周末']),
  ];
  return app;
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('标签会从店铺、分类和品牌继承', () async {
    final app = await _state();
    final shop = app.shops.firstWhere((item) => item.name == '某牌门店');
    expect(app.tagsOfShop(shop), containsAll(['自助餐', '快餐', '连锁']));
  });

  test('按标签随机外卖，且跳过歇业店', () async {
    final app = await _state();
    final engine = DiceEngine(app, random: Random(7));
    final pick = engine.roll(
      const DiceRequest(modes: {DiceMode.delivery}, tags: {'自助餐'}),
    );

    expect(pick, isNotNull);
    expect(pick!.shop!.closed, isFalse);
    expect(pick.shop!.name, isNot('关门的自助'));
    expect(pick.mode, DiceMode.delivery);
    expect(pick.tagsHit, contains('自助餐'));
  });

  test('价格目标内的组合不会超预算', () async {
    final app = await _state();
    final engine = DiceEngine(app, random: Random(11));
    for (var i = 0; i < 20; i++) {
      final pick = engine.roll(
        const DiceRequest(modes: {DiceMode.delivery}, budget: 30),
      );
      expect(pick, isNotNull);
      expect(pick!.total, lessThanOrEqualTo(30.001));
      expect(pick.overBudget, isFalse);
      expect(pick.dishes, isNotEmpty);
    }
  });

  test('预算太低时回退到最便宜的一道，并标记超预算', () async {
    final app = await _state();
    final engine = DiceEngine(app, random: Random(5));
    final pick = engine.roll(
      const DiceRequest(modes: {DiceMode.delivery}, budget: 1),
    );

    expect(pick, isNotNull);
    expect(pick!.total, 3);
    expect(pick.overBudget, isTrue);
  });

  test('做饭只出菜谱，且按标签过滤', () async {
    final app = await _state();
    final engine = DiceEngine(app, random: Random(2));
    final pick = engine.roll(
      const DiceRequest(modes: {DiceMode.cook}, tags: {'快手'}),
    );

    expect(pick, isNotNull);
    expect(pick!.mode, DiceMode.cook);
    expect(pick.recipe!.title, '快手蛋炒饭');
    expect(pick.dishes, isEmpty);
  });

  test('多选模式时只从选中的模式里摇', () async {
    final app = await _state();
    final engine = DiceEngine(app, random: Random(9));
    for (var i = 0; i < 30; i++) {
      final pick = engine.roll(
        const DiceRequest(
          modes: {DiceMode.delivery, DiceMode.dineIn},
          budget: 40,
        ),
      );
      expect(pick, isNotNull);
      expect(pick!.mode, isNot(DiceMode.cook));
      expect(pick.mode, isIn([DiceMode.delivery, DiceMode.dineIn]));
    }
  });

  test('预算只和做饭一起选时，仍然按做饭摇', () async {
    final app = await _state();
    final engine = DiceEngine(app, random: Random(6));
    final pick = engine.roll(
      const DiceRequest(modes: {DiceMode.cook}, budget: 40),
    );
    expect(pick, isNotNull);
    expect(pick!.mode, DiceMode.cook);
  });

  test('只选做饭时一定出菜谱', () async {
    final app = await _state();
    final engine = DiceEngine(app, random: Random(8));
    for (var i = 0; i < 10; i++) {
      final pick = engine.roll(
        const DiceRequest(modes: {DiceMode.cook}),
      );
      expect(pick, isNotNull);
      expect(pick!.mode, DiceMode.cook);
      expect(pick.recipe, isNotNull);
    }
  });

  test('再来一次会给不同的结果', () async {
    final app = await _state();
    final engine = DiceEngine(app, random: Random(4));
    final first = engine.roll(const DiceRequest(modes: {DiceMode.cook}));
    final second = engine.roll(
      const DiceRequest(modes: {DiceMode.cook}),
      avoid: first!.fingerprint,
    );

    expect(second, isNotNull);
    expect(second!.fingerprint, isNot(first.fingerprint));
  });

  test('会避开最近吃过的店', () async {
    final app = await _state();
    final noodle = app.shops.firstWhere((item) => item.name == '面馆');
    app.meals = [
      Meal(
        shopId: noodle.id,
        shopName: noodle.name,
        items: [MealItem(name: '牛肉面', price: 22)],
        eatenAt: DateTime.now(),
      ),
    ];
    await app.setAvoidDays(7);
    final engine = DiceEngine(app, random: Random(3));

    for (var i = 0; i < 30; i++) {
      final pick = engine.roll(
        const DiceRequest(modes: {DiceMode.delivery}),
      );
      expect(pick, isNotNull);
      expect(pick!.shop!.id, isNot(noodle.id));
    }
  });

  test('常点菜会优先出现在随机组合里', () async {
    final app = await _state();
    final noodle = app.shops.firstWhere((item) => item.name == '面馆');
    app.meals = [
      for (var i = 0; i < 6; i++)
        Meal(
          shopId: noodle.id,
          shopName: noodle.name,
          items: [
            MealItem(name: '牛肉面', price: 22, qty: 2),
            MealItem(name: '卤蛋', price: 3),
          ],
          eatenAt: DateTime(2020, 1, 1),
        ),
    ];
    expect(app.favoriteDishesForShop(noodle).first.name, '牛肉面');

    final engine = DiceEngine(app, random: Random(7));
    var hits = 0;
    for (var i = 0; i < 80; i++) {
      final pick = engine.roll(
        const DiceRequest(modes: {DiceMode.delivery}, tags: {'面馆'}),
      );
      if (pick!.dishes.any((dish) => dish.name == '牛肉面')) hits++;
    }
    expect(hits, greaterThan(20));
  });

  test('动态价格在范围内取值，菜谱价格参与随机', () async {
    final app = await _state();
    app.recipes = [
      Recipe(
        title: '动态价盖饭',
        tags: const ['盖饭'],
        price: const PriceInfo(
          mode: PriceMode.ranged,
          min: 20,
          max: 40,
          typical: 30,
        ),
      ),
    ];
    final engine = DiceEngine(app, random: Random(12));
    for (var i = 0; i < 30; i++) {
      final pick = engine.roll(
        const DiceRequest(modes: {DiceMode.cook}),
      );
      expect(pick, isNotNull);
      expect(pick!.total, inInclusiveRange(20, 40));
      expect(pick.priceInfo.mode, PriceMode.ranged);
    }
  });

  test('店铺动态价格会替代菜品小计', () async {
    final app = await _state();
    app.shops = [
      Shop(
        name: '人均不定',
        delivery: true,
        dineIn: true,
        price: const PriceInfo(
          mode: PriceMode.ranged,
          min: 50,
          max: 90,
          typical: 70,
        ),
        dishes: [ShopDish(name: '套餐', price: 1)],
      ),
    ];
    final engine = DiceEngine(app, random: Random(15));
    for (var i = 0; i < 20; i++) {
      final pick = engine.roll(
        const DiceRequest(modes: {DiceMode.delivery}, budget: 80),
      );
      expect(pick, isNotNull);
      expect(pick!.total, inInclusiveRange(50, 90));
      expect(pick.total, isNot(1));
    }
  });

  test('标签输入会拆分、去重并忽略空白', () {
    expect(
      splitTags(' 自助餐, 深夜营业，自助餐  聚餐、 '),
      ['自助餐', '深夜营业', '聚餐'],
    );
  });
}
