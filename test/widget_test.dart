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

  test('店铺的渠道与菜单能往返', () {
    final shop = Shop(
      name: '巷口面馆',
      category: '面馆',
      delivery: true,
      dineIn: false,
      dishes: [ShopDish(name: '牛肉面', price: 22, note: '汤浓')],
    );

    final restored = Shop.fromJson(shop.toJson());

    expect(restored.delivery, isTrue);
    expect(restored.dineIn, isFalse);
    expect(restored.channels, [MealChannel.delivery]);
    expect(restored.channelLabel, '仅外卖');
    expect(restored.dishes.single.price, 22);
  });

  test('旧店铺 JSON 没有渠道字段时默认两边都做', () {
    final restored = Shop.fromJson({
      'name': '老店',
      'createdAt': DateTime(2026, 1, 1).toIso8601String(),
    });

    expect(restored.delivery, isTrue);
    expect(restored.dineIn, isTrue);
    expect(restored.channelLabel, '外卖 · 堂食');
  });

  test('一顿由多道菜组成，金额与摘要正确', () {
    final meal = Meal(
      shopId: 's1',
      shopName: '面馆',
      items: [
        MealItem(name: '牛肉面', price: 22, qty: 2),
        MealItem(name: '卤蛋', price: 3),
      ],
      total: 47,
      channel: MealChannel.dineIn,
    );

    final restored = Meal.fromJson(meal.toJson());

    expect(restored.computedTotal, 47);
    expect(restored.summary, '牛肉面 ×2 + 卤蛋');
    expect(restored.dishCount, 3);
    expect(restored.channel, MealChannel.dineIn);
  });
}
