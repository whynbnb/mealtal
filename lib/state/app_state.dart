import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../l10n/en.dart';

import '../data/image_store.dart';
import '../data/models.dart';
import '../data/repository.dart';

enum AppLanguage {
  system('system'),
  chinese('zh'),
  english('en');

  const AppLanguage(this.code);

  final String code;

  static AppLanguage parse(Object? value) {
    for (final item in values) {
      if (item.code == value?.toString()) return item;
    }
    return AppLanguage.system;
  }
}

enum AppThemeMode {
  system('system'),
  light('light'),
  dark('dark');

  const AppThemeMode(this.code);

  final String code;

  static AppThemeMode parse(Object? value) {
    for (final item in values) {
      if (item.code == value?.toString()) return item;
    }
    return AppThemeMode.system;
  }
}

/// 全应用共享的数据状态。
class AppState extends ChangeNotifier {
  AppState(this._repo);

  final Repository _repo;

  bool loading = true;
  String? error;

  List<Recipe> recipes = <Recipe>[];
  List<Brand> brands = <Brand>[];
  List<Shop> shops = <Shop>[];
  List<Meal> meals = <Meal>[];
  ShoppingList shoppingList = ShoppingList();
  List<TrashEntry> trash = <TrashEntry>[];
  List<DiceHistoryEntry> diceHistory = <DiceHistoryEntry>[];

  /// 随机时避开最近 N 天内吃过的店和菜；0 表示不限。
  int avoidDays = 0;
  double monthlyBudget = 0;
  AppLanguage language = AppLanguage.system;
  AppThemeMode themeMode = AppThemeMode.system;

  Locale get locale {
    switch (language) {
      case AppLanguage.chinese:
        return const Locale('zh', 'CN');
      case AppLanguage.english:
        return const Locale('en', 'US');
      case AppLanguage.system:
        return Platform.localeName.toLowerCase().startsWith('zh')
            ? const Locale('zh', 'CN')
            : const Locale('en', 'US');
    }
  }

  bool get isEnglish => locale.languageCode == 'en';

