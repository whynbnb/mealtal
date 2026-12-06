import 'dart:math';

import '../data/models.dart';
import 'app_state.dart';

/// 随机决定吃什么：先挑模式（外卖 / 下馆子 / 做饭），再从对应池子里抽。
enum DiceMode {
  delivery('外卖'),
  dineIn('下馆子'),
  cook('做饭');

  const DiceMode(this.label);

  final String label;
}

class DiceRequest {
  const DiceRequest({
    this.modes = const {
      DiceMode.delivery,
      DiceMode.dineIn,
      DiceMode.cook,
    },
    this.budget = 0,
    this.tags = const <String>{},
    this.blocked = const <String>{},
  });

  /// 参与随机的模式，可以多选；摇一次会从这些模式里随机一个。
  final Set<DiceMode> modes;

  /// 价格目标，0 表示不限。只对外卖和下馆子生效。
  final double budget;

  /// 命中的标签（任一命中即可）；空集表示不限。
  final Set<String> tags;

  /// 本轮不想再摇到的结果指纹。
  final Set<String> blocked;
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
    this.priceInfo = const PriceInfo(),
  });

  final DiceMode mode;
  final Shop? shop;
  final Recipe? recipe;
  final List<DiceDish> dishes;
  final double total;
  final double budget;

  /// 价格来源：菜谱或店铺的价格设定；没设时 total 是菜品小计。
  final PriceInfo priceInfo;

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

  DiceHistoryEntry toHistory() => DiceHistoryEntry(
    fingerprint: fingerprint,
    mode: mode.label,
    title: recipe?.title ?? shop?.name ?? '没摇到',
    detail: isCook
        ? (recipe?.summary ?? '')
        : dishes.map((dish) => '${dish.name}×${dish.qty}').join(' + '),
    total: total,
    tagsHit: tagsHit,
  );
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

  List<Recipe> _recipes(Set<String> tags) {
    var list = app.recipes
        .where((recipe) => _matches(tags, recipe.tags))
        .toList();
    final recent = _recentDishes;
    if (recent.isNotEmpty) {
      final fresh = list
          .where((recipe) => !recent.contains(recipe.title.toLowerCase()))
          .toList();
      if (fresh.isNotEmpty) list = fresh;
    }
    return list;
  }

  Set<String> get _recentDishes => app.avoidDays > 0
      ? app.recentDishNames(Duration(days: app.avoidDays))
      : const <String>{};

  List<Shop> _shops(DiceMode mode, Set<String> tags) {
    if (mode != DiceMode.delivery && mode != DiceMode.dineIn) {
      return const <Shop>[];
    }
    final channel = mode == DiceMode.delivery
        ? MealChannel.delivery
        : MealChannel.dineIn;
    var list = app.shops
        .where(
          (shop) =>
              !shop.closed &&
              shop.supports(channel) &&
              app.menuForShop(shop).isNotEmpty &&
              _matches(tags, app.tagsOfShop(shop)),
        )
        .toList();
    if (app.avoidDays > 0) {
      final recent = app.recentShopIds(Duration(days: app.avoidDays));
      final fresh = list.where((shop) => !recent.contains(shop.id)).toList();
      if (fresh.isNotEmpty) list = fresh;
    }
    return list;
  }

  /// 选中的模式里有多少个候选，用来提示「今天没有符合条件的店」。
  int candidateCount(
    Set<DiceMode> modes,
    Set<String> tags, {
    Set<String> blocked = const <String>{},
  }) {
    var total = 0;
    for (final mode in modes) {
      if (mode == DiceMode.cook) {
        total += _recipes(tags)
            .where((recipe) => !blocked.contains('cook:${recipe.id}'))
            .length;
      } else {
        // 被屏蔽的是「店 + 菜品组合」，不是整家店；菜单还有别的组合就仍可摇。
        for (final shop in _shops(mode, tags)) {
          final blockedHere = blocked
              .where((key) => key.startsWith('${shop.id}|'))
              .length;
          if (blockedHere < app.menuForShop(shop).length) total++;
        }
      }
    }
    return total;
  }

  List<DiceMode> _modes(DiceRequest request) {
    final modes = <DiceMode>[];
    for (final mode in request.modes) {
      if (mode == DiceMode.cook
          ? _recipes(request.tags).isNotEmpty
          : _shops(mode, request.tags).isNotEmpty) {
        modes.add(mode);
      }
    }
    return modes;
  }

  DicePick? roll(DiceRequest request, {String? avoid}) {
    final avoided = <String>{...request.blocked};
    if (avoid != null) avoided.add(avoid);
    DicePick? last;
    for (var attempt = 0; attempt < 6; attempt++) {
      final pick = _once(request);
      if (pick == null) return last;
      last = pick;
      if (!avoided.contains(pick.fingerprint)) return pick;
      avoided.add(pick.fingerprint);
    }
    return last;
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
    var pool = _recipes(request.tags);
    if (pool.isEmpty) return null;

    if (request.budget > 0) {
      // 设了价格目标时优先挑有价格、且贴近目标的菜谱。
      final priced = pool.where((recipe) => recipe.price.configured).toList();
      if (priced.isNotEmpty) {
        priced.sort((a, b) {
          final byGap = (a.price.effective - request.budget).abs().compareTo(
            (b.price.effective - request.budget).abs(),
          );
          return byGap != 0 ? byGap : a.title.compareTo(b.title);
        });
        pool = priced.take(min(4, priced.length)).toList();
      }
    }

    final recipe = pool[_random.nextInt(pool.length)];
    final price = recipe.price.configured
        ? recipe.price.roll(_random)
        : 0.0;
    return DicePick(
      mode: DiceMode.cook,
      recipe: recipe,
      total: price,
      budget: request.budget,
      priceInfo: recipe.price,
      tagsHit: _hits(request.tags, recipe.tags),
    );
  }

  DicePick? _rollShop(DiceMode mode, DiceRequest request) {
    final shops = _shops(mode, request.tags)..shuffle(_random);
    if (shops.isEmpty) return null;

    final combos = <_Combo>[];
    final recentDishes = _recentDishes;
    for (final shop in shops) {
      final frequent = {
        for (final item in app.favoriteDishesForShop(shop))
          item.name.toLowerCase(),
      };
      // 店铺设了价格时，菜品只是点单参考，价格由店铺设定决定。
      final dishes = _compose(
        app.menuForShop(shop),
        shop.price.configured ? 0 : request.budget,
        frequent,
        recentDishes,
      );
      if (dishes == null || dishes.isEmpty) continue;
      combos.add(
        _Combo(
          shop,
          dishes,
          shop.price.configured
              ? shop.price.roll(_random)
              : dishes.fold(0.0, (sum, dish) => sum + dish.subtotal),
          shop.price,
        ),
      );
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
      priceInfo: chosen.priceInfo,
      tagsHit: _hits(request.tags, shopTags),
    );
  }

  /// 近期吃过的菜排到后面，常点的菜排到前面，但都保留随机性。
  List<MenuEntry> _weightedPool(
    List<MenuEntry> menu,
    Set<String> frequent,
    Set<String> recent,
  ) {
    var pool = menu
        .where((entry) => !recent.contains(entry.name.toLowerCase()))
        .toList();
    if (pool.isEmpty) pool = menu;
    final shuffled = [...pool]..shuffle(_random);
    if (frequent.isEmpty || _random.nextDouble() >= 0.8) return shuffled;
    final favorites = shuffled
        .where((entry) => frequent.contains(entry.name.toLowerCase()))
        .toList();
    return [
      ...favorites,
      ...shuffled.where(
        (entry) => !frequent.contains(entry.name.toLowerCase()),
      ),
    ];
  }

  /// 在一家店的菜单里凑一份：不限价时随机 1~3 道，设了目标就在预算内尽量贴近。
  List<DiceDish>? _compose(
    List<MenuEntry> menu,
    double budget,
    Set<String> frequent,
    Set<String> recent,
  ) {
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

    final pool = _weightedPool(priced, frequent, recent);
    if (budget <= 0) {
      final count = min(3, pool.length);
      final take = 1 + _random.nextInt(count);
      final picked = pool;
      return [
        for (final entry in picked.take(take))
          DiceDish(dishId: entry.dishId, name: entry.name, price: entry.price),
      ];
    }

    final affordable = pool
        .where((entry) => entry.price <= budget + 0.001)
        .toList();
    if (affordable.isEmpty) {
      final cheapest = pool.reduce(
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
      final pool = [
        ..._weightedPool(affordable, frequent, const <String>{}),
      ]..shuffle(_random);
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
  _Combo(this.shop, this.dishes, this.total, this.priceInfo);

  final Shop shop;
  final List<DiceDish> dishes;
  final double total;
  final PriceInfo priceInfo;
}
