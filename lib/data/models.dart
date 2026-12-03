import 'dart:math';

final Random _rnd = Random();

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

List<String> _strList(Object? v) {
  if (v is List) {
    return [
      for (final e in v)
        if (_str(e).trim().isNotEmpty) _str(e).trim(),
    ];
  }
  return <String>[];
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
    List<String>? tags,
    List<Ingredient>? ingredients,
    List<RecipeStep>? steps,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? newId(),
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
    'tags': tags,
    'ingredients': [for (final e in ingredients) e.toJson()],
    'steps': [for (final e in steps) e.toJson()],
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };
}

// ---------------------------------------------------------------------------
// 外卖
// ---------------------------------------------------------------------------

class Takeout {
  Takeout({
    String? id,
    this.shopName = '',
    this.platform = '',
    this.dishes = '',
    this.price = 0,
    this.rating = 0,
    DateTime? orderedAt,
    this.note = '',
    this.image,
    this.favorite = false,
  }) : id = id ?? newId(),
       orderedAt = orderedAt ?? DateTime.now();

  factory Takeout.fromJson(Map<String, dynamic> m) => Takeout(
    id: _optStr(m['id']),
    shopName: _str(m['shopName']),
    platform: _str(m['platform']),
    dishes: _str(m['dishes']),
    price: _dbl(m['price']),
    rating: _dbl(m['rating']),
    orderedAt: _date(m['orderedAt']),
    note: _str(m['note']),
    image: _optStr(m['image']),
    favorite: m['favorite'] == true,
  );

  final String id;
  final String shopName;
  final String platform;
  final String dishes;
  final double price;
  final double rating;
  final DateTime orderedAt;
  final String note;
  final String? image;
  final bool favorite;

  Takeout withFavorite(bool value) => Takeout(
    id: id,
    shopName: shopName,
    platform: platform,
    dishes: dishes,
    price: price,
    rating: rating,
    orderedAt: orderedAt,
    note: note,
    image: image,
    favorite: value,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'shopName': shopName,
    'platform': platform,
    'dishes': dishes,
    'price': price,
    'rating': rating,
    'orderedAt': orderedAt.toIso8601String(),
    'note': note,
    'image': image,
    'favorite': favorite,
  };
}

// ---------------------------------------------------------------------------
// 小店 · 招牌菜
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

// ---------------------------------------------------------------------------
// 小店
// ---------------------------------------------------------------------------

class Shop {
  Shop({
    String? id,
    this.name = '',
    this.category = '',
    this.address = '',
    this.phone = '',
    this.rating = 0,
    this.note = '',
    List<String>? images,
    List<ShopDish>? dishes,
    this.favorite = false,
    DateTime? createdAt,
  }) : id = id ?? newId(),
       images = images ?? <String>[],
       dishes = dishes ?? <ShopDish>[],
       createdAt = createdAt ?? DateTime.now();

  factory Shop.fromJson(Map<String, dynamic> m) => Shop(
    id: _optStr(m['id']),
    name: _str(m['name']),
    category: _str(m['category']),
    address: _str(m['address']),
    phone: _str(m['phone']),
    rating: _dbl(m['rating']),
    note: _str(m['note']),
    images: _strList(m['images']),
    dishes: [for (final e in _mapList(m['dishes'])) ShopDish.fromJson(e)],
    favorite: m['favorite'] == true,
    createdAt: _date(m['createdAt']),
  );

  final String id;
  final String name;
  final String category;
  final String address;
  final String phone;
  final double rating;
  final String note;
  final List<String> images;
  final List<ShopDish> dishes;
  final bool favorite;
  final DateTime createdAt;

  String? get cover => images.isEmpty ? null : images.first;

  Shop withFavorite(bool value) => Shop(
    id: id,
    name: name,
    category: category,
    address: address,
    phone: phone,
    rating: rating,
    note: note,
    images: images,
    dishes: dishes,
    favorite: value,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'address': address,
    'phone': phone,
    'rating': rating,
    'note': note,
    'images': images,
    'dishes': [for (final e in dishes) e.toJson()],
    'favorite': favorite,
    'createdAt': createdAt.toIso8601String(),
  };
}