  /// 中文原文在英文模式下查字典；没收录的文案保留中文。
  String tr(String text) => isEnglish ? (enStrings[text] ?? text) : text;

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      recipes = await _repo.recipes();
      brands = await _repo.brands();
      shops = await _repo.shops();
      meals = await _repo.meals();
      shoppingList = await _repo.shoppingList();
      trash = await _repo.trashEntries();
      diceHistory = await _repo.diceHistory();
      avoidDays = int.tryParse(await _repo.pref('avoidDays') ?? '') ?? 0;
      monthlyBudget =
          double.tryParse(await _repo.pref('monthlyBudget') ?? '') ?? 0;
      language = AppLanguage.parse(await _repo.pref('language'));
      themeMode = AppThemeMode.parse(await _repo.pref('theme'));
      error = null;
    } catch (e) {
      error = e.toString();
    }
    loading = false;
    notifyListeners();
  }

  // -- 查询 ----------------------------------------------------------------

  Recipe? recipe(String id) {
    for (final item in recipes) {
      if (item.id == id) return item;
    }
    return null;
  }

  Brand? brand(String id) {
    for (final item in brands) {
      if (item.id == id) return item;
    }
    return null;
  }

  List<Shop> shopsOfBrand(String brandId) =>
      shops.where((item) => item.brandId == brandId).toList();

  /// 店铺实际可点的菜单：品牌共享菜单（可覆盖价格）+ 店铺特有菜品。
  List<MenuEntry> menuForShop(Shop shop) =>
      buildMenu(shop, brand(shop.brandId));

  /// 店铺的分类；没填就退回品牌的分类。
  String categoryOf(Shop shop) {
    final own = shop.category.trim();
    if (own.isNotEmpty) return own;
    return brand(shop.brandId)?.category.trim() ?? '';
  }

  /// 同类店铺：同分类的其他店，按评分、最近更新排序。
  List<Shop> similarShops(Shop shop, {int limit = 6}) {
    final category = categoryOf(shop);
    if (category.isEmpty) return const <Shop>[];
    final key = category.toLowerCase();
    final list =
        shops
            .where(
              (item) =>
                  item.id != shop.id &&
                  !item.closed &&
                  categoryOf(item).toLowerCase() == key,
            )
            .toList()
          ..sort((a, b) {
            final byRating = b.rating.compareTo(a.rating);
            return byRating != 0 ? byRating : b.updatedAt.compareTo(a.updatedAt);
          });
    return list.take(limit).toList();
  }

  Shop? shop(String id) {
    for (final item in shops) {
      if (item.id == id) return item;
    }
    return null;
  }

  Meal? meal(String id) {
    for (final item in meals) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> _refreshTrash() async => trash = await _repo.trashEntries();

  List<Meal> mealsForShop(String shopId) =>
      meals.where((item) => item.shopId == shopId).toList();

  /// 店铺继承的标签：店铺标签 + 分类 + 品牌标签与分类，去重后返回。
  List<String> tagsOfShop(Shop shop) {
    final brand = this.brand(shop.brandId);
    final merged = <String>[];
    final seen = <String>{};
    void add(Iterable<String> values) {
      for (final value in values) {
        final tag = value.trim();
        if (tag.isEmpty) continue;
        if (seen.add(tag.toLowerCase())) merged.add(tag);
      }
    }

    add(shop.tags);
    add([shop.category]);
    if (brand != null) {
      add(brand.tags);
      add([brand.category]);
    }
    return merged;
  }

  /// 菜谱标签，菜谱页用来筛选。
  List<String> get allRecipeTags =>
      _rank(recipes.expand((recipe) => recipe.tags));

  /// 店铺标签（含分类与品牌继承），店铺页用来筛选。
  List<String> get allShopTags =>
      _rank(shops.expand(tagsOfShop));

  /// 全应用出现过的标签：菜谱 + 店铺 + 品牌，按使用次数排序，随机器用这个。
  List<String> get allTags => _rank([
    for (final recipe in recipes) ...recipe.tags,
    for (final shop in shops) ...tagsOfShop(shop),
    for (final brand in brands) ...brand.tags,
  ]);

  List<String> _rank(Iterable<String> values) {
    final counts = <String, int>{};
    final names = <String, String>{};
    for (final value in values) {
      final tag = value.trim();
      if (tag.isEmpty) continue;
      final key = tag.toLowerCase();
      counts[key] = (counts[key] ?? 0) + 1;
      names.putIfAbsent(key, () => tag);
    }
    final keys = counts.keys.toList()
      ..sort((a, b) {
        final byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });
    return [for (final key in keys) names[key]!];
  }

  List<String> get allCategories {
    final set = <String>{};
    for (final shop in shops) {
      if (shop.category.trim().isNotEmpty) set.add(shop.category.trim());
    }
    final list = set.toList()..sort();
    return list;
  }

  // -- 菜谱 ----------------------------------------------------------------

  Future<void> saveRecipe(Recipe recipe) async {
    await _repo.saveRecipe(recipe);
    final index = recipes.indexWhere((item) => item.id == recipe.id);
    if (index >= 0) {
      recipes[index] = recipe;
    } else {
      recipes.add(recipe);
    }
    recipes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    notifyListeners();
  }

  Future<void> deleteRecipe(String id) async {
    final item = recipe(id);
    if (item == null) return;
    await _repo.saveTrash(
      TrashEntry(
        kind: 'recipe',
        label: item.title,
        payload: {'recipe': item.toJson()},
      ),
    );
    await _refreshTrash();
    await _repo.deleteRecipe(id);
    recipes.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  // -- 店铺 ----------------------------------------------------------------

  Future<void> saveShop(Shop shop) async {
    await _repo.saveShop(shop);
    final index = shops.indexWhere((item) => item.id == shop.id);
    if (index >= 0) {
      shops[index] = shop;
    } else {
      shops.add(shop);
    }
    shops.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    notifyListeners();
  }

  /// 删店会连带删掉这家店的用餐记录。
  Future<void> deleteShop(String id) async {
    final item = shop(id);
    if (item == null) return;
    final affected = mealsForShop(id);
    await _repo.saveTrash(
      TrashEntry(
        kind: 'shop',
        label: item.name,
        payload: {
          'shop': item.toJson(),
          'meals': [for (final meal in affected) meal.toJson()],
        },
      ),
    );
    await _refreshTrash();
    await _repo.deleteShop(id);
    shops.removeWhere((item) => item.id == id);
    meals.removeWhere((item) => item.shopId == id);
    notifyListeners();
  }

  // -- 品牌 ----------------------------------------------------------------

  Future<void> saveBrand(Brand brand) async {
    await _repo.saveBrand(brand);
    final index = brands.indexWhere((item) => item.id == brand.id);
    if (index >= 0) {
      brands[index] = brand;
    } else {
      brands.add(brand);
    }
    brands.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    notifyListeners();
  }

  /// 删品牌不会丢菜单：把共享菜单按各店当前价格复制成店铺自有菜品，再解除关联。
  Future<void> deleteBrand(String id) async {
    final target = brand(id);
    if (target == null) return;

    final ownedShops = shops.where((item) => item.brandId == id).toList();
    await _repo.saveTrash(
      TrashEntry(
        kind: 'brand',
        label: target.name,
        payload: {
          'brand': target.toJson(),
          'shops': [for (final shop in ownedShops) shop.toJson()],
        },
      ),
    );

    await _refreshTrash();

    for (final shop in shops.where((item) => item.brandId == id).toList()) {
      final materialized = Shop(
        id: shop.id,
        name: shop.name,
        category: shop.category,
        address: shop.address,
        phone: shop.phone,
        rating: shop.rating,
        note: shop.note,
        tags: shop.tags,
        images: shop.images,
        dishes: [
          for (final dish in target.dishes)
            ShopDish(
              name: dish.name,
              price: shop.priceOverrides[dish.id] ?? dish.price,
              note: dish.note,
              image: dish.image,
            ),
          ...shop.dishes,
        ],
        favorite: shop.favorite,
        closed: shop.closed,
        delivery: shop.delivery,
        dineIn: shop.dineIn,
        createdAt: shop.createdAt,
        updatedAt: DateTime.now(),
      );
      await _repo.saveShop(materialized);
      final index = shops.indexWhere((item) => item.id == shop.id);
      if (index >= 0) shops[index] = materialized;
    }

    await _repo.deleteBrand(id);
    brands.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  // -- 用餐 ----------------------------------------------------------------

  Future<void> saveMeal(Meal meal) async {
    await _repo.saveMeal(meal);
    final index = meals.indexWhere((item) => item.id == meal.id);
    if (index >= 0) {
      meals[index] = meal;
    } else {
      meals.add(meal);
    }
    meals.sort((a, b) => b.eatenAt.compareTo(a.eatenAt));
    notifyListeners();
  }

  Future<void> deleteMeal(String id) async {
    final item = meal(id);
    if (item == null) return;
    await _repo.saveTrash(
      TrashEntry(
        kind: 'meal',
        label: item.shopName.isEmpty ? item.summary : item.shopName,
        payload: {'meal': item.toJson()},
      ),
    );
    await _refreshTrash();
    await _repo.deleteMeal(id);
    meals.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  // -- 全局 ----------------------------------------------------------------

  Future<void> clearAll() async {
    await _repo.clearAll();
    recipes = <Recipe>[];
    brands = <Brand>[];
    shops = <Shop>[];
    meals = <Meal>[];
    trash = <TrashEntry>[];
    diceHistory = <DiceHistoryEntry>[];
    notifyListeners();
  }

  // -- 购物清单 ------------------------------------------------------------

  Future<void> saveShoppingList(ShoppingList list) async {
    await _repo.saveShoppingList(list);
    shoppingList = list;
    notifyListeners();
  }

  /// 把一道菜谱的材料并入购物清单；同名且同来源的材料会合并数量。
  Future<int> addRecipeToShopping(Recipe recipe) async {
    var added = 0;
    final next = [...shoppingList.items];
    for (final ingredient in recipe.ingredients) {
      final name = ingredient.name.trim();
      if (name.isEmpty) continue;
      final item = ShoppingItem(
        name: name,
        amount: ingredient.amount,
        note: ingredient.note,
        recipe: recipe.title,
        category: '菜谱',
        quantity: _parseShoppingQuantity(ingredient.amount),
      );
      final index = next.indexWhere((current) => _sameShoppingItem(current, item));
      if (index >= 0) {
        next[index] = _mergeShoppingItem(next[index], item);
      } else {
        next.add(item);
        added++;
      }
    }
    if (next.isEmpty) return 0;
    await saveShoppingList(shoppingList.withItems(next));
    return added;
  }

  /// 手动添加时也按名称、来源与分类合并。
  Future<void> addShoppingItem(ShoppingItem item) async {
    final next = [...shoppingList.items];
    final index = next.indexWhere((current) => _sameShoppingItem(current, item));
    if (index >= 0) {
      next[index] = _mergeShoppingItem(next[index], item);
    } else {
      next.add(item);
    }
    await saveShoppingList(shoppingList.withItems(next));
  }

  static bool _sameShoppingItem(ShoppingItem a, ShoppingItem b) =>
      a.name.trim().toLowerCase() == b.name.trim().toLowerCase() &&
      a.recipe.trim().toLowerCase() == b.recipe.trim().toLowerCase() &&
      a.category.trim().toLowerCase() == b.category.trim().toLowerCase();

  static ShoppingItem _mergeShoppingItem(ShoppingItem old, ShoppingItem incoming) {
    final quantity = old.quantity + incoming.quantity;
    final notes = [old.note, incoming.note]
        .where((value) => value.trim().isNotEmpty)
        .toList();
    return ShoppingItem(
      id: old.id,
      name: old.name,
      amount: quantity > 0 ? '' : [old.amount, incoming.amount].where((e) => e.trim().isNotEmpty).join(' + '),
      note: notes.toSet().join(' · '),
      recipe: old.recipe,
      checked: old.checked,
      category: old.category,
      unit: old.unit.isEmpty ? incoming.unit : old.unit,
      quantity: quantity,
      store: old.store.isEmpty ? incoming.store : old.store,
    );
  }

  static double _parseShoppingQuantity(String text) {
    final match = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(text);
    if (match == null) return 0;
    return double.tryParse(match.group(1) ?? '') ?? 0;
  }

  // -- 回收站 ---------------------------------------------------------------

  static List<Map<String, dynamic>> _jsonMaps(Object? value) => [
    if (value is List)
      for (final item in value)
        if (item is Map) Map<String, dynamic>.from(item),
  ];

  Future<void> restoreTrash(String id) async {
    TrashEntry? entry;
    for (final item in trash) {
      if (item.id == id) {
        entry = item;
        break;
      }
    }
    if (entry == null) return;
    final payload = entry.payload;
    switch (entry.kind) {
      case 'recipe':
        final raw = payload['recipe'];
        if (raw is Map) {
          await _repo.saveRecipe(Recipe.fromJson(Map<String, dynamic>.from(raw)));
        }
      case 'brand':
        final raw = payload['brand'];
        if (raw is Map) {
          await _repo.saveBrand(Brand.fromJson(Map<String, dynamic>.from(raw)));
        }
        for (final json in _jsonMaps(payload['shops'])) {
          await _repo.saveShop(Shop.fromJson(json));
        }
      case 'shop':
        final raw = payload['shop'];
        if (raw is Map) {
          await _repo.saveShop(Shop.fromJson(Map<String, dynamic>.from(raw)));
        }
        for (final json in _jsonMaps(payload['meals'])) {
          await _repo.saveMeal(Meal.fromJson(json));
        }
      case 'meal':
        final raw = payload['meal'];
        if (raw is Map) {
          await _repo.saveMeal(Meal.fromJson(Map<String, dynamic>.from(raw)));
        }
    }
    await _repo.deleteTrash(id);
    await load();
  }

  Future<void> deleteTrashEntry(String id) async {
    await _repo.deleteTrash(id);
    trash.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  Future<void> clearTrash() async {
    await _repo.clearTrash();
    trash = <TrashEntry>[];
    notifyListeners();
  }

  Future<void> addDiceHistory(DiceHistoryEntry entry) async {
    await _repo.saveDiceHistory(entry);
    diceHistory = await _repo.diceHistory();
    notifyListeners();
  }

  Future<void> clearDiceHistory() async {
    await _repo.clearDiceHistory();
    diceHistory = <DiceHistoryEntry>[];
    notifyListeners();
  }

  // -- 设置 ----------------------------------------------------------------

  Future<void> setAvoidDays(int days) async {
    avoidDays = days < 0 ? 0 : days;
    await _repo.setPref('avoidDays', '$avoidDays');
    notifyListeners();
  }

  Future<void> setMonthlyBudget(double value) async {
    monthlyBudget = value < 0 ? 0 : value;
    notifyListeners();
    await _repo.setPref('monthlyBudget', '$monthlyBudget');
  }

  double get budgetRemaining => monthlyBudget - mealSpendThisMonth;

  double get budgetRatio => monthlyBudget <= 0
      ? 0
      : (mealSpendThisMonth / monthlyBudget).clamp(0.0, 1.0);

  Future<void> setLanguage(AppLanguage value) async {
    language = value;
    await _repo.setPref('language', value.code);
    notifyListeners();
  }

  Future<void> setThemeMode(AppThemeMode value) async {
    themeMode = value;
    await _repo.setPref('theme', value.code);
    notifyListeners();
  }

  // -- 导入 ----------------------------------------------------------------

  /// 从导出的 JSON 恢复数据。overwrite = 清空后重建；否则按 id 跳过已有记录。
  Future<void> importData(
    Map<String, dynamic> data, {
    required bool overwrite,
  }) async {
    if (data['app'] != 'mealtal') {
      throw const FormatException('这不是钢与铁的备份文件');
    }
    if (overwrite) await _repo.clearAll();

    List<Map<String, dynamic>> rows(String key) => [
      for (final item in (data[key] as List? ?? const <Object>[]))
        if (item is Map) Map<String, dynamic>.from(item),
    ];

    for (final json in rows('recipes')) {
      final item = Recipe.fromJson(json);
      if (overwrite || recipe(item.id) == null) await _repo.saveRecipe(item);
    }
    for (final json in rows('brands')) {
      final item = Brand.fromJson(json);
      if (overwrite || brand(item.id) == null) await _repo.saveBrand(item);
    }
    for (final json in rows('shops')) {
      final item = Shop.fromJson(json);
      if (overwrite || shop(item.id) == null) await _repo.saveShop(item);
    }
    for (final json in rows('meals')) {
      final item = Meal.fromJson(json);
      if (overwrite || meal(item.id) == null) await _repo.saveMeal(item);
    }
    final shopping = data['shopping'];
    if (overwrite && shopping is Map) {
      await _repo.saveShoppingList(
        ShoppingList.fromJson(Map<String, dynamic>.from(shopping)),
      );
    }
    if (overwrite) await _repo.clearTrash();
    for (final json in rows('trash')) {
      final item = TrashEntry.fromJson(json);
      if (overwrite || !trash.any((current) => current.id == item.id)) {
        await _repo.saveTrash(item);
      }
    }
    if (overwrite) await _repo.clearDiceHistory();
    for (final json in rows('diceHistory')) {
      final item = DiceHistoryEntry.fromJson(json);
      if (overwrite ||
          !diceHistory.any((current) => current.id == item.id)) {
        await _repo.saveDiceHistory(item);
      }
    }
    final settings = data['settings'];
    if (settings is Map && settings['avoidDays'] != null) {
      await setAvoidDays(int.tryParse('${settings['avoidDays']}') ?? 0);
    }
    if (settings is Map && settings['monthlyBudget'] != null) {
      await setMonthlyBudget(
        double.tryParse('${settings['monthlyBudget']}') ?? 0,
      );
    }
    if (settings is Map && settings['language'] != null) {
      await setLanguage(AppLanguage.parse(settings['language']));
    }
    if (settings is Map && settings['theme'] != null) {
      await setThemeMode(AppThemeMode.parse(settings['theme']));
    }
    await load();
  }

  // -- 统计 ----------------------------------------------------------------

  int get recipeCount => recipes.length;
  int get brandCount => brands.length;
  int get shopCount => shops.length;
  int get closedShopCount => shops.where((item) => item.closed).length;
  int get openShopCount => shopCount - closedShopCount;
  int get mealCount => meals.length;

  int get deliveryShopCount => shops.where((item) => item.delivery).length;
  int get dineInShopCount => shops.where((item) => item.dineIn).length;

  double get mealSpend => meals.fold(0, (sum, item) => sum + item.effectiveTotal);

  double get mealSpendThisMonth {
    final now = DateTime.now();
    return meals
        .where(
          (item) =>
              item.eatenAt.year == now.year && item.eatenAt.month == now.month,
        )
        .fold(0, (sum, item) => sum + item.effectiveTotal);
  }

  int get mealCountThisMonth {
    final now = DateTime.now();
    return meals
        .where(
          (item) =>
              item.eatenAt.year == now.year && item.eatenAt.month == now.month,
        )
        .length;
  }

  double get averageMealRating {
    final rated = meals.where((item) => item.rating > 0).toList();
    if (rated.isEmpty) return 0;
    return rated.fold<double>(0, (sum, item) => sum + item.rating) /
        rated.length;
  }

  int get totalSteps => recipes.fold(0, (sum, item) => sum + item.steps.length);

  double get averagePeople {
    if (meals.isEmpty) return 0;
    return meals.fold<int>(0, (sum, item) => sum + item.people) / meals.length;
  }

  Map<MealSlot, int> slotCounts() => {
    for (final slot in MealSlot.values)
      slot: meals.where((item) => item.slot == slot).length,
  };

  /// 最近几个月每月的顿数与花销，从早到晚。
  List<({String label, double total, int count})> monthlyStats(int months) {
    final now = DateTime.now();
    return [
      for (var i = months - 1; i >= 0; i--)
        () {
          final month = DateTime(now.year, now.month - i);
          final items = meals
              .where(
                (item) =>
                    item.eatenAt.year == month.year &&
                    item.eatenAt.month == month.month,
              )
              .toList();
          return (
            label: '${month.month}月',
            total: items.fold<double>(0, (sum, item) => sum + item.effectiveTotal),
            count: items.length,
          );
        }(),
    ];
  }

  /// 按店铺汇总花销，店被删掉的记录用当时记下的店名。
  List<({String name, double total, int count})> shopSpending({int limit = 8}) {
    final totals = <String, double>{};
    final names = <String, String>{};
    final counts = <String, int>{};
    for (final meal in meals) {
      final key = meal.shopId.isEmpty ? 'name:${meal.shopName}' : meal.shopId;
      names.putIfAbsent(key, () => meal.shopName);
      totals[key] = (totals[key] ?? 0) + meal.effectiveTotal;
      counts[key] = (counts[key] ?? 0) + 1;
    }
    final keys = totals.keys.toList()
      ..sort((a, b) => totals[b]!.compareTo(totals[a]!));
    return [
      for (final key in keys.take(limit))
        (name: names[key]!, total: totals[key]!, count: counts[key]!),
    ];
  }

  Map<MealChannel, int> channelCounts() => {
    for (final channel in MealChannel.values)
      channel: meals.where((item) => item.channel == channel).length,
  };

  /// 用餐标签对应的总花销，按金额从高到低。
  List<({String tag, double total, int count})> mealTagSpending() {
    final totals = <String, double>{};
    final counts = <String, int>{};
    for (final meal in meals) {
      for (final tag in meal.tags) {
        if (tag.trim().isEmpty) continue;
        totals[tag] = (totals[tag] ?? 0) + meal.effectiveTotal;
        counts[tag] = (counts[tag] ?? 0) + 1;
      }
    }
    final tags = totals.keys.toList()
      ..sort((a, b) => totals[b]!.compareTo(totals[a]!));
    return [
      for (final tag in tags)
        (tag: tag, total: totals[tag]!, count: counts[tag]!),
    ];
  }

  /// 所有仍被记录引用的图片文件名。
  Set<String> referencedImageNames() {
    final names = <String>{};
    void add(Object? value) {
      if (value is String && value.trim().isNotEmpty) names.add(value.trim());
    }

    for (final recipe in recipes) {
      add(recipe.cover);
      for (final item in recipe.ingredients) {
        add(item.image);
      }
      for (final step in recipe.steps) {
        add(step.image);
      }
    }
    for (final brand in brands) {
      add(brand.cover);
      for (final dish in brand.dishes) {
        add(dish.image);
      }
    }
    for (final shop in shops) {
      for (final image in shop.images) {
        add(image);
      }
      for (final dish in shop.dishes) {
        add(dish.image);
      }
    }
    for (final meal in meals) {
      add(meal.image);
    }
    return names;
  }

  Future<int> deleteOrphanImages(Iterable<String> names) =>
      ImageStore.deleteFiles(names);

  List<String> get allMealTags =>
      _rank(meals.expand((meal) => meal.tags));

  /// 一家店历史上点得最多的菜，供店铺详情和随机凑单使用。
  List<({String name, int count})> favoriteDishesForShop(
    Shop shop, {
    int limit = 4,
  }) {
    final counts = <String, int>{};
    for (final meal in mealsForShop(shop.id)) {
      for (final item in meal.items) {
        if (item.name.trim().isEmpty) continue;
        counts[item.name] = (counts[item.name] ?? 0) + item.qty;
      }
    }
    final names = counts.keys.toList()
      ..sort((a, b) {
        final byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });
    return [
      for (final name in names.take(limit))
        (name: name, count: counts[name]!),
    ];
  }

  /// 全应用范围内按菜名聚合的常点菜。
  List<({
    String name,
    int count,
    double total,
    DateTime lastAt,
    List<String> shops,
  })> dishRanking({int limit = 8}) {
    final counts = <String, int>{};
    final totals = <String, double>{};
    final last = <String, DateTime>{};
    final shops = <String, Set<String>>{};
    for (final meal in meals) {
      for (final item in meal.items) {
        final name = item.name.trim();
        if (name.isEmpty) continue;
        counts[name] = (counts[name] ?? 0) + item.qty;
        totals[name] = (totals[name] ?? 0) + item.subtotal;
        shops.putIfAbsent(name, () => <String>{});
        if (meal.shopName.trim().isNotEmpty) {
          shops[name]!.add(meal.shopName.trim());
        }
        final previous = last[name];
        if (previous == null || meal.eatenAt.isAfter(previous)) {
          last[name] = meal.eatenAt;
        }
      }
    }
    final names = counts.keys.toList()
      ..sort((a, b) {
        final byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : totals[b]!.compareTo(totals[a]!);
      });
    return [
      for (final name in names.take(limit))
        (
          name: name,
          count: counts[name]!,
          total: totals[name]!,
          lastAt: last[name] ?? DateTime.now(),
          shops: shops[name]?.toList() ?? const <String>[],
        ),
    ];
  }

  /// 全应用范围内按累计小花销排序的菜品。
  List<({String name, int count, double total})> dishSpending({int limit = 8}) {
    return [
      for (final item in dishRanking(limit: 1000))
        (name: item.name, count: item.count, total: item.total),
    ]..sort((a, b) => b.total.compareTo(a.total))
      ..take(limit).toList();
  }

  Set<String> recentShopIds(Duration within) {
    final cutoff = DateTime.now().subtract(within);
    return {
      for (final meal in meals)
        if (meal.eatenAt.isAfter(cutoff) && meal.shopId.isNotEmpty)
          meal.shopId,
    };
  }

  Set<String> recentDishNames(Duration within) {
    final cutoff = DateTime.now().subtract(within);
    final names = <String>{};
    for (final meal in meals) {
      if (!meal.eatenAt.isAfter(cutoff)) continue;
      for (final item in meal.items) {
        if (item.name.trim().isNotEmpty) names.add(item.name.toLowerCase());
      }
    }
    return names;
  }

  Map<String, dynamic> exportMap() => {
    'app': 'mealtal',
    'name': '钢与铁',
    'schema': 3,
    'exportedAt': DateTime.now().toIso8601String(),
    'recipes': [for (final item in recipes) item.toJson()],
    'brands': [for (final item in brands) item.toJson()],
    'shops': [for (final item in shops) item.toJson()],
    'meals': [for (final item in meals) item.toJson()],
    'shopping': shoppingList.toJson(),
    'trash': [for (final item in trash) item.toJson()],
    'diceHistory': [for (final item in diceHistory) item.toJson()],
    'settings': {
      'avoidDays': avoidDays,
      'monthlyBudget': monthlyBudget,
      'language': language.code,
      'theme': themeMode.code,
    },
  };
}
