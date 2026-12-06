import 'dart:math' as math;

/// 价格可以是固定值，也可以是一个范围 + 典型值，随机时偏向典型值取值。
enum PriceMode {
  fixed('fixed', '静态'),
  ranged('ranged', '动态');

  const PriceMode(this.code, this.label);

  final String code;
  final String label;

  static PriceMode parse(Object? value) {
    final text = value?.toString() ?? '';
    for (final mode in values) {
      if (mode.code == text || mode.label == text) return mode;
    }
    return PriceMode.fixed;
  }
}

class PriceInfo {
  const PriceInfo({
    this.mode = PriceMode.fixed,
    this.value = 0,
    this.min = 0,
    this.max = 0,
    this.typical = 0,
  });

  factory PriceInfo.fromJson(Object? raw) {
    if (raw is! Map) return const PriceInfo();
    final m = Map<String, dynamic>.from(raw);
    return PriceInfo(
      mode: PriceMode.parse(m['mode']),
      value: _dbl(m['value']),
      min: _dbl(m['min']),
      max: _dbl(m['max']),
      typical: _dbl(m['typical']),
    );
  }

  final PriceMode mode;
  final double value;
  final double min;
  final double max;
  final double typical;

  /// 默认（静态 0）表示没设价格，随机时退回用菜品小计。
  bool get configured => mode == PriceMode.fixed ? value > 0 : max > 0;

  double get effective {
    if (mode == PriceMode.fixed) return value;
    if (max <= 0) return 0;
    return typical > 0 ? typical : (min + max) / 2;
  }

  /// 动态价格在 [min, max] 里取一个值，用三角分布偏向典型值。
  double roll(math.Random random) {
    if (mode == PriceMode.fixed) return value;
    final low = min < 0 ? 0.0 : min;
    final high = max <= low ? low : max;
    if (high <= 0) return 0;
    final center = typical <= 0
        ? (low + high) / 2
        : typical.clamp(low, high).toDouble();
    final u = random.nextDouble();
    if (u < 0.5) return low + (center - low) * math.sqrt(2 * u);
    return high - (high - center) * math.sqrt(2 * (1 - u));
  }

  Map<String, dynamic> toJson() => {
    'mode': mode.code,
    'value': value,
    'min': min,
    'max': max,
    'typical': typical,
  };
}

final math.Random _rnd = math.Random();

/// 本地短 ID，足够一个人用一辈子。
String newId() {
  final t = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final r = _rnd.nextInt(1 << 30).toRadixString(36);
  return '$t$r';
}

String _str(Object? v) => v?.toString() ?? '';

String? _optStr(Object? v) {
  final s = _str(v).trim();
  return s.isEmpty ? null : s;
}

double _dbl(Object? v) {
  if (v is num) return v.toDouble();
  return double.tryParse(_str(v)) ?? 0;
}

int _int(Object? v) {
  if (v is num) return v.toInt();
  return int.tryParse(_str(v)) ?? 0;
}

DateTime _date(Object? v) {
  if (v is num) return DateTime.fromMillisecondsSinceEpoch(v.toInt());
  return DateTime.tryParse(_str(v)) ?? DateTime.now();
}

/// 把「自助餐 深夜营业」这类输入拆成去重后的标签。逗号、顿号、空白都算分隔符。
List<String> splitTags(String text) {
  final seen = <String>{};
  final tags = <String>[];
  for (final part in text.split(RegExp(r'[\s,，、]+'))) {
    final tag = part.trim();
    if (tag.isEmpty) continue;
    if (seen.add(tag.toLowerCase())) tags.add(tag);
  }
  return tags;
}

