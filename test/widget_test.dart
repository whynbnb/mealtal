import 'dart:math';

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
    expect(restored.brandId, isEmpty);
    expect(restored.priceOverrides, isEmpty);
  });

  test('歇业状态能往返，且不影响品牌与覆盖价', () {
    final shop = Shop(
      name: '老店',
      closed: true,
      brandId: 'b1',
      priceOverrides: {'d1': 9},
      delivery: true,
      dineIn: false,
    );

    final restored = Shop.fromJson(shop.toJson());
    expect(restored.closed, isTrue);
    expect(restored.brandId, 'b1');
    expect(restored.priceOverrides['d1'], 9);

    final reopened = restored.withState(closed: false);
    expect(reopened.closed, isFalse);
    expect(reopened.brandId, 'b1');
    expect(reopened.priceOverrides['d1'], 9);
  });

  test('标签能往返，withState 不会丢标签', () {
    final shop = Shop(
      name: '自助餐厅',
      tags: const ['自助餐', '聚餐'],
      delivery: true,
      dineIn: true,
    );
    final restored = Shop.fromJson(shop.toJson());
    expect(restored.tags, ['自助餐', '聚餐']);

    final reopened = restored.withState(closed: true);
    expect(reopened.closed, isTrue);
    expect(reopened.tags, ['自助餐', '聚餐']);

    final brand = Brand(name: '连锁品牌', tags: const ['连锁']);
    expect(Brand.fromJson(brand.toJson()).tags, ['连锁']);
  });

  test('静态与动态价格能往返，动态值偏向典型值', () {
    final fixed = PriceInfo(value: 25);
    final restoredFixed = PriceInfo.fromJson(fixed.toJson());
    expect(restoredFixed.mode, PriceMode.fixed);
    expect(restoredFixed.value, 25);

    final ranged = PriceInfo(
      mode: PriceMode.ranged,
      min: 20,
      max: 40,
      typical: 30,
    );
    final restored = PriceInfo.fromJson(ranged.toJson());
    expect(restored.mode, PriceMode.ranged);
    expect(restored.effective, 30);

    final random = Random(4);
    var nearTypical = 0;
    for (var i = 0; i < 200; i++) {
      final value = restored.roll(random);
      expect(value, inInclusiveRange(20, 40));
      if ((value - 30).abs() <= 5) nearTypical++;
    }
    expect(nearTypical, greaterThan(100));
  });

  test('菜谱和店铺的价格字段能往返', () {
    final recipe = Recipe(
      title: '菜',
      price: const PriceInfo(mode: PriceMode.ranged, min: 8, max: 18, typical: 12),
    );
    final shop = Shop(
      name: '店',
      price: const PriceInfo(value: 30),
      delivery: true,
      dineIn: true,
    );
    expect(Recipe.fromJson(recipe.toJson()).price.mode, PriceMode.ranged);
    expect(Shop.fromJson(shop.toJson()).price.value, 30);
    expect(shop.withState(closed: true).price.value, 30);
  });

  test('用餐标签能往返', () {
    final meal = Meal(shopName: '小店', tags: const ['加班餐', '聚餐']);
    final restored = Meal.fromJson(meal.toJson());
    expect(restored.tags, ['加班餐', '聚餐']);
    expect(restored.withFavorite(true).tags, ['加班餐', '聚餐']);
  });

  test('品牌共享菜单 + 门店覆盖价', () {
    final brand = Brand(
      name: 'KFC',
      category: '快餐',
      dishes: [
        BrandDish(id: 'd1', name: '香辣鸡腿堡', price: 21),
        BrandDish(id: 'd2', name: '原味鸡', price: 12),
      ],
    );
    final shop = Shop(
      name: 'KFC（学府路店）',
      brandId: brand.id,
      priceOverrides: {'d1': 23},
      dishes: [ShopDish(name: '限定蛋挞', price: 6)],
    );

    final menu = buildMenu(shop, brand);

    expect(menu.length, 3);
    expect(menu[0].name, '香辣鸡腿堡');
    expect(menu[0].price, 23, reason: '门店单独定价优先');
    expect(menu[0].brandPrice, 21);
    expect(menu[0].overridden, isTrue);
    expect(menu[1].price, 12, reason: '没有覆盖时跟随品牌默认价');
    expect(menu[1].overridden, isFalse);
    expect(menu[2].fromBrand, isFalse);
    expect(menu[2].name, '限定蛋挞');

    final restored = Shop.fromJson(shop.toJson());
    expect(restored.brandId, brand.id);
    expect(restored.priceOverrides['d1'], 23);
    expect(restored.priceForBrandDish(brand.dishes.first), 23);
  });

  test('品牌 JSON 往返', () {
    final brand = Brand(
      name: '麦当劳',
      category: '快餐',
      note: '24 小时',
      dishes: [BrandDish(name: '巨无霸', price: 25)],
    );
    final restored = Brand.fromJson(brand.toJson());
    expect(restored.name, '麦当劳');
    expect(restored.dishes.single.name, '巨无霸');
    expect(restored.dishes.single.price, 25);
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
