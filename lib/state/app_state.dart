import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../l10n/en.dart';
import '../l10n/en_templates.dart';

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

/// 重复数据检测的一组候选，ids 按建议保留顺序排列。
class DuplicateGroup {
  const DuplicateGroup({
    required this.kind,
    required this.label,
    required this.ids,
    required this.scores,
  });

  final String kind;
  final String label;
  final List<String> ids;
  final List<double> scores;
}

/// 全应用共享的数据状态。
class AppState extends ChangeNotifier {
  AppState(this._repo);

  final Repository _repo;

  bool loading = true;
  bool booted = false;
  String? error;

  List<Recipe> recipes = <Recipe>[];
  List<Brand> brands = <Brand>[];
  List<Shop> shops = <Shop>[];
  List<Meal> meals = <Meal>[];
  ShoppingList shoppingList = ShoppingList();
  List<TrashEntry> trash = <TrashEntry>[];
  List<DiceHistoryEntry> diceHistory = <DiceHistoryEntry>[];
  List<String> recentSearches = <String>[];

  /// 手机底栏固定第一个入口，其余最多再选 3 个；0 表示未设置。
  static const List<String> defaultMobileTabs = [
    'overview',
    'recipes',
    'shops',
    'meals',
  ];
  static const List<String> validMobileTabs = [
    'overview',
    'recipes',
    'brands',
    'shops',
    'meals',
    'stats',
    'settings',
  ];
  List<String> mobileTabs = <String>[...defaultMobileTabs];

  /// 回收站最多保留多少条；0 表示不限。
  int trashLimit = 100;

  /// 随机结果显示过「不想吃」的指纹，跨页面保留。
  final Set<String> blockedPicks = <String>{};

  /// 随机时避开最近 N 天内吃过的店和菜；0 表示不限。
  int avoidDays = 0;
  double monthlyBudget = 0;
  Map<String, double> monthlyBudgets = <String, double>{};
  AppLanguage language = AppLanguage.system;
  AppThemeMode themeMode = AppThemeMode.system;

  /// 统计类查询会被多个组件在一次构建里重复调用；按 key 缓存，数据变更时整体失效。
  final Map<String, Object> _memo = <String, Object>{};

  T _memoized<T extends Object>(String key, T Function() compute) {
    final cached = _memo[key];
    if (cached != null) return cached as T;
    final value = compute();
    _memo[key] = value;
    return value;
  }

  static String _monthBucket(DateTime? month) =>
      month == null ? 'all' : monthKey(month);

  @override
  void notifyListeners() {
    _memo.clear();
    super.notifyListeners();
  }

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

  /// 中文原文在英文模式下查字典和模板；没收录的文案保留中文。
  String tr(String text) {
    if (!isEnglish) return text;
    final phrase = text.length > 1 ? enPhrases[text] : null;
    return enStrings[text] ?? phrase ?? enTemplate(text) ?? text;
  }

  static String monthKey(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}';