/// 把「800g」「2 个」「半勺」拆成数量与单位；解析不出来时数量为 0。
({double quantity, String unit}) parseAmountUnit(String text) {
  final value = text.trim();
  if (value.isEmpty) return (quantity: 0, unit: '');

  final match = RegExp(
    r'(\d+\s*/\s*\d+|\d+(?:\.\d+)?)\s*([\u4e00-\u9fa5a-zA-Z]+)?',
  ).firstMatch(value);
  if (match != null) {
    final raw = match.group(1)!.replaceAll(RegExp(r'\s+'), '');
    double? quantity;
    if (raw.contains('/')) {
      final parts = raw.split('/');
      final a = double.tryParse(parts[0]);
      final b = double.tryParse(parts[1]);
      if (a != null && b != null && b != 0) quantity = a / b;
    } else {
      quantity = double.tryParse(raw);
    }
    if (quantity != null) {
      return (quantity: quantity, unit: (match.group(2) ?? '').trim());
    }
  }

  const chinese = {
    '半': 0.5,
    '一': 1.0,
    '两': 2.0,
    '二': 2.0,
    '三': 3.0,
    '四': 4.0,
    '五': 5.0,
    '六': 6.0,
    '七': 7.0,
    '八': 8.0,
    '九': 9.0,
    '十': 10.0,
  };
  for (final entry in chinese.entries) {
    if (!value.startsWith(entry.key)) continue;
    final rest = value.substring(entry.key.length).trim();
    return (quantity: entry.value, unit: rest);
  }
  return (quantity: 0, unit: '');
}

List<String> _strList(Object? v) {
  if (v is List) {
    return [
      for (final e in v)
        if (_str(e).trim().isNotEmpty) _str(e).trim(),
    ];
  }
  return <String>[];
}

Map<String, double> _doubleMap(Object? v) {
  if (v is Map) {
    return {
      for (final entry in v.entries) '${entry.key}': _dbl(entry.value),
    };
  }
  return <String, double>{};
}

List<Map<String, dynamic>> _mapList(Object? v) {
  if (v is List) {
    return [
      for (final e in v)
        if (e is Map) Map<String, dynamic>.from(e),
    ];
  }
  return <Map<String, dynamic>>[];
}

// ---------------------------------------------------------------------------
// 材料
// ---------------------------------------------------------------------------

class Ingredient {
  Ingredient({
    String? id,
    this.name = '',
    this.amount = '',
    this.note = '',
    this.image,
  }) : id = id ?? newId();

  factory Ingredient.fromJson(Map<String, dynamic> m) => Ingredient(
    id: _optStr(m['id']),
    name: _str(m['name']),
    amount: _str(m['amount']),
    note: _str(m['note']),
    image: _optStr(m['image']),
  );

  final String id;
  final String name;
  final String amount;
  final String note;
  final String? image;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'amount': amount,
    'note': note,
    'image': image,
  };
}

// ---------------------------------------------------------------------------
// 步骤
// ---------------------------------------------------------------------------

class RecipeStep {
  RecipeStep({
    String? id,
    this.title = '',
    this.description = '',
    this.image,
    this.minutes = 0,
  }) : id = id ?? newId();

  factory RecipeStep.fromJson(Map<String, dynamic> m) => RecipeStep(
    id: _optStr(m['id']),
    title: _str(m['title']),
    description: _str(m['description']),
    image: _optStr(m['image']),
    minutes: _int(m['minutes']),
  );

  final String id;
  final String title;
  final String description;
  final String? image;
  final int minutes;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'image': image,
    'minutes': minutes,
  };
}

// ---------------------------------------------------------------------------
// 菜谱
// ---------------------------------------------------------------------------

class Recipe {
  Recipe({
    String? id,
    this.title = '',
    this.summary = '',
    this.cover,
    this.minutes = 0,
    this.servings = 0,
    this.rating = 0,
    PriceInfo? price,
    List<String>? tags,
    List<Ingredient>? ingredients,
    List<RecipeStep>? steps,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? newId(),
       price = price ?? const PriceInfo(),
       tags = tags ?? <String>[],
       ingredients = ingredients ?? <Ingredient>[],
       steps = steps ?? <RecipeStep>[],
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  factory Recipe.fromJson(Map<String, dynamic> m) => Recipe(
    id: _optStr(m['id']),
    title: _str(m['title']),
    summary: _str(m['summary']),
    cover: _optStr(m['cover']),
    minutes: _int(m['minutes']),
    servings: _int(m['servings']),
    rating: _dbl(m['rating']),
    price: PriceInfo.fromJson(m['price']),
    tags: _strList(m['tags']),
    ingredients: [
      for (final e in _mapList(m['ingredients'])) Ingredient.fromJson(e),
    ],
    steps: [for (final e in _mapList(m['steps'])) RecipeStep.fromJson(e)],
    createdAt: _date(m['createdAt']),
    updatedAt: _date(m['updatedAt']),
  );

  final String id;
  final String title;
  final String summary;
  final String? cover;
  final int minutes;
  final int servings;
  final double rating;

  /// 做这道菜的价格：可以是固定值，也可以是范围 + 典型值。
  final PriceInfo price;
  final List<String> tags;
  final List<Ingredient> ingredients;
  final List<RecipeStep> steps;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'summary': summary,
    'cover': cover,
    'minutes': minutes,
    'servings': servings,
    'rating': rating,
    'price': price.toJson(),
    'tags': tags,
    'ingredients': [for (final e in ingredients) e.toJson()],
    'steps': [for (final e in steps) e.toJson()],
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };
}

// ---------------------------------------------------------------------------
// 店铺 · 菜单
// ---------------------------------------------------------------------------

class ShopDish {
  ShopDish({
    String? id,
    this.name = '',
    this.price = 0,
    this.note = '',
    this.image,
  }) : id = id ?? newId();

