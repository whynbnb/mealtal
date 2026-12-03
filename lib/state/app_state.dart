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
  List<Takeout> takeouts = <Takeout>[];
  List<Shop> shops = <Shop>[];

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      recipes = await _repo.recipes();
      takeouts = await _repo.takeouts();
      shops = await _repo.shops();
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

  Takeout? takeout(String id) {
    for (final item in takeouts) {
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

  // -- 写入 ----------------------------------------------------------------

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

  Future<void> saveTakeout(Takeout takeout) async {
    await _repo.saveTakeout(takeout);
    final index = takeouts.indexWhere((item) => item.id == takeout.id);
    if (index >= 0) {
      takeouts[index] = takeout;
    } else {
      takeouts.add(takeout);
    }
    takeouts.sort((a, b) => b.orderedAt.compareTo(a.orderedAt));
    notifyListeners();
  }

  Future<void> deleteTakeout(String id) async {
    await _repo.deleteTakeout(id);
    takeouts.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  Future<void> saveShop(Shop shop) async {
    await _repo.saveShop(shop);
    final index = shops.indexWhere((item) => item.id == shop.id);
    if (index >= 0) {
      shops[index] = shop;
    } else {
      shops.add(shop);
    }
    shops.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notifyListeners();
  }

  Future<void> deleteShop(String id) async {
    await _repo.deleteShop(id);
    shops.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  Future<void> clearAll() async {
    await _repo.clearAll();
    recipes = <Recipe>[];
    takeouts = <Takeout>[];
    shops = <Shop>[];
    notifyListeners();
  }

  // -- 统计 ----------------------------------------------------------------

  int get recipeCount => recipes.length;
  int get takeoutCount => takeouts.length;
  int get shopCount => shops.length;

  double get takeoutSpend => takeouts.fold(0, (sum, item) => sum + item.price);

  double get takeoutSpendThisMonth {
    final now = DateTime.now();
    return takeouts
        .where(
          (item) =>
              item.orderedAt.year == now.year &&
              item.orderedAt.month == now.month,
        )
        .fold(0, (sum, item) => sum + item.price);
  }

  int get takeoutCountThisMonth {
    final now = DateTime.now();
    return takeouts
        .where(
          (item) =>
              item.orderedAt.year == now.year &&
              item.orderedAt.month == now.month,
        )
        .length;
  }

  double get averageTakeoutRating {
    final rated = takeouts.where((item) => item.rating > 0).toList();
    if (rated.isEmpty) return 0;
    return rated.fold<double>(0, (sum, item) => sum + item.rating) /
        rated.length;
  }

  int get totalSteps => recipes.fold(0, (sum, item) => sum + item.steps.length);

  Map<String, dynamic> exportMap() => {
    'app': 'mealtal',
    'name': '钢与铁',
    'schema': 1,
    'exportedAt': DateTime.now().toIso8601String(),
    'recipes': [for (final item in recipes) item.toJson()],
    'takeouts': [for (final item in takeouts) item.toJson()],
    'shops': [for (final item in shops) item.toJson()],
  };
}
