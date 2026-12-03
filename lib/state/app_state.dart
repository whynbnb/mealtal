import 'package:flutter/foundation.dart';

import '../data/models.dart';
import '../data/repository.dart';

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

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      recipes = await _repo.recipes();
      brands = await _repo.brands();
      shops = await _repo.shops();
      meals = await _repo.meals();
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
    notifyListeners();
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

  double get mealSpend => meals.fold(0, (sum, item) => sum + item.total);

  double get mealSpendThisMonth {
    final now = DateTime.now();
    return meals
        .where(
          (item) =>
              item.eatenAt.year == now.year && item.eatenAt.month == now.month,
        )
        .fold(0, (sum, item) => sum + item.total);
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

  Map<String, dynamic> exportMap() => {
    'app': 'mealtal',
    'name': '钢与铁',
    'schema': 3,
    'exportedAt': DateTime.now().toIso8601String(),
    'recipes': [for (final item in recipes) item.toJson()],
    'brands': [for (final item in brands) item.toJson()],
    'shops': [for (final item in shops) item.toJson()],
    'meals': [for (final item in meals) item.toJson()],
  };
}
