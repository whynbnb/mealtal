import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:flutter_test/flutter_test.dart';
import 'package:mealtal/data/backup_zip.dart';
import 'package:mealtal/data/image_store.dart';
import 'package:mealtal/data/models.dart';
import 'package:mealtal/data/repository.dart';
import 'package:mealtal/state/app_state.dart';
import 'package:mealtal/state/timer_service.dart';
import 'package:mealtal/util/format.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<({Repository repo, AppState app})> _fresh() async {
  final db = await databaseFactory.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: 1,
      singleInstance: false,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE recipes (id TEXT PRIMARY KEY, data TEXT NOT NULL, '
          'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE shops (id TEXT PRIMARY KEY, data TEXT NOT NULL, '
          'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE brands (id TEXT PRIMARY KEY, data TEXT NOT NULL, '
          'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE meals (id TEXT PRIMARY KEY, data TEXT NOT NULL, '
          "eaten_at INTEGER NOT NULL, shop_id TEXT NOT NULL DEFAULT '')",
        );
        await db.execute(
          'CREATE TABLE shopping ('
          'id TEXT PRIMARY KEY, data TEXT NOT NULL, updated_at INTEGER NOT NULL)',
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
      },
    ),
  );
  final repo = Repository(db);
  final app = AppState(repo);
  await app.load();
  return (repo: repo, app: app);
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('重复店铺可检测并合并，历史用餐保留', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    final first = Shop(
      name: '楼下牛肉面',
      dishes: [ShopDish(name: '牛肉面', price: 22)],
    );
    final second = Shop(
      name: '楼下 牛肉面',
      dishes: [ShopDish(name: '卤蛋', price: 3)],
    );
    await app.saveShop(first);
    await app.saveShop(second);
    await app.saveMeal(
      Meal(
        shopId: second.id,
        shopName: second.name,
        total: 25,
        items: [MealItem(name: '卤蛋', price: 3, qty: 1)],
        eatenAt: DateTime.now(),
      ),
    );

    final group = app.duplicateGroups().firstWhere(
      (group) => group.kind == 'shop',
    );
    final keep = group.ids.first;
    final remove = group.ids.last;
    expect(keep == remove, isFalse);
    expect(group.scores.length, 2);
    expect(group.scores.last, greaterThanOrEqualTo(0.82));

    final merged = await app.mergeShops(keep, [remove]);
    expect(merged, 1);
    expect(app.shops.length, 1);
    expect(app.meals.single.shopId, keep);
    expect(app.meals.single.shopName, app.shops.single.name);
    expect(
      app.shops.single.dishes.map((dish) => dish.name),
      containsAll(['牛肉面', '卤蛋']),
    );

    final snapshot = app.trash.firstWhere((entry) => entry.kind == 'merge');
    await app.restoreTrash(snapshot.id);
    expect(app.shops.length, 2);
    expect(
      app.shops.map((shop) => shop.name),
      containsAll(['楼下牛肉面', '楼下 牛肉面']),
    );
  });

  test('最近搜索会去重并持久化', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    await app.addRecentSearch('牛腩');
    await app.addRecentSearch('KFC');
    await app.addRecentSearch('牛腩');
    expect(app.recentSearches, ['牛腩', 'KFC']);

    final reloaded = AppState(fixture.repo);
    await reloaded.load();
    expect(reloaded.recentSearches, ['牛腩', 'KFC']);
    await reloaded.clearRecentSearches();
    expect(reloaded.recentSearches, isEmpty);
  });

  test('不想吃的结果会跨页面保留', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    await app.addBlockedPick('shop:1|dish');
    expect(app.blockedPicks, contains('shop:1|dish'));

    final reloaded = AppState(fixture.repo);
    await reloaded.load();
    expect(reloaded.blockedPicks, contains('shop:1|dish'));
    await reloaded.clearBlockedPicks();
    expect(reloaded.blockedPicks, isEmpty);
  });

  test('最近摇到的结果可持久化和清空', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    await app.addDiceHistory(
      DiceHistoryEntry(
        fingerprint: 'cook:1',
        mode: '做饭',
        title: '番茄牛腩',
        detail: '慢炖',
        total: 30,
        tagsHit: const ['炖菜'],
      ),
    );
    expect(app.diceHistory.single.title, '番茄牛腩');

    final backup = app.exportMap();
    final target = await _fresh();
    await target.app.importData(backup, overwrite: true);
    expect(target.app.diceHistory.single.fingerprint, 'cook:1');
    await target.app.clearDiceHistory();
    expect(target.app.diceHistory, isEmpty);
  });

  test('图片清理只找出没有引用的文件', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    await app.saveRecipe(Recipe(title: '菜', cover: 'used.jpg'));

    final dir = await Directory.systemTemp.createTemp('mealtal-media-');
    addTearDown(() => dir.delete(recursive: true));
    await File('${dir.path}/used.jpg').writeAsBytes(const [1]);
    await File('${dir.path}/orphan.jpg').writeAsBytes(const [2, 3]);

    expect(app.referencedImageNames(), contains('used.jpg'));
    final refs = app.imageReferences();
    expect(refs['used.jpg'], contains('菜谱：菜'));
    final orphans = ImageStore.orphanFiles(
      app.referencedImageNames(),
      base: dir.path,
    );
    expect(orphans.map((file) => p.basename(file.path)), ['orphan.jpg']);
    expect(await ImageStore.deleteFiles(['orphan.jpg'], base: dir.path), 1);
    expect(File('${dir.path}/orphan.jpg').existsSync(), isFalse);
    expect(
      ImageStore.orphanFiles(app.referencedImageNames(), base: dir.path),
      isEmpty,
    );
  });

  test('回收站按上限清理旧记录', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    for (final title in ['A', 'B', 'C']) {
      final recipe = Recipe(title: title);
      await app.saveRecipe(recipe);
      await app.deleteRecipe(recipe.id);
    }
    expect(app.trash.length, 3);
    await app.setTrashLimit(1);
    expect(app.trash.length, 1);

    final reloaded = AppState(fixture.repo);
    await reloaded.load();
    expect(reloaded.trashLimit, 1);
    expect(reloaded.trash.length, 1);
  });

  test('整包备份包含 JSON 与图片', () async {
    final dir = await Directory.systemTemp.createTemp('mealtal-zip-');
    addTearDown(() => dir.delete(recursive: true));
    await File('${dir.path}/one.jpg').writeAsBytes(const [1, 2, 3]);

    final bytes = BackupZip.build({
      'app': 'mealtal',
      'recipes': [],
    }, mediaPath: dir.path);
    final archive = ZipDecoder().decodeBytes(bytes);
    final names = archive.files.map((file) => file.name).toList();
    expect(names, contains('mealtal.json'));
    expect(names, contains('media/one.jpg'));
    final jsonFile = archive.files.firstWhere(
      (file) => file.name == 'mealtal.json',
    );
    expect(
      jsonDecode(utf8.decode(jsonFile.content as List<int>))['app'],
      'mealtal',
    );

    final extracted = BackupZip.extract(bytes);
    expect(extracted.data['app'], 'mealtal');
    expect(extracted.media.map((file) => file.name), contains('one.jpg'));
    expect(extracted.media.single.bytes, [1, 2, 3]);
  });

  test('全局计时器可复用、暂停和取消', () async {
    final service = TimerService.instance;
    final timer = service.start(title: '焯水', minutes: 1, autoStart: false);
    expect(timer.running, isFalse);
    expect(service.timers, contains(timer));

    final same = service.start(title: '焯水', minutes: 1, autoStart: false);
    expect(identical(timer, same), isTrue);

    timer.start();
    expect(timer.running, isTrue);
    timer.pause();
    expect(timer.running, isFalse);
    service.cancel(timer.id);
    expect(service.timers, isEmpty);
  });

  test('材料用量能解析数量与单位', () {
    expect(parseAmountUnit('800g').quantity, 800);
    expect(parseAmountUnit('800g').unit, 'g');
    expect(parseAmountUnit('2 个').quantity, 2);
    expect(parseAmountUnit('2 个').unit, '个');
    expect(parseAmountUnit('半勺').quantity, 0.5);
    expect(parseAmountUnit('半勺').unit, '勺');
    expect(parseAmountUnit('适量').quantity, 0);
  });

  test('购物清单从菜谱材料生成，不重复添加，可勾选', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    final recipe = Recipe(
      title: '番茄牛腩',
      ingredients: [
        Ingredient(name: '牛腩', amount: '800g'),
        Ingredient(name: '番茄', amount: '4 个'),
      ],
    );

    expect(await app.addRecipeToShopping(recipe), 2);
    expect(app.shoppingList.items.length, 2);
    expect(await app.addRecipeToShopping(recipe), 0);
    expect(app.shoppingList.items.length, 2);
    expect(app.shoppingList.items.first.quantity, 1600);
    expect(app.shoppingList.items.first.unit, 'g');
    expect(app.shoppingList.items.first.amountLabel, '1600g');
    expect(app.shoppingList.items.first.category, '菜谱');

    await app.addShoppingItem(
      ShoppingItem(
        name: '牛腩',
        quantity: 200,
        unit: 'g',
        category: '肉类',
        recipe: '手动添加',
      ),
    );
    await app.addShoppingItem(
      ShoppingItem(
        name: '牛腩',
        quantity: 300,
        unit: 'g',
        category: '肉类',
        recipe: '手动添加',
      ),
    );
    expect(app.shoppingList.items.length, 3);
    expect(app.shoppingList.items.last.quantity, 500);
    expect(app.shoppingList.items.last.group, '肉类');

    final first = app.shoppingList.items.first;
    await app.saveShoppingList(
      app.shoppingList.withItems([
        for (final item in app.shoppingList.items)
          item.id == first.id ? item.withChecked(true) : item,
      ]),
    );
    expect(app.shoppingList.remaining, 2);
    expect(app.exportMap()['shopping'], isA<Map<String, dynamic>>());
  });

  test('备份可以合并和覆盖导入', () async {
    final source = await _fresh();
    await source.app.saveRecipe(Recipe(title: '菜谱 A'));
    await source.app.saveRecipe(Recipe(title: '菜谱 B'));
    final backup = source.app.exportMap();

    final target = await _fresh();
    await target.app.importData(backup, overwrite: false);
    expect(target.app.recipes.length, 2);
    await target.app.importData(backup, overwrite: false);
    expect(target.app.recipes.length, 2, reason: '合并时按 id 跳过已有记录');

    final one = Map<String, dynamic>.from(backup)
      ..['recipes'] = [Recipe(title: '只有一道').toJson()];
    await target.app.importData(one, overwrite: true);
    expect(target.app.recipes.length, 1);
    expect(target.app.recipes.first.title, '只有一道');
  });

  test('非法备份会被拒绝', () async {
    final fixture = await _fresh();
    expect(
      fixture.app.importData({'app': 'other'}, overwrite: false),
      throwsA(isA<FormatException>()),
    );
  });

  test('语言与主题设置可持久化和翻译', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    await app.setLanguage(AppLanguage.chinese);
    expect(app.isEnglish, isFalse);
    expect(app.tr('今天吃什么'), '今天吃什么');

    await app.setLanguage(AppLanguage.english);
    await app.setThemeMode(AppThemeMode.light);
    await app.setMonthlyBudget(2000);
    expect(app.isEnglish, isTrue);
    expect(app.tr('今天吃什么'), 'What to eat today');
    expect(app.tr('吃饭日历'), 'Food calendar');
    expect(app.tr('命令面板'), 'Command palette');
    expect(app.exportMap()['settings'], {
      'avoidDays': 0,
      'trashLimit': 100,
      'mobileTabs': ['overview', 'recipes', 'shops', 'meals'],
      'monthlyBudget': 2000.0,
      'monthlyBudgets': {AppState.monthKey(DateTime.now()): 2000.0},
      'blockedPicks': <String>[],
      'recentSearches': <String>[],
      'language': 'en',
      'theme': 'light',
    });

    final reloaded = AppState(fixture.repo);
    await reloaded.load();
    expect(reloaded.language, AppLanguage.english);
    expect(reloaded.themeMode, AppThemeMode.light);
    expect(reloaded.monthlyBudget, 2000);
  });

  test('手机底栏导航可自定义、排序并随备份恢复', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    expect(app.mobileTabs, ['overview', 'recipes', 'shops', 'meals']);

    await app.setMobileTabs(['overview', 'settings', 'meals']);
    expect(app.mobileTabs, ['overview', 'settings', 'meals']);
    await app.moveMobileTab('meals', -1);
    expect(app.mobileTabs, ['overview', 'meals', 'settings']);
    await app.setMobileTabCount(4);
    expect(app.mobileTabs, ['overview', 'meals', 'settings', 'recipes']);

    final reloaded = AppState(fixture.repo);
    await reloaded.load();
    expect(reloaded.mobileTabs, app.mobileTabs);
    expect(reloaded.exportMap()['settings']['mobileTabs'], app.mobileTabs);

    await app.resetMobileTabs();
    expect(app.mobileTabs, AppState.defaultMobileTabs);
  });

  test('英文模式会翻译带数字的界面文案和日期格式', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    await app.setLanguage(AppLanguage.english);
    expect(app.tr('20 分钟'), '20 min');
    expect(app.tr('3 顿'), '3 meals');
    expect(
      app.tr('共 3 顿 · 累计 ¥20 · 本月 ¥10'),
      '3 meals · total ¥20 · this month ¥10',
    );
    expect(
      app.tr('「面馆」的这顿饭会被移除，会先放进回收站，可从设置里的回收站恢复。'),
      startsWith('This meal at'),
    );
    expect(app.tr('步骤 2 / 5'), 'Step 2 / 5');
    expect(app.tr('更多'), 'More');
    expect(app.tr('还没开火'), 'No cooking yet');
    expect(app.tr('营业 0 家'), 'Open 0 shops');
    expect(app.tr('7月'), 'Jul');
    expect(app.tr('¥105 · 2 顿 · 均 ¥52.5'), '¥105 · 2 meals · avg ¥52.5');

    formatEnglish = true;
    try {
      expect(fmtMonth(DateTime(2026, 12)), 'Dec 2026');
      expect(fmtWeekday(DateTime(2026, 12, 6)), 'Sun');
      expect(fmtRelative(DateTime.now()), 'Today');
      expect(fmtMoney(12000), '¥12.0k');
      expect(fmtPriceInfo(PriceInfo()), 'No price');
    } finally {
      formatEnglish = false;
    }
  });

  test('统计按店铺、渠道与标签汇总', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    final shop = Shop(name: '面馆', delivery: true, dineIn: true);
    await app.saveShop(shop);
    await app.saveMeal(
      Meal(
        shopId: shop.id,
        shopName: shop.name,
        total: 30,
        channel: MealChannel.delivery,
        tags: const ['加班餐'],
        eatenAt: DateTime.now(),
      ),
    );
    await app.saveMeal(
      Meal(
        shopId: shop.id,
        shopName: shop.name,
        total: 20,
        channel: MealChannel.dineIn,
        tags: const ['加班餐', '聚餐'],
        eatenAt: DateTime.now(),
      ),
    );

    expect(app.shopSpending().first.name, '面馆');
    expect(app.shopSpending().first.total, 50);
    expect(app.channelCounts()[MealChannel.delivery], 1);
    expect(app.channelCounts()[MealChannel.dineIn], 1);
    expect(app.mealTagSpending().first.tag, '加班餐');
    expect(app.mealTagSpending().first.total, 50);
    expect(app.allMealTags, containsAll(['加班餐', '聚餐']));
    expect(app.monthlyStats(1).first.total, 50);
  });

  test('统计缓存会随用餐数据更新失效', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    expect(app.mealSpend, 0);
    expect(app.averageMealRating, 0);

    final meal = Meal(
      shopName: '面馆',
      total: 42,
      rating: 4,
      items: [MealItem(name: '牛肉面', price: 42)],
    );
    await app.saveMeal(meal);
    expect(app.mealSpend, 42);
    expect(app.mealSpendThisMonth, 42);
    expect(app.averageMealRating, 4);
    expect(app.shopSpending().first.total, 42);
    expect(app.dishRanking().first.name, '牛肉面');

    // 同一条记录改价改评分后，缓存必须失效。
    await app.saveMeal(
      Meal(
        id: meal.id,
        shopName: '面馆',
        total: 100,
        rating: 5,
        items: [MealItem(name: '牛肉面', price: 100)],
      ),
    );
    expect(app.mealSpend, 100);
    expect(app.averageMealRating, 5);
    expect(app.shopSpending().first.total, 100);

    await app.deleteMeal(meal.id);
    expect(app.mealSpend, 0);
    expect(app.mealCountThisMonth, 0);
    expect(app.averageMealRating, 0);
    expect(app.dishRanking(), isEmpty);
  });

  test('预算按月份保存并进入备份', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    final november = DateTime(2026, 11);
    await app.setBudgetFor(november, 1500);
    expect(app.budgetFor(november), 1500);

    final reloaded = AppState(fixture.repo);
    await reloaded.load();
    expect(reloaded.budgetFor(november), 1500);
    expect(
      reloaded.exportMap()['settings']['monthlyBudgets'],
      containsPair(AppState.monthKey(november), 1500.0),
    );
  });

  test('用餐支持餐次、实付与人数', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    await app.saveMeal(
      Meal(
        shopName: '面馆',
        total: 30,
        actualTotal: 28,
        discount: 2,
        people: 2,
        slot: MealSlot.dinner,
        eatenAt: DateTime(2026, 12, 3, 19),
      ),
    );
    final meal = app.meals.single;
    expect(meal.effectiveTotal, 28);
    expect(meal.perPerson, 14);
    expect(app.slotCounts()[MealSlot.dinner], 1);
    expect(app.mealSpend, 28);

    final backup = app.exportMap();
    final target = await _fresh();
    await target.app.importData(backup, overwrite: true);
    expect(target.app.meals.single.actualTotal, 28);
    expect(target.app.meals.single.slot, MealSlot.dinner);
  });

  test('删除店铺进回收站并可恢复用餐', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    final shop = Shop(name: '面馆');
    await app.saveShop(shop);
    await app.saveMeal(
      Meal(
        shopId: shop.id,
        shopName: shop.name,
        total: 30,
        eatenAt: DateTime.now(),
      ),
    );

    await app.deleteShop(shop.id);
    expect(app.shops, isEmpty);
    expect(app.meals, isEmpty);
    expect(app.trash.single.kind, 'shop');

    await app.restoreTrash(app.trash.single.id);
    expect(app.shops.single.name, '面馆');
    expect(app.meals.single.shopName, '面馆');
    expect(app.trash, isEmpty);
  });

  test('菜品排行按份数与花销聚合', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    await app.saveMeal(
      Meal(
        shopName: '面馆',
        total: 30,
        items: [
          MealItem(name: '牛肉面', price: 22, qty: 2),
          MealItem(name: '卤蛋', price: 3, qty: 1),
        ],
        eatenAt: DateTime.now(),
      ),
    );
    await app.saveMeal(
      Meal(
        shopName: '卤味店',
        total: 18,
        items: [MealItem(name: '卤蛋', price: 6, qty: 3)],
        eatenAt: DateTime.now().subtract(Duration(days: 1)),
      ),
    );

    expect(app.dishRanking().first.name, '卤蛋');
    expect(app.dishRanking().first.count, 4);
    expect(app.dishSpending().first.name, '牛肉面');
    expect(app.dishSpending().first.total, 44);
    expect(app.dishSpending(limit: 1).length, 1);
  });

  test('清空数据会清掉购物清单和最近搜索', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    await app.addShoppingItem(ShoppingItem(name: '牛腩', quantity: 2, unit: '斤'));
    await app.addRecentSearch('KFC');
    expect(app.shoppingList.items, isNotEmpty);
    expect(app.recentSearches, isNotEmpty);

    await app.clearAll();
    expect(app.shoppingList.items, isEmpty);
    expect(app.recentSearches, isEmpty);

    final reloaded = AppState(fixture.repo);
    await reloaded.load();
    expect(reloaded.shoppingList.items, isEmpty);
    expect(reloaded.recentSearches, isEmpty);
  });

  test('合并导入会补进备份里的购物清单', () async {
    final source = await _fresh();
    await source.app.addShoppingItem(
      ShoppingItem(name: '番茄', quantity: 3, unit: '个'),
    );
    final backup = source.app.exportMap();

    final target = await _fresh();
    await target.app.addShoppingItem(
      ShoppingItem(name: '牛腩', quantity: 1, unit: '斤'),
    );
    await target.app.importData(backup, overwrite: false);
    expect(
      target.app.shoppingList.items.map((item) => item.name),
      containsAll(['牛腩', '番茄']),
    );

    // 重复合并导入不会把已有材料再加一遍。
    await target.app.importData(backup, overwrite: false);
    expect(target.app.shoppingList.items.length, 2);
  });

  test('统计按月份过滤评分和菜品排行', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    await app.saveMeal(
      Meal(
        shopName: '面馆',
        total: 30,
        rating: 5,
        items: [MealItem(name: '牛肉面', price: 30)],
        eatenAt: DateTime(2026, 11, 2),
      ),
    );
    await app.saveMeal(
      Meal(
        shopName: '烧烤店',
        total: 60,
        rating: 3,
        items: [MealItem(name: '烤鸡翅', price: 60)],
        eatenAt: DateTime(2026, 12, 2),
      ),
    );

    expect(app.averageMealRatingFor(DateTime(2026, 11)), 5);
    expect(app.averageMealRatingFor(DateTime(2026, 12)), 3);
    expect(app.dishRanking(month: DateTime(2026, 11)).single.name, '牛肉面');
    expect(app.dishSpending(month: DateTime(2026, 12)).single.name, '烤鸡翅');
    expect(
      app.dishRanking(month: DateTime(2026, 11)).map((item) => item.name),
      isNot(contains('烤鸡翅')),
    );
  });

  test('优惠会进入实付金额，人数至少为 1', () async {
    final meal = Meal(shopName: '面馆', total: 30, discount: 5);
    expect(meal.effectiveTotal, 25);
    expect(
      Meal(
        shopName: '面馆',
        total: 30,
        actualTotal: 28,
        discount: 5,
      ).effectiveTotal,
      28,
    );
    expect(Meal(shopName: '面馆', total: 30, people: 0).people, 1);
  });

  test('改店名会同步历史用餐里的店名', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    final shop = Shop(name: '老面馆');
    await app.saveShop(shop);
    await app.saveMeal(Meal(shopId: shop.id, shopName: shop.name, total: 20));
    await app.saveShop(shop.withName('新面馆'));
    expect(app.meals.single.shopName, '新面馆');

    final reloaded = AppState(fixture.repo);
    await reloaded.load();
    expect(reloaded.meals.single.shopName, '新面馆');
  });

  test('合并菜谱不会丢掉无标题的步骤', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    final first = Recipe(
      title: '番茄牛腩',
      steps: [RecipeStep(description: '焯水')],
    );
    final second = Recipe(
      title: '番茄 牛腩',
      steps: [RecipeStep(description: '慢炖')],
    );
    await app.saveRecipe(first);
    await app.saveRecipe(second);
    await app.mergeRecipes(first.id, [second.id]);
    final merged = app.recipe(first.id)!;
    expect(
      merged.steps.map((step) => step.description),
      containsAll(['焯水', '慢炖']),
    );
  });

  test('大数据量下统计与图片扫描保持可用', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    for (var i = 0; i < 180; i++) {
      await app.saveRecipe(
        Recipe(title: '菜谱 $i', cover: 'cover-$i.jpg', tags: ['标签 ${i % 8}']),
      );
    }
    final now = DateTime.now();
    for (var i = 0; i < 500; i++) {
      await app.saveMeal(
        Meal(
          shopName: '店铺 ${i % 20}',
          total: 20 + (i % 30).toDouble(),
          items: [
            for (var j = 0; j < 3; j++)
              MealItem(name: '菜品 ${(i + j) % 40}', price: 8, qty: 1),
          ],
          tags: ['标签 ${i % 8}'],
          eatenAt: now.subtract(Duration(days: i % 240)),
        ),
      );
    }

    final watch = Stopwatch()..start();
    final ranking = app.dishRanking(limit: 8);
    final spending = app.dishSpending(limit: 8);
    final refs = app.imageReferences();
    final months = app.monthlyStats(12);
    final duplicates = app.duplicateGroups();
    watch.stop();

    expect(ranking.length, 8);
    expect(spending.length, 8);
    expect(refs.length, 180);
    expect(months.length, 12);
    expect(duplicates, isEmpty);
    expect(
      watch.elapsed,
      lessThan(const Duration(seconds: 10)),
      reason: '大数据量聚合不应出现明显卡顿',
    );
  });

  test('回收站里的图片不会被当成孤儿图片', () async {
    final fixture = await _fresh();
    final app = fixture.app;
    final recipe = Recipe(title: '带图菜', cover: 'trash.jpg');
    await app.saveRecipe(recipe);
    await app.deleteRecipe(recipe.id);
    expect(app.referencedImageNames(), contains('trash.jpg'));
    expect(app.imageReferences()['trash.jpg']!.join(), contains('回收站'));
  });
}
