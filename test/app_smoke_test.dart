import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mealtal/app.dart';
import 'package:mealtal/data/models.dart';
import 'package:mealtal/data/repository.dart';
import 'package:mealtal/state/app_state.dart';
import 'package:mealtal/ui/widgets/cards.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<Database> _memoryDb() {
  return databaseFactory.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE recipes (id TEXT PRIMARY KEY, data TEXT NOT NULL, '
          'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE takeouts (id TEXT PRIMARY KEY, data TEXT NOT NULL, '
          'ordered_at INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE shops (id TEXT PRIMARY KEY, data TEXT NOT NULL, '
          'created_at INTEGER NOT NULL)',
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

  final now = DateTime.now();
  for (var i = 0; i < 6; i++) {
    await repo.saveTakeout(
      Takeout(
        shopName: i.isEven ? '兰州拉面（某某路店）' : '一家名字很长很长很长的烧腊店',
        platform: i.isEven ? '美团' : '饿了么',
        dishes: '牛肉面 + 卤蛋 + 冰峰汽水 + 一份凉拌黄瓜',
        price: 28.5 + i * 7,
        rating: (i % 5).toDouble() + 0.5,
        orderedAt: now.subtract(Duration(days: i * 9)),
        note: '汤头不错，面有点软。',
        favorite: i == 0,
      ),
    );
  }

  await repo.saveShop(
    Shop(
      name: '巷口那家牛肉面',
      category: '面馆',
      address: '某某路 123 号，地铁口出来右转第二个巷子',
      phone: '13800000000',
      rating: 4.5,
      note: '下午两点后不用排队，加辣要提前说。',
      dishes: [
        ShopDish(name: '招牌牛肉面', price: 22, note: '汤浓，面偏硬'),
        ShopDish(name: '卤蛋', price: 3),
      ],
    ),
  );
  await repo.saveShop(
    Shop(
      name: '深夜烧烤摊',
      category: '烧烤',
      rating: 4,
      favorite: true,
      dishes: [ShopDish(name: '烤鸡翅', price: 8)],
    ),
  );

  final state = AppState(repo);
  await state.load();
  return state;
}

Future<void> _pumpApp(WidgetTester tester, AppState state, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  await tester.pumpWidget(
    ChangeNotifierProvider<AppState>.value(
      value: state,
      child: const MealtalApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapNav(WidgetTester tester, IconData icon) async {
  await tester.tap(find.byIcon(icon).first);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('宽屏与窄屏下所有主页面都能正常渲染', (tester) async {
    late AppState state;
    await tester.runAsync(() async {
      state = await _seed();
    });
    addTearDown(tester.view.reset);

    await _pumpApp(tester, state, const Size(1280, 900));
    expect(tester.takeException(), isNull);

    await _tapNav(tester, Icons.menu_book_rounded);
    expect(find.byType(RecipeCard), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byType(RecipeCard).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
    await tester.pumpAndSettle();

    await _tapNav(tester, Icons.delivery_dining_rounded);
    expect(tester.takeException(), isNull);

    await _tapNav(tester, Icons.storefront_rounded);
    expect(tester.takeException(), isNull);

    await _tapNav(tester, Icons.tune_rounded);
    expect(tester.takeException(), isNull);

    await _tapNav(tester, Icons.grid_view_rounded);
    expect(tester.takeException(), isNull);

    await _pumpApp(tester, state, const Size(420, 900));
    expect(tester.takeException(), isNull);

    await _tapNav(tester, Icons.menu_book_rounded);
    expect(tester.takeException(), isNull);

    await _tapNav(tester, Icons.delivery_dining_rounded);
    expect(tester.takeException(), isNull);

    await _tapNav(tester, Icons.storefront_rounded);
    expect(tester.takeException(), isNull);

    await _tapNav(tester, Icons.tune_rounded);
    expect(tester.takeException(), isNull);
  });
}
