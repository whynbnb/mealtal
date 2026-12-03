import 'package:flutter_test/flutter_test.dart';
import 'package:mealtal/data/models.dart';

void main() {
  test('菜谱可以完整地 JSON 往返', () {
    final recipe = Recipe(
      title: '番茄炒蛋',
      summary: '十分钟快手菜',
      minutes: 10,
      servings: 2,
      rating: 4,
      tags: const ['快手', '家常'],
      ingredients: [
        Ingredient(name: '番茄', amount: '2 个', note: '切块'),
        Ingredient(name: '鸡蛋', amount: '3 个'),
      ],
      steps: [
        RecipeStep(title: '打蛋', description: '加一点盐打散'),
        RecipeStep(title: '下锅', description: '热锅冷油', minutes: 3),
      ],
    );

    final restored = Recipe.fromJson(recipe.toJson());

    expect(restored.id, recipe.id);
    expect(restored.title, '番茄炒蛋');
    expect(restored.tags, ['快手', '家常']);
    expect(restored.ingredients.length, 2);
    expect(restored.ingredients.first.amount, '2 个');
    expect(restored.steps.last.minutes, 3);
  });

  test('外卖与小店也能往返', () {
    final takeout = Takeout(shopName: '兰州拉面', price: 28.5, favorite: true);
    final shop = Shop(
      name: '巷口面馆',
      category: '面馆',
      dishes: [ShopDish(name: '牛肉面', price: 22)],
    );

    expect(Takeout.fromJson(takeout.toJson()).price, 28.5);
    expect(Takeout.fromJson(takeout.toJson()).favorite, true);
    expect(Shop.fromJson(shop.toJson()).dishes.single.name, '牛肉面');
  });
}
