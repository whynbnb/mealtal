import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealtal/app.dart';
import 'package:mealtal/data/models.dart';
import 'package:mealtal/data/repository.dart';
import 'package:mealtal/state/app_state.dart';
import 'package:mealtal/state/timer_service.dart';
import 'package:mealtal/ui/pages/shop_detail_page.dart';
import 'package:mealtal/ui/widgets/cards.dart';
import 'package:mealtal/ui/widgets/navigation_menu.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<Database> _memoryDb() {
  return databaseFactory.openDatabase(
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
          'CREATE TABLE brands (id TEXT PRIMARY KEY, data TEXT NOT NULL, '
          'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE shops (id TEXT PRIMARY KEY, data TEXT NOT NULL, '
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
}

Future<AppState> _seed() async {
  final repo = Repository(await _memoryDb());

  await repo.saveRecipe(
    Recipe(
      title: '铸铁锅番茄牛腩',
      summary: '小火慢炖两小时，锅气很足',
      minutes: 130,
      servings: 3,
      rating: 5,
      tags: const ['下饭', '炖菜', '周末'],
      ingredients: [
        Ingredient(name: '牛腩', amount: '800g', note: '切三厘米块'),
        Ingredient(name: '番茄', amount: '4 个'),
        Ingredient(name: '洋葱', amount: '半个'),
      ],
      steps: [
        RecipeStep(title: '焯水', description: '冷水下锅，煮开撇沫', minutes: 10),
        RecipeStep(title: '炒底', description: '洋葱炒到透明，再下番茄炒出汁'),
        RecipeStep(title: '慢炖', description: '加水没过肉，小火 90 分钟', minutes: 90),
      ],
    ),
  );
  await repo.saveRecipe(
    Recipe(
      title: '一个特别长的菜谱名字用来测试卡片标题溢出是不是会被正确截断',
      summary: '这一行也故意写得很长很长很长很长很长很长很长很长很长很长',
      minutes: 5,
      rating: 3.5,
      tags: const ['快手'],
      ingredients: [Ingredient(name: '鸡蛋', amount: '2 个')],
      steps: [RecipeStep(description: '打散下锅')],
    ),
  );

  final noodle = Shop(
    name: '巷口那家牛肉面',
    category: '面馆',
    address: '某某路 123 号，地铁口出来右转第二个巷子',
    phone: '13800000000',
    rating: 4.5,
    note: '下午两点后不用排队，加辣要提前说。',
    delivery: true,
    dineIn: true,
    dishes: [
      ShopDish(name: '招牌牛肉面', price: 22, note: '汤浓，面偏硬'),
      ShopDish(name: '卤蛋', price: 3),
    ],
  );
  await repo.saveShop(noodle);

  final bbq = Shop(
    name: '深夜烧烤摊',
    category: '烧烤',
    rating: 4,
    favorite: true,
    closed: true,
    delivery: false,
    dineIn: true,
    dishes: [ShopDish(name: '烤鸡翅', price: 8)],
  );
  await repo.saveShop(bbq);

  // 连锁品牌：共享菜单 + 门店改价 + 门店特有菜
  final kfc = Brand(
    name: 'KFC',
    category: '快餐',
    note: '共享菜单，学府路店部分单品单独定价',
    dishes: [
      BrandDish(name: '香辣鸡腿堡', price: 21),
      BrandDish(name: '原味鸡', price: 12),
    ],
  );
  await repo.saveBrand(kfc);
  await repo.saveShop(
    Shop(
      name: 'KFC（学府路店）',
      category: '快餐',
      address: '学府路 88 号',
      brandId: kfc.id,
      priceOverrides: {kfc.dishes.first.id: 23},
      delivery: true,
      dineIn: true,
      dishes: [ShopDish(name: '限定蛋挞', price: 6)],
    ),
  );
  await repo.saveShop(
    Shop(
      name: 'KFC（中山路店）',
      category: '快餐',
      address: '中山路 12 号',
      brandId: kfc.id,
      delivery: true,
      dineIn: false,
    ),
  );

  final now = DateTime.now();
  for (var i = 0; i < 6; i++) {
    final shop = i.isEven ? noodle : bbq;
    final dish = shop.dishes.first;
    await repo.saveMeal(
      Meal(
        shopId: shop.id,
        shopName: shop.name,
        items: [
          MealItem(
            dishId: dish.id,
            name: dish.name,
            price: dish.price,
            qty: 1 + i % 2,
          ),
        ],
        total: 30 + i * 5,
        rating: 4,
        channel: i.isEven ? MealChannel.delivery : MealChannel.dineIn,
        platform: i.isEven ? '美团' : '',
        eatenAt: now.subtract(Duration(days: i * 9)),
        note: '还不错。',
        favorite: i == 0,
      ),
    );
  }

  final state = AppState(repo);
  await state.load();
  await state.setLanguage(AppLanguage.chinese);
  return state;
}

