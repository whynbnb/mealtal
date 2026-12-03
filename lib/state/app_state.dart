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
  List<Shop> shops = <Shop>[];
  List<Meal> meals = <Meal>[];

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      recipes = await _repo.recipes();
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

  /// 菜谱里出现过的所有标签，按使用次数排序。
  List<String> get allTags {
    final counts = <String, int>{};
    for (final recipe in recipes) {
      for (final tag in recipe.tags) {
        counts[tag] = (counts[tag] ?? 0) + 1;
      }
    }
    final tags = counts.keys.toList()
      ..sort((a, b) {
        final byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });
    return tags;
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
    shops = <Shop>[];
    meals = <Meal>[];
    notifyListeners();
  }

  // -- 统计 ----------------------------------------------------------------

  int get recipeCount => recipes.length;
  int get shopCount => shops.length;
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
    'schema': 2,
    'exportedAt': DateTime.now().toIso8601String(),
    'recipes': [for (final item in recipes) item.toJson()],
    'shops': [for (final item in shops) item.toJson()],
    'meals': [for (final item in meals) item.toJson()],
  };
}