  factory ShopDish.fromJson(Map<String, dynamic> m) => ShopDish(
    id: _optStr(m['id']),
    name: _str(m['name']),
    price: _dbl(m['price']),
    note: _str(m['note']),
    image: _optStr(m['image']),
  );

  final String id;
  final String name;
  final double price;
  final String note;
  final String? image;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'price': price,
    'note': note,
    'image': image,
  };
}

/// 一家店可以只做外卖、只做堂食，或者两边都做。
class Shop {
  Shop({
    String? id,
    this.name = '',
    this.category = '',
    this.address = '',
    this.phone = '',
    this.rating = 0,
    this.note = '',
    PriceInfo? price,
    List<String>? tags,
    List<String>? images,
    List<ShopDish>? dishes,
    this.favorite = false,
    this.closed = false,
    this.delivery = true,
    this.dineIn = true,
    this.brandId = '',
    Map<String, double>? priceOverrides,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? newId(),
       price = price ?? const PriceInfo(),
       tags = tags ?? <String>[],
       images = images ?? <String>[],
       dishes = dishes ?? <ShopDish>[],
       priceOverrides = priceOverrides ?? <String, double>{},
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? createdAt ?? DateTime.now();

  factory Shop.fromJson(Map<String, dynamic> m) {
    final created = _date(m['createdAt']);
    return Shop(
      id: _optStr(m['id']),
      name: _str(m['name']),
      category: _str(m['category']),
      address: _str(m['address']),
      phone: _str(m['phone']),
      rating: _dbl(m['rating']),
      note: _str(m['note']),
      price: PriceInfo.fromJson(m['price']),
      tags: _strList(m['tags']),
      images: _strList(m['images']),
      dishes: [for (final e in _mapList(m['dishes'])) ShopDish.fromJson(e)],
      favorite: m['favorite'] == true,
      closed: m['closed'] == true,
      // 旧数据没有这两个字段，默认两边都做。
      delivery: m['delivery'] != false,
      dineIn: m['dineIn'] != false,
      brandId: _str(m['brandId']),
      priceOverrides: _doubleMap(m['priceOverrides']),
      createdAt: created,
      updatedAt: m['updatedAt'] == null ? created : _date(m['updatedAt']),
    );
  }

  final String id;
  final String name;
  final String category;
  final String address;
  final String phone;
  final double rating;
  final String note;

  /// 这一顿的价格；没设时随机用菜单小计。
  final PriceInfo price;

  /// 自由标签，用来筛选和随机，例如「自助餐」「深夜营业」。
  final List<String> tags;
  final List<String> images;
  final List<ShopDish> dishes;
  final bool favorite;

  /// 已歇业 / 关闭：保留历史和菜单，但不再参与推荐，也不能记新的用餐。
  final bool closed;
  final bool delivery;
  final bool dineIn;

  /// 所属连锁品牌；独立店铺为空。
  final String brandId;

  /// 品牌菜品 ID → 本店价格。为空表示跟随品牌默认价。
  final Map<String, double> priceOverrides;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get hasBrand => brandId.isNotEmpty;

  double priceForBrandDish(BrandDish dish) =>
      priceOverrides[dish.id] ?? dish.price;

  String? get cover => images.isEmpty ? null : images.first;

  List<MealChannel> get channels => [
    if (delivery) MealChannel.delivery,
    if (dineIn) MealChannel.dineIn,
  ];

  String get channelLabel {
    if (delivery && dineIn) return '外卖 · 堂食';
    if (delivery) return '仅外卖';
    if (dineIn) return '仅堂食';
    return '未设置';
  }

  bool supports(MealChannel channel) =>
      channel == MealChannel.delivery ? delivery : dineIn;

  Shop withFavorite(bool value) => withState(favorite: value);

  Shop withName(String value) => Shop(
    id: id,
    name: value,
    category: category,
    address: address,
    phone: phone,
    rating: rating,
    note: note,
    price: price,
    tags: tags,
    images: images,
    dishes: dishes,
    favorite: favorite,
    closed: closed,
    delivery: delivery,
    dineIn: dineIn,
    brandId: brandId,
    priceOverrides: priceOverrides,
    createdAt: createdAt,
    updatedAt: DateTime.now(),
  );

  Shop withState({bool? favorite, bool? closed, DateTime? updatedAt}) => Shop(
    id: id,
    name: name,
    category: category,
    address: address,
    phone: phone,
    rating: rating,
    note: note,
    price: price,
    tags: tags,
    images: images,
    dishes: dishes,
    favorite: favorite ?? this.favorite,
    closed: closed ?? this.closed,
    delivery: delivery,
    dineIn: dineIn,
    brandId: brandId,
    priceOverrides: priceOverrides,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'address': address,
    'phone': phone,
    'rating': rating,
    'note': note,
    'price': price.toJson(),
    'tags': tags,
    'images': images,
    'dishes': [for (final e in dishes) e.toJson()],
    'favorite': favorite,
    'closed': closed,
    'delivery': delivery,
    'dineIn': dineIn,
    'brandId': brandId,
    'priceOverrides': priceOverrides,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };
}

// ---------------------------------------------------------------------------
// 用餐：店铺 + 若干道菜的组合
// ---------------------------------------------------------------------------

enum MealChannel {
  delivery('delivery', '外卖'),
  dineIn('dineIn', '堂食');

  const MealChannel(this.code, this.label);

  final String code;
  final String label;

  static MealChannel parse(Object? value) {
    final text = value?.toString() ?? '';
    for (final item in values) {
      if (item.code == text || item.label == text) return item;
    }
    return MealChannel.delivery;
  }
}

enum MealSlot {
  breakfast('breakfast', '早餐'),
  lunch('lunch', '午餐'),
  dinner('dinner', '晚餐'),
  snack('snack', '夜宵');

  const MealSlot(this.code, this.label);

  final String code;
  final String label;

  static MealSlot parse(Object? value) {
    final text = value?.toString() ?? '';
    for (final item in values) {
      if (item.code == text || item.label == text) return item;
    }
    return MealSlot.lunch;
  }

  static MealSlot guess(DateTime time) {
    final hour = time.hour;
    if (hour < 10) return MealSlot.breakfast;
    if (hour < 15) return MealSlot.lunch;
    if (hour < 21) return MealSlot.dinner;
    return MealSlot.snack;
  }
}

class MealItem {
  MealItem({
    String? id,
    this.dishId = '',
    this.name = '',
    this.price = 0,
    this.qty = 1,
  }) : id = id ?? newId();

  factory MealItem.fromJson(Map<String, dynamic> m) => MealItem(
    id: _optStr(m['id']),
    dishId: _str(m['dishId']),
    name: _str(m['name']),
    price: _dbl(m['price']),
    qty: _int(m['qty']) <= 0 ? 1 : _int(m['qty']),
  );

  final String id;

  /// 对应店铺菜单里的菜品；菜单外的菜为空。
  final String dishId;
  final String name;
  final double price;
  final int qty;

  double get subtotal => price * qty;

  Map<String, dynamic> toJson() => {
    'id': id,
    'dishId': dishId,
    'name': name,
    'price': price,
    'qty': qty,
  };
}

class Meal {
  Meal({
    String? id,
    this.shopId = '',
    this.shopName = '',
    this.title = '',
    List<MealItem>? items,
    this.total = 0,
    this.rating = 0,
    this.channel = MealChannel.delivery,
    this.platform = '',
    DateTime? eatenAt,
    this.note = '',
    this.image,
    this.favorite = false,
    List<String>? tags,
    MealSlot? slot,
    this.actualTotal = 0,
    this.discount = 0,
    int people = 1,
  }) : id = id ?? newId(),
       tags = tags ?? <String>[],
       items = items ?? <MealItem>[],
       eatenAt = eatenAt ?? DateTime.now(),
       slot = slot ?? MealSlot.guess(eatenAt ?? DateTime.now()),
       people = people < 1 ? 1 : people;

  factory Meal.fromJson(Map<String, dynamic> m) => Meal(
    id: _optStr(m['id']),
    shopId: _str(m['shopId']),
    shopName: _str(m['shopName']),
    title: _str(m['title']),
    items: [for (final e in _mapList(m['items'])) MealItem.fromJson(e)],
    total: _dbl(m['total']),
    rating: _dbl(m['rating']),
    channel: MealChannel.parse(m['channel']),
    platform: _str(m['platform']),
    eatenAt: _date(m['eatenAt']),
    note: _str(m['note']),
    image: _optStr(m['image']),
    favorite: m['favorite'] == true,
    tags: _strList(m['tags']),
    slot: m['slot'] == null ? null : MealSlot.parse(m['slot']),
    actualTotal: _dbl(m['actualTotal']),
    discount: _dbl(m['discount']),
    people: _int(m['people']) <= 0 ? 1 : _int(m['people']),
  );

  final String id;

  /// 自由标签，用来筛选和统计花销，例如「加班餐」「聚餐」。
  final List<String> tags;

  /// 关联的店铺；店被删掉时，这条餐也会一起删。
  final String shopId;
  final String shopName;

  /// 没有选具体菜品时的自由文本（例如旧数据迁移过来的「牛肉面 + 卤蛋」）。
  final String title;
  final List<MealItem> items;
  final double total;
  final double rating;
  final MealChannel channel;

  /// 外卖平台，例如美团 / 饿了么；堂食为空。
  final String platform;
  final DateTime eatenAt;
  final String note;
  final String? image;
  final bool favorite;

  /// 餐次，旧数据按用餐时间推断。
  final MealSlot slot;

  /// 实际支付金额；0 表示沿用 total。
  final double actualTotal;
  final double discount;
  final int people;

  double get effectiveTotal {
    if (actualTotal > 0) return actualTotal;
    if (discount > 0) return math.max(0, total - discount);
    return total;
  }

  double get perPerson =>
      people <= 0 ? effectiveTotal : effectiveTotal / people;

  double get computedTotal =>
      items.fold(0, (sum, item) => sum + item.subtotal);

  int get dishCount => items.fold(0, (sum, item) => sum + item.qty);

  String get summary {
    final parts = [
      for (final item in items)
        item.qty > 1 ? '${item.name} ×${item.qty}' : item.name,
    ];
    if (parts.isEmpty) return title;
    return parts.join(' + ');
  }

  Meal withShopName(String value) => Meal(
    id: id,
    shopId: shopId,
    shopName: value,
    title: title,
    items: items,
    total: total,
    rating: rating,
    channel: channel,
    platform: platform,
    eatenAt: eatenAt,
    note: note,
    image: image,
    favorite: favorite,
    tags: tags,
    slot: slot,
    actualTotal: actualTotal,
    discount: discount,
    people: people,
  );

  Meal withFavorite(bool value) => Meal(
    id: id,
    shopId: shopId,
    shopName: shopName,
    title: title,
    items: items,
    total: total,
    rating: rating,
    channel: channel,
    platform: platform,
    eatenAt: eatenAt,
    note: note,
    image: image,
    favorite: value,
    tags: tags,
    slot: slot,
    actualTotal: actualTotal,
    discount: discount,
    people: people,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'shopId': shopId,
    'shopName': shopName,
    'title': title,
    'items': [for (final e in items) e.toJson()],
    'total': total,
    'rating': rating,
    'channel': channel.code,
    'platform': platform,
    'eatenAt': eatenAt.toIso8601String(),
    'note': note,
    'image': image,
    'favorite': favorite,
    'tags': tags,
    'slot': slot.code,
    'actualTotal': actualTotal,
    'discount': discount,
    'people': people,
  };
}

// ---------------------------------------------------------------------------
// 购物清单
// ---------------------------------------------------------------------------

class ShoppingItem {
  ShoppingItem({
    String? id,
    required this.name,
    this.amount = '',
    this.note = '',
    this.recipe = '',
    this.checked = false,
    this.category = '',
    this.unit = '',
    this.quantity = 0,
    this.store = '',
  }) : id = id ?? newId();

  factory ShoppingItem.fromJson(Map<String, dynamic> m) => ShoppingItem(
    id: _optStr(m['id']),
    name: _str(m['name']),
    amount: _str(m['amount']),
    note: _str(m['note']),
    recipe: _str(m['recipe']),
    checked: m['checked'] == true,
    category: _str(m['category']),
    unit: _str(m['unit']),
    quantity: _dbl(m['quantity']),
    store: _str(m['store']),
  );

  final String id;
  final String name;
  final String amount;
  final String note;
  final String recipe;
  final bool checked;
  final String category;
  final String unit;
  final double quantity;
  final String store;

  ShoppingItem withChecked(bool value) => ShoppingItem(
    id: id,
    name: name,
    amount: amount,
    note: note,
    recipe: recipe,
    checked: value,
    category: category,
    unit: unit,
    quantity: quantity,
    store: store,
  );

  String get group => category.trim().isEmpty ? '其他' : category.trim();

  String get amountLabel {
    if (quantity > 0) {
      return '${_trimQuantity(quantity)}$unit';
    }
    return [amount, unit].where((e) => e.trim().isNotEmpty).join(' ');
  }

  static String _trimQuantity(double value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'amount': amount,
    'note': note,
    'recipe': recipe,
    'checked': checked,
    'category': category,
    'unit': unit,
    'quantity': quantity,
    'store': store,
  };
}

class ShoppingList {
  ShoppingList({
    this.id = 'main',
    List<ShoppingItem>? items,
    DateTime? updatedAt,
  }) : items = items ?? <ShoppingItem>[],
       updatedAt = updatedAt ?? DateTime.now();

  factory ShoppingList.fromJson(Map<String, dynamic> m) => ShoppingList(
    id: _str(m['id']).isEmpty ? 'main' : _str(m['id']),
    items: [for (final e in _mapList(m['items'])) ShoppingItem.fromJson(e)],
    updatedAt: _date(m['updatedAt']),
  );

  final String id;
  final List<ShoppingItem> items;
  final DateTime updatedAt;

  int get remaining => items.where((item) => !item.checked).length;

  ShoppingList withItems(List<ShoppingItem> next) => ShoppingList(
    id: id,
    items: next,
    updatedAt: DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'items': [for (final item in items) item.toJson()],
    'updatedAt': updatedAt.toIso8601String(),
  };
}

class TrashEntry {
  TrashEntry({
    String? id,
    required this.kind,
    required this.label,
    required this.payload,
    DateTime? deletedAt,
  }) : id = id ?? newId(),
       deletedAt = deletedAt ?? DateTime.now();

  factory TrashEntry.fromJson(Map<String, dynamic> m) => TrashEntry(
    id: _optStr(m['id']),
    kind: _str(m['kind']),
    label: _str(m['label']),
    payload: m['payload'] is Map
        ? Map<String, dynamic>.from(m['payload'] as Map)
        : <String, dynamic>{},
    deletedAt: _date(m['deletedAt']),
  );

  final String id;
  final String kind;
  final String label;
  final Map<String, dynamic> payload;
  final DateTime deletedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'label': label,
    'payload': payload,
    'deletedAt': deletedAt.toIso8601String(),
  };
}

class DiceHistoryEntry {
  DiceHistoryEntry({
    String? id,
    required this.fingerprint,
    required this.mode,
    required this.title,
    this.detail = '',
    this.total = 0,
    this.tagsHit = const <String>[],
    DateTime? createdAt,
  }) : id = id ?? newId(),
       createdAt = createdAt ?? DateTime.now();