Future<void> _pumpApp(WidgetTester tester, AppState state, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  await tester.pumpWidget(
    ChangeNotifierProvider<AppState>.value(value: state, child: MealtalApp()),
  );
  await tester.pumpAndSettle();
}

/// 宽屏点侧栏，窄屏点底栏，用固定的 Key 避免误点到页面内容。
Future<void> _tapTab(WidgetTester tester, int index) async {
  final sidebar = find.byKey(ValueKey<String>('nav-$index'));
  final bottom = find.byKey(ValueKey<String>('tab-$index'));
  await tester.tap(sidebar.evaluate().isNotEmpty ? sidebar : bottom);
  await tester.pumpAndSettle();
}

Future<void> _openMorePage(WidgetTester tester, String label) async {
  await tester.tap(find.text('更多').first);
  await tester.pumpAndSettle();
  final target = find.descendant(
    of: find.byType(MoreSheet),
    matching: find.text(label),
  );
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    TimerService.instance.autoStartEnabled = false;
  });

  tearDown(() {
    for (final timer in TimerService.instance.timers.toList()) {
      TimerService.instance.cancel(timer.id);
    }
  });

  testWidgets('启动时先显示加载页，数据读完再进入主界面', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = AppState(Repository(await _memoryDb()));
      await state.setLanguage(AppLanguage.chinese);
    });
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(value: state, child: MealtalApp()),
    );
    await tester.pump();
    expect(find.text('正在读取本机数据…'), findsOneWidget);

    await tester.runAsync(() async {
      await state.load();
    });
    await tester.pumpAndSettle();
    expect(find.text('正在读取本机数据…'), findsNothing);
    expect(find.text('今天吃什么'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('宽屏与窄屏下所有主页面都能正常渲染', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await _seed();
    });
    addTearDown(tester.view.reset);

    await _pumpApp(tester, state, const Size(1280, 900));
    expect(tester.takeException(), isNull);

    // 菜谱 → 详情
    await _tapTab(tester, 1);
    expect(find.byType(RecipeCard), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(RecipeCard).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 菜谱详情 → 购物清单 → 步骤计时器
    await tester.tap(find.text('清单'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _back(tester);
    await _back(tester);

    final beef = find.text('铸铁锅番茄牛腩');
    await tester.ensureVisible(beef);
    await tester.pumpAndSettle();
    await tester.tap(beef);
    await tester.pumpAndSettle();

    final timerChip = find.textContaining('分钟 · 计时').first;
    await tester.ensureVisible(timerChip);
    await tester.pumpAndSettle();
    await tester.tap(timerChip);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _back(tester);

    await _back(tester);

    // 品牌 → 品牌详情
    await _tapTab(tester, 2);
    expect(find.byType(BrandCard), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(BrandCard).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _back(tester);

    // 店铺 → 详情 → 记一顿
    await _tapTab(tester, 3);
    expect(find.byType(ShopCard), findsWidgets);
    expect(tester.takeException(), isNull);

    // 歇业店铺默认隐藏，打开筛选后可见
    expect(find.text('深夜烧烤摊'), findsNothing);
    await tester.tap(find.textContaining('含歇业'));
    await tester.pumpAndSettle();
    expect(find.text('深夜烧烤摊'), findsWidgets);
    expect(tester.takeException(), isNull);

    // 歇业详情有提示，且不能记新的一顿
    final bbqTile = find.text('深夜烧烤摊').first;
    await tester.ensureVisible(bbqTile);
    await tester.pumpAndSettle();
    await tester.tap(bbqTile);
    await tester.pumpAndSettle();
    expect(find.textContaining('已标记歇业'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _back(tester);

    // 同类店铺：学府路店的详情页会推荐同分类的中山路店
    final kfc = find.text('KFC（学府路店）');
    await tester.ensureVisible(kfc);
    await tester.pumpAndSettle();
    await tester.tap(kfc);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('同类店铺 · SAME CATEGORY'),
      400,
      scrollable: find
          .descendant(
            of: find.byType(ShopDetailPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('同类店铺 · SAME CATEGORY'), findsOneWidget);
    expect(find.text('KFC（中山路店）'), findsWidgets);
    expect(tester.takeException(), isNull);
    await _back(tester);

    await tester.tap(find.byType(ShopCard).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('记一顿').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _back(tester);
    await _back(tester);

    // 用餐 → 编辑
    await _tapTab(tester, 4);
    expect(find.byType(MealTile), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(MealTile).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _back(tester);

    await _tapTab(tester, 5);
    expect(find.text('吃饭账本'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _tapTab(tester, 6);
    expect(tester.takeException(), isNull);

    await _tapTab(tester, 0);
    expect(tester.takeException(), isNull);

    // 随机决定：进入随机页，自动摇一次，再摇一次
    await tester.tap(find.text('摇一次').first);
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(Duration(milliseconds: 80)),
    );
    expect(find.text('DICE / 随机决定'), findsOneWidget);
    expect(find.text('#快手'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('摇一次').first);
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(Duration(milliseconds: 80)),
    );
    expect(tester.takeException(), isNull);
    await _back(tester);

    // 空状态的新建用餐页（还没选店）
    await tester.tap(find.text('记一顿').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _back(tester);

    // 窄屏
    await _pumpApp(tester, state, const Size(420, 900));
    expect(tester.takeException(), isNull);

    await _tapTab(tester, 1);
    expect(tester.takeException(), isNull);

    await _tapTab(tester, 0);
    await _openMorePage(tester, '品牌');
    expect(tester.takeException(), isNull);

    // 品牌详情 → 以品牌预选开新店 → 切换品牌弹窗
    await tester.tap(find.byType(BrandCard).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('添加店铺').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('更换品牌').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byIcon(Icons.close_rounded),
      ),
    );
    await tester.pumpAndSettle();
    await _back(tester);
    await _back(tester);

    await _tapTab(tester, 3);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(ShopCard).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('记一顿').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _back(tester);
    await _back(tester);

    await _tapTab(tester, 4);
    expect(tester.takeException(), isNull);

    await _tapTab(tester, 0);
    await _openMorePage(tester, '统计');
    expect(tester.takeException(), isNull);
  });

  testWidgets('320 宽手机不出现布局溢出', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await _seed();
    });
    addTearDown(tester.view.reset);

    await _pumpApp(tester, state, const Size(320, 720));
    expect(tester.takeException(), isNull);
    for (final label in ['菜谱', '品牌', '店铺', '用餐', '统计', '设置']) {
      await _tapTab(tester, 0);
      await _openMorePage(tester, label);
      expect(tester.takeException(), isNull, reason: '$label 在 320 宽下溢出');
      if (label == '菜谱') {
        await tester.tap(find.byType(RecipeCard).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '菜谱详情在 320 宽下溢出');
        await tester.tap(find.text('做菜'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '烹饪模式在 320 宽下溢出');
        await _back(tester);
        await _back(tester);
      }
    }
    expect(find.byKey(const ValueKey<String>('tab-more')), findsOneWidget);
    await _tapTab(tester, 0);
    expect(find.byKey(const ValueKey<String>('tab-more')), findsNothing);
  });

  testWidgets('手机总览使用紧凑快捷入口与两列统计', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await _seed();
    });
    addTearDown(tester.view.reset);

    await _pumpApp(tester, state, const Size(360, 800));
    expect(
      find.byKey(const ValueKey<String>('dashboard-quick-actions')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull, reason: '总览快捷入口在手机宽度下溢出');

    final first = tester.getTopLeft(
      find.byKey(const ValueKey<String>('dash-stat-0')),
    );
    final second = tester.getTopLeft(
      find.byKey(const ValueKey<String>('dash-stat-1')),
    );
    final third = tester.getTopLeft(
      find.byKey(const ValueKey<String>('dash-stat-2')),
    );
    expect(first.dy, second.dy);
    expect(first.dx, lessThan(second.dx));
    expect(third.dy, greaterThan(first.dy));

    await tester.tap(find.text('摇一次').first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull, reason: '随机页在手机宽度下溢出');
    await _back(tester);

    await tester.tap(find.text('日历').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '日历页在手机宽度下溢出');
    await _back(tester);

    await _tapTab(tester, 0);
    await _openMorePage(tester, '统计');
    final tileA = tester.getTopLeft(
      find.byKey(const ValueKey<String>('stats-tile-0')),
    );
    final tileB = tester.getTopLeft(
      find.byKey(const ValueKey<String>('stats-tile-1')),
    );
    final tileC = tester.getTopLeft(
      find.byKey(const ValueKey<String>('stats-tile-2')),
    );
    expect(tileA.dy, tileB.dy);
    expect(tileA.dx, lessThan(tileB.dx));
    expect(tileC.dy, greaterThan(tileA.dy));
    expect(tester.takeException(), isNull, reason: '统计页在手机宽度下溢出');
  });

  testWidgets('320 宽下购物清单和新建表单不溢出', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await _seed();
    });
    addTearDown(tester.view.reset);

    await _pumpApp(tester, state, const Size(320, 720));

    await tester.tap(find.text('摇一次').first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull, reason: '随机页在 320 宽下溢出');
    await _back(tester);

    await tester.tap(find.text('日历').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '日历在 320 宽下溢出');
    await _back(tester);

    await tester.tap(find.text('搜索').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '搜索页在 320 宽下溢出');
    await _back(tester);

    await _tapTab(tester, 0);
    await _openMorePage(tester, '菜谱');

    await tester.tap(find.text('购物清单'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '购物清单在 320 宽下溢出');
    await tester.tap(find.text('添加').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '添加购物项弹窗在 320 宽下溢出');
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    await _back(tester);

    await tester.tap(find.text('新建菜谱'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '新建菜谱在 320 宽下溢出');
    await _back(tester);

    await _tapTab(tester, 0);
    await _openMorePage(tester, '店铺');
    await tester.tap(find.text('添加店铺'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '添加店铺在 320 宽下溢出');
    await _back(tester);

    await _tapTab(tester, 0);
    await _openMorePage(tester, '品牌');
    await tester.tap(find.text('添加品牌'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '添加品牌在 320 宽下溢出');
    await _back(tester);

    await _tapTab(tester, 0);
    await _openMorePage(tester, '用餐');
    await tester.tap(find.text('记一顿'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '记一顿在 320 宽下溢出');
  });

  testWidgets('全局搜索能找到品牌和菜谱', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await _seed();
    });
    addTearDown(tester.view.reset);

    await _pumpApp(tester, state, const Size(1280, 900));
    await tester.tap(find.text('搜索'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'KFC');
    await tester.pumpAndSettle();
    expect(find.textContaining('KFC（学府路店）'), findsOneWidget);
    expect(find.textContaining('KFC（中山路店）'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byType(TextField).first, '牛腩');
    await tester.pumpAndSettle();
    expect(find.text('铸铁锅番茄牛腩'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('日历按月展示用餐', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await _seed();
    });
    addTearDown(tester.view.reset);

    await _pumpApp(tester, state, const Size(1280, 900));
    await tester.tap(find.text('日历'));
    await tester.pumpAndSettle();
    expect(find.text('吃饭日历'), findsOneWidget);
    expect(find.textContaining('年'), findsWidgets);
    expect(find.text('记一顿'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('月度预算能在统计页设置', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await _seed();
    });
    addTearDown(tester.view.reset);

    await _pumpApp(tester, state, const Size(1280, 900));
    await _tapTab(tester, 5);
    expect(find.text('月度预算 · BUDGET'), findsOneWidget);
    await tester.ensureVisible(find.text('¥2000'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('¥2000'));
    await tester.pumpAndSettle();
    expect(state.monthlyBudget, 2000);
    expect(find.textContaining('预算 ¥2000'), findsOneWidget);
    expect(find.textContaining('剩余 ¥'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('回收站可以从设置页打开', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await _seed();
    });
    addTearDown(tester.view.reset);

    await _pumpApp(tester, state, const Size(1280, 900));
    await _tapTab(tester, 6);
    await tester.ensureVisible(find.text('打开回收站'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('打开回收站'));
    await tester.pumpAndSettle();
    expect(find.text('回收站是空的'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('菜谱详情可以进入烹饪模式', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await _seed();
    });
    addTearDown(tester.view.reset);

    await _pumpApp(tester, state, const Size(1280, 900));
    await _tapTab(tester, 1);
    await tester.ensureVisible(find.text('铸铁锅番茄牛腩'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('铸铁锅番茄牛腩'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('做菜'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('做菜'));
    await tester.pumpAndSettle();
    expect(find.textContaining('步骤 1 /'), findsOneWidget);
    expect(find.textContaining('分钟 · 开计时'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('快捷键打开命令面板', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await _seed();
    });
    addTearDown(tester.view.reset);

    await _pumpApp(tester, state, const Size(1280, 900));
    await tester.tap(find.byKey(const ValueKey<String>('nav-commands')));
    await tester.pumpAndSettle();
    expect(find.text('输入命令或页面名…'), findsOneWidget);
    expect(find.text('全局搜索'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('英文空数据页面不残留中文', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await _seed();
      await state.clearAll();
      await state.setLanguage(AppLanguage.english);
    });
    addTearDown(tester.view.reset);

    await _pumpApp(tester, state, const Size(1280, 900));
    final chinese = <String>[];
    for (final index in [0, 1, 2, 3, 4, 5, 6]) {
      await _tapTab(tester, index);
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        final data = text.data ?? '';
        if (RegExp(r'[\u4e00-\u9fa5]').hasMatch(data)) chinese.add(data);
      }
    }
    expect(chinese.toSet(), isEmpty, reason: chinese.toSet().join('\n'));
  });

  testWidgets('英文与浅色主题能正常渲染', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await _seed();
      await state.setLanguage(AppLanguage.english);
      await state.setThemeMode(AppThemeMode.light);
    });
    addTearDown(tester.view.reset);

    await _pumpApp(tester, state, const Size(1280, 900));
    expect(find.text('Overview'), findsWidgets);
    expect(find.text('What to eat today'), findsOneWidget);
    expect(find.text('菜谱 3 道 · 品牌 1 个 · 店铺 11 家 · 用餐 7 顿'), findsNothing);
    expect(tester.takeException(), isNull);

    await _tapTab(tester, 6);
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('数据 · DATA'), findsNothing);
    expect(find.text('DATA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('设置页可以调整手机底栏导航', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await _seed();
    });
    addTearDown(tester.view.reset);

    await _pumpApp(tester, state, const Size(1280, 900));
    await _tapTab(tester, 6);
    expect(find.text('导航 · NAVIGATION'), findsOneWidget);
    await tester.ensureVisible(find.text('3 个入口'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3 个入口'));
    await tester.pumpAndSettle();
    expect(state.mobileTabs.length, 3);
    expect(state.mobileTabs.first, 'overview');
    expect(tester.takeException(), isNull);
  });

  testWidgets('切换语言与主题时停留在设置页', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await _seed();
      await state.setLanguage(AppLanguage.chinese);
    });
    addTearDown(tester.view.reset);

    await _pumpApp(tester, state, const Size(1280, 900));
    await _tapTab(tester, 6);
    expect(find.text('语言 · LANGUAGE'), findsOneWidget);

    await tester.tap(find.text('英文'));
    await tester.pumpAndSettle();
    expect(find.textContaining('LANGUAGE'), findsWidgets);
    expect(find.text('What to eat today'), findsNothing, reason: '不应跳回首页');
    expect(tester.takeException(), isNull);

    await tester.runAsync(() => state.setThemeMode(AppThemeMode.light));
    await tester.pumpAndSettle();
    expect(find.textContaining('LANGUAGE'), findsWidgets);
    expect(find.text('What to eat today'), findsNothing, reason: '不应跳回首页');
    expect(tester.takeException(), isNull);
  });
}