  static List<String> _decodeMobileTabs(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return <String>[...defaultMobileTabs];
    }
    final values = raw
        .split(',')
        .map((value) => value.trim())
        .where((value) => validMobileTabs.contains(value))
        .toList();
    final seen = <String>{};
    final result = <String>['overview'];
    for (final value in values) {
      if (value == 'overview' || !seen.add(value)) continue;
      if (result.length >= 4) break;
      result.add(value);
    }
    for (final value in defaultMobileTabs) {
      if (result.length >= 3) break;
      if (!result.contains(value)) result.add(value);
    }
    return result;
  }

  static Map<String, double> _decodeBudgets(String? raw) {
    if (raw == null || raw.isEmpty) return <String, double>{};
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return <String, double>{};
    final result = <String, double>{};
    for (final entry in decoded.entries) {
      final value = double.tryParse(entry.value.toString());
      if (value != null) result[entry.key.toString()] = value;
    }
    return result;
  }

  double budgetFor(DateTime month) => monthlyBudgets[monthKey(month)] ?? 0;

  Future<void> setBudgetFor(DateTime month, double value) async {
    final key = monthKey(month);
    if (value <= 0) {
      monthlyBudgets.remove(key);
    } else {
      monthlyBudgets[key] = value;
    }
    monthlyBudget = budgetFor(DateTime.now());
    notifyListeners();
    await _repo.setPref('monthlyBudgets', jsonEncode(monthlyBudgets));
    await _repo.setPref('monthlyBudget', '$monthlyBudget');
  }

  List<Meal> mealsInMonth(DateTime month) => _memoized(
    'meals:${monthKey(month)}',
    () => meals
        .where(
          (meal) =>
              meal.eatenAt.year == month.year &&
              meal.eatenAt.month == month.month,
        )
        .toList(),
  );

  double spendForMonth(DateTime month) => _memoized(
    'spend:${monthKey(month)}',
    () => mealsInMonth(month).fold(0, (sum, meal) => sum + meal.effectiveTotal),
  );

  int countForMonth(DateTime month) =>
      _memoized('count:${monthKey(month)}', () => mealsInMonth(month).length);

  double budgetRemainingFor(DateTime month) => _memoized(
    'budget-left:${monthKey(month)}',
    () => budgetFor(month) - spendForMonth(month),
  );

  double budgetRatioFor(DateTime month) =>
      _memoized('budget-ratio:${monthKey(month)}', () {
        final budget = budgetFor(month);
        if (budget <= 0) return 0.0;
        return (spendForMonth(month) / budget).clamp(0.0, 1.0);
      });

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      recipes = await _repo.recipes();
      brands = await _repo.brands();
      shops = await _repo.shops();
      meals = await _repo.meals();
      shoppingList = await _repo.shoppingList();
      mobileTabs = _decodeMobileTabs(await _repo.pref('mobileTabs'));
      trashLimit = int.tryParse(await _repo.pref('trashLimit') ?? '') ?? 100;
      await _repo.pruneTrash(trashLimit);
      trash = await _repo.trashEntries();
      diceHistory = await _repo.diceHistory();
      recentSearches =
          (jsonDecode(await _repo.pref('recentSearches') ?? '[]') as List? ??
                  const <Object>[])
              .map((value) => value.toString())
              .toList();
      blockedPicks
        ..clear()
        ..addAll(
          (jsonDecode(await _repo.pref('diceBlocked') ?? '[]') as List? ??
                  const <Object>[])
              .map((value) => value.toString()),
        );
      avoidDays = int.tryParse(await _repo.pref('avoidDays') ?? '') ?? 0;
      monthlyBudgets = _decodeBudgets(await _repo.pref('monthlyBudgets'));
      final legacy =
          double.tryParse(await _repo.pref('monthlyBudget') ?? '') ?? 0;
      if (monthlyBudgets.isEmpty && legacy > 0) {
        monthlyBudgets[monthKey(DateTime.now())] = legacy;
      }
      monthlyBudget = budgetFor(DateTime.now());
      language = AppLanguage.parse(await _repo.pref('language'));
      themeMode = AppThemeMode.parse(await _repo.pref('theme'));
      error = null;
    } catch (e) {
      error = e.toString();
    }
    loading = false;
    booted = true;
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
            return byRating != 0
                ? byRating
                : b.updatedAt.compareTo(a.updatedAt);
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
  List<String> get allRecipeTags => _memoized(
    'tags:recipes',
    () => _rank(recipes.expand((recipe) => recipe.tags)),
  );

  /// 店铺标签（含分类与品牌继承），店铺页用来筛选。
  List<String> get allShopTags =>
      _memoized('tags:shops', () => _rank(shops.expand(tagsOfShop)));

  /// 全应用出现过的标签：菜谱 + 店铺 + 品牌，按使用次数排序，随机器用这个。
  List<String> get allTags => _memoized(
    'tags:all',
    () => _rank([
      for (final recipe in recipes) ...recipe.tags,
      for (final shop in shops) ...tagsOfShop(shop),
      for (final brand in brands) ...brand.tags,
    ]),
  );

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

  List<String> get allCategories => _memoized('categories', () {
    final set = <String>{};
    for (final shop in shops) {
      final category = categoryOf(shop);
      if (category.isNotEmpty) set.add(category);
    }
    return set.toList()..sort();
  });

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
    final previous = this.shop(shop.id);
    await _repo.saveShop(shop);
    final index = shops.indexWhere((item) => item.id == shop.id);
    if (index >= 0) {
      shops[index] = shop;
    } else {
      shops.add(shop);
    }
    shops.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    // 用餐记录冗余保存了店名，改名时一并更新，避免列表和搜索继续显示旧名字。
    if (previous != null && previous.name != shop.name) {
      for (var i = 0; i < meals.length; i++) {
        final meal = meals[i];
        if (meal.shopId != shop.id || meal.shopName == shop.name) continue;
        final updated = meal.withShopName(shop.name);
        await _repo.saveMeal(updated);
        meals[i] = updated;
      }
    }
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
    await _repo.setPref('diceBlocked', '[]');
    await _repo.setPref('recentSearches', '[]');
    recipes = <Recipe>[];
    brands = <Brand>[];
    shops = <Shop>[];
    meals = <Meal>[];
    shoppingList = ShoppingList();
    trash = <TrashEntry>[];
    diceHistory = <DiceHistoryEntry>[];
    blockedPicks.clear();
    recentSearches = <String>[];
    notifyListeners();
  }

  // -- 购物清单 ------------------------------------------------------------

  Future<void> saveShoppingList(ShoppingList list) async {
    // 先更新内存再落库，避免快速勾选 / 删除时后一次操作覆盖前一次。
    shoppingList = list;
    notifyListeners();
    await _repo.saveShoppingList(list);
  }

  /// 把一道菜谱的材料并入购物清单；同名且同来源的材料会合并数量。
  Future<int> addRecipeToShopping(Recipe recipe) async {
    var added = 0;
    final next = [...shoppingList.items];
    for (final ingredient in recipe.ingredients) {
      final name = ingredient.name.trim();
      if (name.isEmpty) continue;
      final amount = parseAmountUnit(ingredient.amount);
      final item = ShoppingItem(
        name: name,
        amount: ingredient.amount,
        note: ingredient.note,
        recipe: recipe.title,
        category: '菜谱',
        quantity: amount.quantity,
        unit: amount.unit,
      );
      final index = next.indexWhere(
        (current) => _sameShoppingItem(current, item),
      );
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
    final index = next.indexWhere(
      (current) => _sameShoppingItem(current, item),
    );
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
      a.category.trim().toLowerCase() == b.category.trim().toLowerCase() &&
      a.unit.trim().toLowerCase() == b.unit.trim().toLowerCase();

  static ShoppingItem _mergeShoppingItem(
    ShoppingItem old,
    ShoppingItem incoming,
  ) {
    final quantity = old.quantity + incoming.quantity;
    final notes = [
      old.note,
      incoming.note,
    ].where((value) => value.trim().isNotEmpty).toList();
    return ShoppingItem(
      id: old.id,
      name: old.name,
      amount: quantity > 0
          ? ''
          : [
              old.amount,
              incoming.amount,
            ].where((e) => e.trim().isNotEmpty).join(' + '),
      note: notes.toSet().join(' · '),
      recipe: old.recipe,
      checked: old.checked && incoming.checked,
      category: old.category,
      unit: old.unit.isEmpty ? incoming.unit : old.unit,
      quantity: quantity,
      store: old.store.isEmpty ? incoming.store : old.store,
    );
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
          await _repo.saveRecipe(
            Recipe.fromJson(Map<String, dynamic>.from(raw)),
          );
        }
      case 'brand':
        final raw = payload['brand'];
        if (raw is Map) {
          await _repo.saveBrand(Brand.fromJson(Map<String, dynamic>.from(raw)));
        }
        for (final json in _jsonMaps(payload['shops'])) {
          final snapshot = Shop.fromJson(json);
          // 店铺可能仍在使用，也可能在品牌删除后又被编辑过；已有店铺不覆盖。
          if (shop(snapshot.id) == null) {
            await _repo.saveShop(snapshot);
          }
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
      case 'merge':
        final records = payload['records'];
        if (records is! Map) break;
        final values = Map<String, dynamic>.from(records);
        for (final json in _jsonMaps(values['recipes'])) {
          await _repo.saveRecipe(Recipe.fromJson(json));
        }
        for (final json in _jsonMaps(values['brands'])) {
          await _repo.saveBrand(Brand.fromJson(json));
        }
        for (final json in _jsonMaps(values['shops'])) {
          await _repo.saveShop(Shop.fromJson(json));
        }
        for (final json in _jsonMaps(values['meals'])) {
          await _repo.saveMeal(Meal.fromJson(json));
        }
        if (values['shopping'] is Map) {
          await _repo.saveShoppingList(
            ShoppingList.fromJson(
              Map<String, dynamic>.from(values['shopping'] as Map),
            ),
          );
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

  Future<void> setTrashLimit(int value) async {
    trashLimit = value < 0 ? 0 : value;
    await _repo.setPref('trashLimit', '$trashLimit');
    await _repo.pruneTrash(trashLimit);
    await load();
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

  Future<void> addRecentSearch(String text) async {
    final value = text.trim();
    if (value.isEmpty) return;
    recentSearches.removeWhere(
      (item) => item.toLowerCase() == value.toLowerCase(),
    );
    recentSearches.insert(0, value);
    if (recentSearches.length > 10) {
      recentSearches = recentSearches.sublist(0, 10);
    }
    await _repo.setPref('recentSearches', jsonEncode(recentSearches));
    notifyListeners();
  }

  Future<void> clearRecentSearches() async {
    recentSearches = <String>[];
    await _repo.setPref('recentSearches', '[]');
    notifyListeners();
  }

  Future<void> addBlockedPick(String fingerprint) async {
    if (!blockedPicks.add(fingerprint)) return;
    await _repo.setPref('diceBlocked', jsonEncode(blockedPicks.toList()));
    notifyListeners();
  }

  Future<void> removeBlockedPick(String fingerprint) async {
    if (!blockedPicks.remove(fingerprint)) return;
    await _repo.setPref('diceBlocked', jsonEncode(blockedPicks.toList()));
    notifyListeners();
  }

  Future<void> clearBlockedPicks() async {
    blockedPicks.clear();
    await _repo.setPref('diceBlocked', '[]');
    notifyListeners();
  }

  // -- 重复数据 -------------------------------------------------------------

  static String _nameKey(String value) => value.trim().toLowerCase().replaceAll(
    RegExp(r'[\s·・,，.。()（）\-_/\\]+'),
    '',
  );

  static int _editDistance(String a, String b) {
    final previous = List<int>.generate(b.length + 1, (index) => index);
    final current = List<int>.filled(b.length + 1, 0);
    for (var i = 1; i <= a.length; i++) {
      current[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        final delete = current[j - 1] + 1;
        final insert = previous[j] + 1;
        final replace = previous[j - 1] + cost;
        current[j] = delete < insert
            ? (delete < replace ? delete : replace)
            : (insert < replace ? insert : replace);
      }
      for (var j = 0; j <= b.length; j++) {
        previous[j] = current[j];
      }
    }
    return previous[b.length];
  }

  static double _similarity(String a, String b) {
    final x = _nameKey(a);
    final y = _nameKey(b);
    if (x.isEmpty || y.isEmpty) return 0;
    if (x == y) return 1;
    final max = x.length > y.length ? x.length : y.length;
    return 1 - _editDistance(x, y) / max;
  }

  static bool _looksSame(String a, String b) => _similarity(a, b) >= 0.82;

  List<DuplicateGroup> duplicateGroups() => _memoized('duplicates', () {
    List<DuplicateGroup> build<T>({
      required String kind,
      required List<T> items,
      required String Function(T) name,
      required String Function(T) id,
    }) {
      final sorted = [...items];
      final groups = <List<T>>[];
      for (final item in sorted) {
        var target = groups.firstWhere(
          (group) => _looksSame(name(group.first), name(item)),
          orElse: () => <T>[],
        );
        if (target.isEmpty) {
          target = <T>[item];
          groups.add(target);
        } else {
          target.add(item);
        }
      }
      return [
        for (final group in groups.where((group) => group.length > 1))
          DuplicateGroup(
            kind: kind,
            label: name(group.first),
            ids: [for (final item in group) id(item)],
            scores: [
              for (final item in group)
                _similarity(name(group.first), name(item)),
            ],
          ),
      ];
    }

    return [
      ...build(
        kind: 'shop',
        items: shops,
        name: (item) => item.name,
        id: (item) => item.id,
      ),
      ...build(
        kind: 'recipe',
        items: recipes,
        name: (item) => item.title,
        id: (item) => item.id,
      ),
      ...build(
        kind: 'brand',
        items: brands,
        name: (item) => item.name,
        id: (item) => item.id,
      ),
    ];
  });

  Future<void> _saveMergeSnapshot(
    String label,
    Map<String, dynamic> records,
  ) async {
    await _repo.saveTrash(
      TrashEntry(
        kind: 'merge',
        label: '合并前快照 · $label',
        payload: {'records': records},
      ),
    );
    await _refreshTrash();
  }

  Future<int> mergeShops(String keepId, Iterable<String> removeIds) async {
    final keep = shop(keepId);
    if (keep == null) return 0;
    final removes = removeIds.where((id) => id != keepId).toList();
    if (removes.isEmpty) return 0;

    final allShopIds = {keepId, ...removes};
    await _saveMergeSnapshot(keep.name, {
      'shops': [
        for (final item in shops.where((shop) => allShopIds.contains(shop.id)))
          item.toJson(),
      ],
      'meals': [
        for (final item in meals.where(
          (meal) => allShopIds.contains(meal.shopId),
        ))
          item.toJson(),
      ],
    });

    final dishes = <String, ShopDish>{
      for (final dish in keep.dishes) _nameKey(dish.name): dish,
    };
    final images = [...keep.images];
    final tags = [...keep.tags];
    final overrides = <String, double>{...keep.priceOverrides};
    var rating = keep.rating;
    for (final id in removes) {
      final item = shop(id);
      if (item == null) continue;
      for (final dish in item.dishes) {
        dishes.putIfAbsent(_nameKey(dish.name), () => dish);
      }
      for (final image in item.images) {
        if (!images.contains(image)) images.add(image);
      }
      for (final tag in item.tags) {
        if (!tags.any((value) => _nameKey(value) == _nameKey(tag))) {
          tags.add(tag);
        }
      }
      overrides.addAll(item.priceOverrides);
      if (item.rating > rating) rating = item.rating;
    }

    final merged = Shop(
      id: keep.id,
      name: keep.name,
      category: keep.category,
      address: keep.address,
      phone: keep.phone,
      rating: rating,
      note: keep.note,
      price: keep.price,
      tags: tags,
      images: images,
      dishes: dishes.values.toList(),
      favorite: keep.favorite,
      closed: keep.closed,
      delivery: keep.delivery,
      dineIn: keep.dineIn,
      brandId: keep.brandId,
      priceOverrides: overrides,
      createdAt: keep.createdAt,
      updatedAt: DateTime.now(),
    );
    await _repo.saveShop(merged);

    for (final meal in meals.where((meal) => removes.contains(meal.shopId))) {
      await _repo.saveMeal(
        Meal(
          id: meal.id,
          shopId: keep.id,
          shopName: keep.name,
          title: meal.title,
          items: meal.items,
          total: meal.total,
          rating: meal.rating,
          channel: meal.channel,
          platform: meal.platform,
          eatenAt: meal.eatenAt,
          note: meal.note,
          image: meal.image,
          favorite: meal.favorite,
          tags: meal.tags,
          slot: meal.slot,
          actualTotal: meal.actualTotal,
          discount: meal.discount,
          people: meal.people,
        ),
      );
    }
    for (final id in removes) {
      await _repo.deleteShop(id);
    }
    await load();
    return removes.length;
  }

  Future<int> mergeRecipes(String keepId, Iterable<String> removeIds) async {
    final keep = recipe(keepId);
    if (keep == null) return 0;
    final removes = removeIds.where((id) => id != keepId).toList();
    if (removes.isEmpty) return 0;

    final allIds = {keepId, ...removes};
    await _saveMergeSnapshot(keep.title, {
      'recipes': [
        for (final item in recipes.where(
          (recipe) => allIds.contains(recipe.id),
        ))
          item.toJson(),
      ],
      'shopping': shoppingList.toJson(),
    });

    final ingredients = <String, Ingredient>{
      for (final item in keep.ingredients) _nameKey(item.name): item,
    };
    final steps = [...keep.steps];
    final tags = [...keep.tags];
    var price = keep.price;
    var rating = keep.rating;
    for (final id in removes) {
      final item = recipe(id);
      if (item == null) continue;
      for (final ingredient in item.ingredients) {
        ingredients.putIfAbsent(_nameKey(ingredient.name), () => ingredient);
      }
      for (final step in item.steps) {
        final key = _nameKey(step.title);
        if (key.isEmpty ||
            !steps.any((value) => _nameKey(value.title) == key)) {
          steps.add(step);
        }
      }
      for (final tag in item.tags) {
        if (!tags.any((value) => _nameKey(value) == _nameKey(tag))) {
          tags.add(tag);
        }
      }
      if (!price.configured) price = item.price;
      if (item.rating > rating) rating = item.rating;
    }
    final merged = Recipe(
      id: keep.id,
      title: keep.title,
      summary: keep.summary,
      cover: keep.cover,
      minutes: keep.minutes,
      servings: keep.servings,
      rating: rating,
      price: price,
      tags: tags,
      ingredients: ingredients.values.toList(),
      steps: steps,
      createdAt: keep.createdAt,
      updatedAt: DateTime.now(),
    );
    await _repo.saveRecipe(merged);

    final names = {for (final id in removes) recipe(id)?.title ?? ''}
      ..remove('');
    final shopping = [...shoppingList.items];
    for (var i = 0; i < shopping.length; i++) {
      if (names.contains(shopping[i].recipe)) {
        shopping[i] = ShoppingItem(
          id: shopping[i].id,
          name: shopping[i].name,
          amount: shopping[i].amount,
          note: shopping[i].note,
          recipe: keep.title,
          checked: shopping[i].checked,
          category: shopping[i].category,
          unit: shopping[i].unit,
          quantity: shopping[i].quantity,
          store: shopping[i].store,
        );
      }
    }
    await _repo.saveShoppingList(shoppingList.withItems(shopping));
    for (final id in removes) {
      await _repo.deleteRecipe(id);
    }
    await load();
    return removes.length;
  }

  Future<int> mergeBrands(String keepId, Iterable<String> removeIds) async {
    final keep = brand(keepId);
    if (keep == null) return 0;
    final removes = removeIds.where((id) => id != keepId).toList();
    if (removes.isEmpty) return 0;

    final allIds = {keepId, ...removes};
    await _saveMergeSnapshot(keep.name, {
      'brands': [
        for (final item in brands.where((brand) => allIds.contains(brand.id)))
          item.toJson(),
      ],
      'shops': [
        for (final item in shops.where((shop) => allIds.contains(shop.brandId)))
          item.toJson(),
      ],
    });

    final dishes = <String, BrandDish>{
      for (final dish in keep.dishes) _nameKey(dish.name): dish,
    };
    final dishIdMap = <String, String>{
      for (final dish in keep.dishes) dish.id: dish.id,
    };
    final tags = [...keep.tags];
    for (final id in removes) {
      final item = brand(id);
      if (item == null) continue;
      for (final dish in item.dishes) {
        final key = _nameKey(dish.name);
        final existing = dishes[key];
        if (existing == null) {
          dishes[key] = dish;
          dishIdMap[dish.id] = dish.id;
        } else {
          dishIdMap[dish.id] = existing.id;
        }
      }
      for (final tag in item.tags) {
        if (!tags.any((value) => _nameKey(value) == _nameKey(tag))) {
          tags.add(tag);
        }
      }
    }
    final merged = Brand(
      id: keep.id,
      name: keep.name,
      category: keep.category,
      note: keep.note,
      cover: keep.cover,
      tags: tags,
      dishes: dishes.values.toList(),
      createdAt: keep.createdAt,
      updatedAt: DateTime.now(),
    );
    await _repo.saveBrand(merged);

    for (final shop in shops.where((shop) => removes.contains(shop.brandId))) {
      final overrides = <String, double>{};
      for (final entry in shop.priceOverrides.entries) {
        overrides[dishIdMap[entry.key] ?? entry.key] = entry.value;
      }
      await _repo.saveShop(
        Shop(
          id: shop.id,
          name: shop.name,
          category: shop.category,
          address: shop.address,
          phone: shop.phone,
          rating: shop.rating,
          note: shop.note,
          price: shop.price,
          tags: shop.tags,
          images: shop.images,
          dishes: shop.dishes,
          favorite: shop.favorite,
          closed: shop.closed,
          delivery: shop.delivery,
          dineIn: shop.dineIn,
          brandId: keep.id,
          priceOverrides: overrides,
          createdAt: shop.createdAt,
          updatedAt: DateTime.now(),
        ),
      );
    }
    for (final id in removes) {
      await _repo.deleteBrand(id);
    }
    await load();
    return removes.length;
  }

  // -- 设置 ----------------------------------------------------------------

  /// 设置手机底栏：总览固定在第一位，其余按传入顺序保留最多 3 个。
  Future<void> setMobileTabs(Iterable<String> ids) async {
    mobileTabs = _decodeMobileTabs(ids.join(','));
    await _repo.setPref('mobileTabs', mobileTabs.join(','));
    notifyListeners();
  }

  Future<void> setMobileTabCount(int count) async {
    final target = count >= 4 ? 4 : 3;
    final next = [...mobileTabs];
    if (target > next.length) {
      for (final id in defaultMobileTabs) {
        if (next.length >= target) break;
        if (!next.contains(id)) next.add(id);
      }
    }
    await setMobileTabs(next.take(target).toList());
  }

  Future<void> moveMobileTab(String id, int delta) async {
    if (id == 'overview' || delta == 0) return;
    final next = [...mobileTabs];
    final index = next.indexOf(id);
    if (index <= 0) return;
    final target = index + delta;
    if (target < 1 || target >= next.length) return;
    final item = next.removeAt(index);
    next.insert(target, item);
    await setMobileTabs(next);
  }

  Future<void> resetMobileTabs() => setMobileTabs(defaultMobileTabs);

  Future<void> setAvoidDays(int days) async {
    avoidDays = days < 0 ? 0 : days;
    await _repo.setPref('avoidDays', '$avoidDays');
    notifyListeners();
  }

  Future<void> setMonthlyBudget(double value) =>
      setBudgetFor(DateTime.now(), value);

  double get budgetRemaining => budgetRemainingFor(DateTime.now());

  double get budgetRatio => budgetRatioFor(DateTime.now());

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
    if (shopping is Map) {
      final imported = ShoppingList.fromJson(
        Map<String, dynamic>.from(shopping),
      );
      if (overwrite) {
        await _repo.saveShoppingList(imported);
      } else {
        for (final item in imported.items) {
          final exists = shoppingList.items.any(
            (current) =>
                current.id == item.id || _sameShoppingItem(current, item),
          );
          if (!exists) await addShoppingItem(item);
        }
      }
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
      if (overwrite || !diceHistory.any((current) => current.id == item.id)) {
        await _repo.saveDiceHistory(item);
      }
    }
    final settings = data['settings'];
    if (settings is Map && settings['avoidDays'] != null) {
      await setAvoidDays(int.tryParse('${settings['avoidDays']}') ?? 0);
    }
    if (settings is Map && settings['trashLimit'] != null) {
      await setTrashLimit(int.tryParse('${settings['trashLimit']}') ?? 100);
    }
    if (settings is Map && settings['mobileTabs'] is List) {
      await setMobileTabs(
        (settings['mobileTabs'] as List).map((value) => value.toString()),
      );
    }
    if (settings is Map && settings['monthlyBudget'] != null) {
      await setMonthlyBudget(
        double.tryParse('${settings['monthlyBudget']}') ?? 0,
      );
    }
    if (settings is Map && settings['monthlyBudgets'] is Map) {
      monthlyBudgets = _decodeBudgets(jsonEncode(settings['monthlyBudgets']));
      await _repo.setPref('monthlyBudgets', jsonEncode(monthlyBudgets));
      monthlyBudget = budgetFor(DateTime.now());
    }
    if (settings is Map && settings['language'] != null) {
      await setLanguage(AppLanguage.parse(settings['language']));
    }
    if (settings is Map && settings['theme'] != null) {
      await setThemeMode(AppThemeMode.parse(settings['theme']));
    }
    if (settings is Map && settings['blockedPicks'] is List) {
      final blocked = settings['blockedPicks'] as List;
      if (overwrite) blockedPicks.clear();
      for (final value in blocked) {
        blockedPicks.add(value.toString());
      }
      await _repo.setPref('diceBlocked', jsonEncode(blockedPicks.toList()));
    }
    if (settings is Map && settings['recentSearches'] is List) {
      recentSearches = (settings['recentSearches'] as List)
          .map((value) => value.toString())
          .toList();
      await _repo.setPref('recentSearches', jsonEncode(recentSearches));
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

  double get mealSpend => _memoized(
    'meal-spend',
    () => meals.fold(0, (sum, item) => sum + item.effectiveTotal),
  );

  double get mealSpendThisMonth =>
      _memoized('meal-spend-month:${monthKey(DateTime.now())}', () {
        final now = DateTime.now();
        return meals
            .where(
              (item) =>
                  item.eatenAt.year == now.year &&
                  item.eatenAt.month == now.month,
            )
            .fold(0, (sum, item) => sum + item.effectiveTotal);
      });

  int get mealCountThisMonth =>
      _memoized('meal-count-month:${monthKey(DateTime.now())}', () {
        final now = DateTime.now();
        return meals
            .where(
              (item) =>
                  item.eatenAt.year == now.year &&
                  item.eatenAt.month == now.month,
            )
            .length;
      });

  double get averageMealRating => averageMealRatingFor(null);

  double averageMealRatingFor(DateTime? month) =>
      _memoized('rating:${_monthBucket(month)}', () {
        final source = month == null ? meals : mealsInMonth(month);
        final rated = source.where((item) => item.rating > 0).toList();
        if (rated.isEmpty) return 0.0;
        return rated.fold<double>(0, (sum, item) => sum + item.rating) /
            rated.length;
      });

  int get totalSteps => _memoized(
    'total-steps',
    () => recipes.fold(0, (sum, item) => sum + item.steps.length),
  );

  double get averagePeople => _memoized('average-people', () {
    if (meals.isEmpty) return 0.0;
    return meals.fold<int>(0, (sum, item) => sum + item.people) / meals.length;
  });

  static bool _inMonth(Meal meal, DateTime month) =>
      meal.eatenAt.year == month.year && meal.eatenAt.month == month.month;

  Map<MealSlot, int> slotCounts({DateTime? month}) => _memoized(
    'slots:${_monthBucket(month)}',
    () => {
      for (final slot in MealSlot.values)
        slot: meals
            .where(
              (item) =>
                  item.slot == slot && (month == null || _inMonth(item, month)),
            )
            .length,
    },
  );

  /// 最近几个月每月的顿数与花销，从早到晚。
  List<({String label, double total, int count})> monthlyStats(
    int months, {
    DateTime? end,
  }) => _memoized('monthly:$months:${_monthBucket(end ?? DateTime.now())}', () {
    final anchor = end ?? DateTime.now();
    return [
      for (var i = months - 1; i >= 0; i--)
        () {
          final month = DateTime(anchor.year, anchor.month - i);
          final items = meals.where((item) => _inMonth(item, month)).toList();
          return (
            label: '${month.month}月',
            total: items.fold<double>(
              0,
              (sum, item) => sum + item.effectiveTotal,
            ),
            count: items.length,
          );
        }(),
    ];
  });

  /// 按店铺汇总花销，店被删掉的记录用当时记下的店名。
  List<({String name, double total, int count})> shopSpending({
    int limit = 8,
    DateTime? month,
  }) => _memoized('shops-spend:$limit:${_monthBucket(month)}', () {
    final totals = <String, double>{};
    final names = <String, String>{};
    final counts = <String, int>{};
    for (final meal in meals) {
      if (month != null && !_inMonth(meal, month)) continue;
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
  });

  Map<MealChannel, int> channelCounts({DateTime? month}) => _memoized(
    'channels:${_monthBucket(month)}',
    () => {
      for (final channel in MealChannel.values)
        channel: meals
            .where(
              (item) =>
                  item.channel == channel &&
                  (month == null || _inMonth(item, month)),
            )
            .length,
    },
  );

  /// 用餐标签对应的总花销，按金额从高到低。
  List<({String tag, double total, int count})> mealTagSpending({
    DateTime? month,
  }) => _memoized('tag-spend:${_monthBucket(month)}', () {
    final totals = <String, double>{};
    final counts = <String, int>{};
    for (final meal in meals) {
      if (month != null && !_inMonth(meal, month)) continue;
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
  });

  /// 图片文件名 → 引用它的位置说明。
  Map<String, List<String>> imageReferences() => _memoized('image-refs', () {
    final refs = <String, List<String>>{};
    void add(Object? name, String where) {
      final file = name?.toString().trim() ?? '';
      if (file.isEmpty) return;
      refs.putIfAbsent(file, () => <String>[]).add(where);
    }

    for (final recipe in recipes) {
      add(recipe.cover, '菜谱：${recipe.title}');
      for (final item in recipe.ingredients) {
        add(item.image, '菜谱：${recipe.title} / 材料：${item.name}');
      }
      for (final step in recipe.steps) {
        final title = step.title.trim().isEmpty ? '步骤' : step.title;
        add(step.image, '菜谱：${recipe.title} / $title');
      }
    }
    for (final brand in brands) {
      add(brand.cover, '品牌：${brand.name}');
      for (final dish in brand.dishes) {
        add(dish.image, '品牌：${brand.name} / 菜品：${dish.name}');
      }
    }
    for (final shop in shops) {
      for (final image in shop.images) {
        add(image, '店铺：${shop.name}');
      }
      for (final dish in shop.dishes) {
        add(dish.image, '店铺：${shop.name} / 菜品：${dish.name}');
      }
    }
    for (final meal in meals) {
      add(meal.image, '用餐：${meal.shopName} / ${meal.summary}');
    }
    // 回收站和合并快照里的记录也可能被恢复，图片不能当成孤儿清掉。
    void scan(Object? value, String where) {
      if (value is Map) {
        for (final entry in value.entries) {
          final key = '${entry.key}';
          final item = entry.value;
          if ((key == 'cover' || key == 'image') && item is String) {
            add(item, where);
          } else if (key == 'images' && item is List) {
            for (final name in item) {
              if (name is String) add(name, where);
            }
          } else {
            scan(item, where);
          }
        }
      } else if (value is List) {
        for (final item in value) {
          scan(item, where);
        }
      }
    }

    for (final entry in trash) {
      scan(entry.payload, '回收站：${entry.label}');
    }
    return refs;
  });

  /// 所有仍被记录引用的图片文件名，包括回收站里可恢复的记录。
  Set<String> referencedImageNames() => imageReferences().keys.toSet();

  Future<int> deleteOrphanImages(Iterable<String> names) =>
      ImageStore.deleteFiles(names);

  List<String> get allMealTags =>
      _memoized('tags:meals', () => _rank(meals.expand((meal) => meal.tags)));

  /// 一家店历史上点得最多的菜，供店铺详情和随机凑单使用。
  List<({String name, int count})> favoriteDishesForShop(
    Shop shop, {
    int limit = 4,
  }) => _memoized('favorite-dishes:${shop.id}:$limit', () {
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
      for (final name in names.take(limit)) (name: name, count: counts[name]!),
    ];
  });

  /// 全应用范围内按菜名聚合的常点菜。
  List<
    ({
      String name,
      int count,
      double total,
      DateTime lastAt,
      List<String> shops,
    })
  >
  dishRanking({int limit = 8, DateTime? month}) =>
      _memoized('dish-ranking:$limit:${_monthBucket(month)}', () {
        final counts = <String, int>{};
        final totals = <String, double>{};
        final last = <String, DateTime>{};
        final shops = <String, Set<String>>{};
        for (final meal in meals) {
          if (month != null && !_inMonth(meal, month)) continue;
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
      });

  /// 全应用范围内按累计小花销排序的菜品。
  List<({String name, int count, double total})> dishSpending({
    int limit = 8,
    DateTime? month,
  }) => _memoized('dish-spending:$limit:${_monthBucket(month)}', () {
    final list = [
      for (final item in dishRanking(limit: 1000, month: month))
        (name: item.name, count: item.count, total: item.total),
    ]..sort((a, b) => b.total.compareTo(a.total));
    return list.take(limit).toList();
  });

  Set<String> recentShopIds(Duration within) =>
      _memoized('recent-shops:${within.inMinutes}', () {
        final cutoff = DateTime.now().subtract(within);
        return {
          for (final meal in meals)
            if (meal.eatenAt.isAfter(cutoff) && meal.shopId.isNotEmpty)
              meal.shopId,
        };
      });

  Set<String> recentDishNames(Duration within) =>
      _memoized('recent-dishes:${within.inMinutes}', () {
        final cutoff = DateTime.now().subtract(within);
        final names = <String>{};
        for (final meal in meals) {
          if (!meal.eatenAt.isAfter(cutoff)) continue;
          for (final item in meal.items) {
            if (item.name.trim().isNotEmpty) {
              names.add(item.name.toLowerCase());
            }
          }
        }
        return names;
      });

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
      'trashLimit': trashLimit,
      'mobileTabs': mobileTabs.toList(),
      'monthlyBudgets': monthlyBudgets,
      'blockedPicks': blockedPicks.toList(),
      'recentSearches': recentSearches.toList(),
      'language': language.code,
      'theme': themeMode.code,
    },
  };
}