  factory DiceHistoryEntry.fromJson(Map<String, dynamic> m) => DiceHistoryEntry(
    id: _optStr(m['id']),
    fingerprint: _str(m['fingerprint']),
    mode: _str(m['mode']),
    title: _str(m['title']),
    detail: _str(m['detail']),
    total: _dbl(m['total']),
    tagsHit: _strList(m['tagsHit']),
    createdAt: _date(m['createdAt']),
  );

  final String id;
  final String fingerprint;
  final String mode;
  final String title;
  final String detail;
  final double total;
  final List<String> tagsHit;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'fingerprint': fingerprint,
    'mode': mode,
    'title': title,
    'detail': detail,
    'total': total,
    'tagsHit': tagsHit,
    'createdAt': createdAt.toIso8601String(),
  };
}

// ---------------------------------------------------------------------------
// 品牌：连锁总部，管共享菜单与默认价
// ---------------------------------------------------------------------------

class BrandDish {
  BrandDish({
    String? id,
    this.name = '',
    this.price = 0,
    this.note = '',
    this.image,
  }) : id = id ?? newId();

  factory BrandDish.fromJson(Map<String, dynamic> m) => BrandDish(
    id: _optStr(m['id']),
    name: _str(m['name']),
    price: _dbl(m['price']),
    note: _str(m['note']),
    image: _optStr(m['image']),
  );

