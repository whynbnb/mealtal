import 'dart:math';

import '../data/models.dart';
import 'app_state.dart';

/// 随机决定吃什么：先挑模式（外卖 / 下馆子 / 做饭），再从对应池子里抽。
enum DiceMode {
  surprise('随缘'),
  delivery('外卖'),
  dineIn('下馆子'),
  cook('做饭');

  const DiceMode(this.label);

  final String label;
}

class DiceRequest {
  const DiceRequest({
    this.mode = DiceMode.surprise,
    this.budget = 0,
    this.tags = const <String>{},
  });

  final DiceMode mode;

  /// 价格目标，0 表示不限。只对外卖和下馆子生效。
  final double budget;

  /// 命中的标签（任一命中即可）；空集表示不限。
  final Set<String> tags;
}

class DiceDish {
  const DiceDish({
    required this.dishId,
    required this.name,
    required this.price,
    this.qty = 1,
  });

  final String dishId;
  final String name;
  final double price;
  final int qty;

  double get subtotal => price * qty;
}

class DicePick {
  const DicePick({
    required this.mode,
    this.shop,
    this.recipe,
    this.dishes = const <DiceDish>[],
    this.total = 0,
    this.budget = 0,
    this.tagsHit = const <String>[],
  });

  final DiceMode mode;
  final Shop? shop;
  final Recipe? recipe;
  final List<DiceDish> dishes;
  final double total;
  final double budget;

  /// 这次结果命中的标签，用来在界面上解释为什么是它。
  final List<String> tagsHit;

  bool get isCook => recipe != null;
  bool get overBudget => budget > 0 && total > budget + 0.001;

  String get fingerprint {
    final r = recipe;
    if (r != null) return 'cook:${r.id}';
    final s = shop;
    if (s == null) return 'none';
    final items = dishes.map((d) => '${d.dishId}x${d.qty}').join(',');
    return '${s.id}|$items';
  }
}

/// 纯逻辑的随机器，方便单独测试。不依赖 Flutter。
class DiceEngine {
  DiceEngine(this.app, {Random? random}) : _random = random ?? Random();

  final AppState app;
  final Random _random;

  static String _key(String value) => value.trim().toLowerCase();

  static bool _matches(Set<String> wanted, Iterable<String> available) {
    if (wanted.isEmpty) return true;
    final pool = available.map(_key).where((e) => e.isNotEmpty).toSet();
    return wanted.map(_key).any(pool.contains);
  }

  static List<String> _hits(Set<String> wanted, Iterable<String> available) {
    if (wanted.isEmpty) return const <String>[];
    final pool = available.toList();
    final keys = pool.map(_key).toSet();
    return [
      for (final tag in wanted)
        if (keys.contains(_key(tag))) tag,
    ];
  }

  List<Recipe> _recipes(Set<String> tags) =>
      app.recipes.where((recipe) => _matches(tags, recipe.tags)).toList();

  List<Shop> _shops(DiceMode mode, Set<String> tags) {
    if (mode != DiceMode.delivery && mode != DiceMode.dineIn) {
      return const <Shop>[];
    }
    final channel = mode == DiceMode.delivery
        ? MealChannel.delivery
        : MealChannel.dineIn;
    return app.shops
        .where(
          (shop) =>
              !shop.closed &&
              shop.supports(channel) &&
              app.menuForShop(shop).isNotEmpty &&
              _matches(tags, app.tagsOfShop(shop)),
        )
        .toList();
  }

  /// 某个模式下有多少个候选，用来提示「今天没有符合条件的店」。
  int candidateCount(DiceMode mode, Set<String> tags) {
    if (mode == DiceMode.cook) return _recipes(tags).length;
    if (mode == DiceMode.surprise) {
      return _shops(DiceMode.delivery, tags).length +
          _shops(DiceMode.dineIn, tags).length +
          _recipes(tags).length;
    }
    return _shops(mode, tags).length;
  }

  List<DiceMode> _modes(DiceRequest request) {
    if (request.mode != DiceMode.surprise) return [request.mode];
    final modes = <DiceMode>[];
    if (_shops(DiceMode.delivery, request.tags).isNotEmpty) {
      modes.add(DiceMode.delivery);
    }
    if (_shops(DiceMode.dineIn, request.tags).isNotEmpty) {
      modes.add(DiceMode.dineIn);
    }
    // 设了价格目标就是出来吃的，不再摇到做饭。
    if (request.budget <= 0 && _recipes(request.tags).isNotEmpty) {
      modes.add(DiceMode.cook);
    }
    return modes;
  }

  DicePick? roll(DiceRequest request, {String? avoid}) {
    for (var attempt = 0; attempt < 4; attempt++) {
      final pick = _once(request);
      if (pick == null) return null;
      if (avoid == null || pick.fingerprint != avoid) return pick;
      if (attempt == 3) return pick;
    }
    return null;
  }

  DicePick? _once(DiceRequest request) {
    final modes = _modes(request);
    if (modes.isEmpty) return null;
    final mode = modes[_random.nextInt(modes.length)];
    return mode == DiceMode.cook
        ? _rollRecipe(request)
        : _rollShop(mode, request);
  }

  DicePick? _rollRecipe(DiceRequest request) {
    final recipes = _recipes(request.tags);
    if (recipes.isEmpty) return null;
    final recipe = recipes[_random.nextInt(recipes.length)];
    return DicePick(
      mode: DiceMode.cook,
      recipe: recipe,
      tagsHit: _hits(request.tags, recipe.tags),
    );
  }

  DicePick? _rollShop(DiceMode mode, DiceRequest request) {
    final shops = _shops(mode, request.tags)..shuffle(_random);
    if (shops.isEmpty) return null;

    final combos = <_Combo>[];
    for (final shop in shops) {
      final dishes = _compose(app.menuForShop(shop), request.budget);
      if (dishes == null || dishes.isEmpty) continue;
      combos.add(_Combo(shop, dishes));
    }
    if (combos.isEmpty) return null;

    final _Combo chosen;
    if (request.budget <= 0) {
      chosen = combos[_random.nextInt(combos.length)];
    } else {
      final under = combos
          .where((combo) => combo.total <= request.budget + 0.001)
          .toList();
      if (under.isNotEmpty) {
        // 在预算内尽量贴近目标价，但仍然保留一点随机。
        under.sort((a, b) => b.total.compareTo(a.total));
        chosen = under[_random.nextInt(min(4, under.length))];
      } else {
        // 预算实在不够，退而求其次给最便宜的组合。
        combos.sort((a, b) => a.total.compareTo(b.total));
        chosen = combos.first;
      }
    }

    final shopTags = app.tagsOfShop(chosen.shop);
    return DicePick(
      mode: mode,
      shop: chosen.shop,
      dishes: chosen.dishes,
      total: chosen.total,
      budget: request.budget,
      tagsHit: _hits(request.tags, shopTags),
    );
  }

  /// 在一家店的菜单里凑一份：不限价时随机 1~3 道，设了目标就在预算内尽量贴近。
  List<DiceDish>? _compose(List<MenuEntry> menu, double budget) {
    final priced = menu.where((entry) => entry.price > 0).toList();
    if (priced.isEmpty) {
      if (menu.isEmpty) return null;
      return [
        DiceDish(
          dishId: menu.first.dishId,
          name: menu.first.name,
          price: menu.first.price,
        ),
      ];
    }

    if (budget <= 0) {
      final count = min(3, priced.length);
      final take = 1 + _random.nextInt(count);
      final pool = [...priced]..shuffle(_random);
      return [
        for (final entry in pool.take(take))
          DiceDish(dishId: entry.dishId, name: entry.name, price: entry.price),
      ];
    }

    final affordable = priced
        .where((entry) => entry.price <= budget + 0.001)
        .toList();
    if (affordable.isEmpty) {
      final cheapest = priced.reduce(
        (a, b) => a.price <= b.price ? a : b,
      );
      return [
        DiceDish(
          dishId: cheapest.dishId,
          name: cheapest.name,
          price: cheapest.price,
        ),
      ];
    }

    var best = <MenuEntry>[];
    var bestTotal = 0.0;
    final maxTake = min(3, affordable.length);
    for (var attempt = 0; attempt < 100; attempt++) {
      final take = 1 + _random.nextInt(maxTake);
      final pool = [...affordable]..shuffle(_random);
      final picked = pool.take(take).toList();
      final total = picked.fold(0.0, (sum, entry) => sum + entry.price);
      if (total <= budget + 0.001 && total > bestTotal) {
        best = picked;
        bestTotal = total;
      }
    }
    if (best.isEmpty) return null;
    return [
      for (final entry in best)
        DiceDish(dishId: entry.dishId, name: entry.name, price: entry.price),
    ];
  }
}

class _Combo {
  _Combo(this.shop, this.dishes);

  final Shop shop;
  final List<DiceDish> dishes;

  double get total => dishes.fold(0, (sum, dish) => sum + dish.subtotal);
}