  final String id;
  final String name;
  final double price;
  final String note;
  final String? image;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'price': price,
    'note': note,
    'image': image,
  };
}

class Brand {
  Brand({
    String? id,
    this.name = '',
    this.category = '',
    this.note = '',
    this.cover,
    List<String>? tags,
    List<BrandDish>? dishes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? newId(),
       tags = tags ?? <String>[],
       dishes = dishes ?? <BrandDish>[],
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? createdAt ?? DateTime.now();

  factory Brand.fromJson(Map<String, dynamic> m) {
    final created = _date(m['createdAt']);
    return Brand(
      id: _optStr(m['id']),
      name: _str(m['name']),
      category: _str(m['category']),
      note: _str(m['note']),
      cover: _optStr(m['cover']),
      tags: _strList(m['tags']),
      dishes: [for (final e in _mapList(m['dishes'])) BrandDish.fromJson(e)],
      createdAt: created,
      updatedAt: m['updatedAt'] == null ? created : _date(m['updatedAt']),
    );
  }

  final String id;
  final String name;
  final String category;
  final String note;
  final String? cover;

  /// 品牌标签，旗下门店会一起继承，例如「快餐」「自助餐」。
  final List<String> tags;

  /// 所有门店共享的菜单与默认价格。
  final List<BrandDish> dishes;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'note': note,
    'cover': cover,
    'tags': tags,
    'dishes': [for (final e in dishes) e.toJson()],
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };
}

/// 一家店实际可点的菜：品牌共享菜单（可被本店改价）+ 店铺特有菜品。
class MenuEntry {
  const MenuEntry({
    required this.dishId,
    required this.name,
    required this.price,
    required this.note,
    required this.image,
    required this.fromBrand,
    this.brandPrice,
  });

  final String dishId;
  final String name;
  final double price;
  final String note;
  final String? image;
  final bool fromBrand;

  /// 品牌默认价；店铺特有菜为 null。
  final double? brandPrice;

  bool get overridden =>
      fromBrand && brandPrice != null && (price - brandPrice!).abs() > 0.001;
}

List<MenuEntry> buildMenu(Shop shop, Brand? brand) {
  final entries = <MenuEntry>[];
  if (brand != null) {
    for (final dish in brand.dishes) {
      final override = shop.priceOverrides[dish.id];
      entries.add(
        MenuEntry(
          dishId: dish.id,
          name: dish.name,
          price: override ?? dish.price,
          note: dish.note,
          image: dish.image,
          fromBrand: true,
          brandPrice: dish.price,
        ),
      );
    }
  }
  for (final dish in shop.dishes) {
    entries.add(
      MenuEntry(
        dishId: dish.id,
        name: dish.name,
        price: dish.price,
        note: dish.note,
        image: dish.image,
        fromBrand: false,
      ),
    );
  }
  return entries;
}
