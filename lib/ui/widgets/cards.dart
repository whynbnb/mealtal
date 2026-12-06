import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import 'steel_image.dart';
import 'steel_widgets.dart';

class RecipeCard extends StatelessWidget {
  const RecipeCard({
    super.key,
    required this.recipe,
    this.onTap,
    this.imageHeight = 138,
  });

  final Recipe recipe;
  final VoidCallback? onTap;
  final double imageHeight;

  @override
  Widget build(BuildContext context) {
    final meta = recipe.summary.isNotEmpty
        ? recipe.summary
        : '${recipe.ingredients.length} 种材料 · ${recipe.steps.length} 个步骤';
    return HoverPanel(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: imageHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(5),
              ),
              child: SteelImage(
                name: recipe.cover,
                icon: Icons.local_dining_rounded,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(12, 10, 12, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    recipe.title,
                    style: T.h3,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 4),
                  AppText(
                    meta,
                    style: T.tiny,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Spacer(),
                  Row(
                    children: [
                      if (recipe.minutes > 0) ...[
                        Icon(
                          Icons.timer_outlined,
                          size: 12,
                          color: Steel.faint,
                        ),
                        SizedBox(width: 3),
                        AppText('${recipe.minutes} 分钟', style: T.tiny),
                        SizedBox(width: 8),
                      ],
                      Expanded(
                        child: AppText(
                          recipe.tags.take(2).join(' · '),
                          style: T.tiny.copyWith(
                            color: Steel.a(Steel.steel, 0.8),
                          ),
                          maxLines: 1,
                          textAlign: TextAlign.right,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (recipe.rating > 0) ...[
                        SizedBox(width: 6),
                        Icon(
                          Icons.star_rounded,
                          size: 12,
                          color: Steel.gold,
                        ),
                        SizedBox(width: 2),
                        AppText(recipe.rating.toStringAsFixed(1), style: T.tiny),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ShopCard extends StatelessWidget {
  const ShopCard({
    super.key,
    required this.shop,
    this.brandName,
    this.onTap,
  });

  final Shop shop;
  final String? brandName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return HoverPanel(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 112,
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(5),
              ),
              child: SteelImage(
                name: shop.cover,
                icon: Icons.storefront_rounded,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (shop.favorite) ...[
                        Icon(
                          Icons.favorite_rounded,
                          size: 12,
                          color: Steel.ember,
                        ),
                        SizedBox(width: 4),
                      ],
                      Expanded(
                        child: AppText(
                          shop.name.isEmpty ? '未命名小店' : shop.name,
                          style: T.h3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 5),
                  Row(
                    children: [
                      if (shop.closed)
                        Padding(
                          padding: EdgeInsets.only(right: 5),
                          child: TagBadge(text: '已歇业', color: Steel.red),
                        ),
                      for (final channel in shop.channels)
                        Padding(
                          padding: EdgeInsets.only(right: 5),
                          child: TagBadge(
                            text: channel.label,
                            color: channel == MealChannel.delivery
                                ? Steel.steel
                                : Steel.gold,
                          ),
                        ),
                      if (brandName != null && brandName!.isNotEmpty)
                        Flexible(
                          child: TagBadge(
                            text: brandName!,
                            color: Steel.ember,
                          ),
                        )
                      else if (shop.category.isNotEmpty)
                        Flexible(
                          child: TagBadge(
                            text: shop.category,
                            color: Steel.dim,
                          ),
                        ),
                    ],
                  ),
                  Spacer(),
                  Row(
                    children: [
                      RatingStars(value: shop.rating, size: 12),
                      Spacer(),
                      AppText('${shop.dishes.length} 道菜', style: T.tiny),
                    ],
                  ),
                  SizedBox(height: 4),
                  AppText(
                    shop.address.isEmpty ? '未记录地址' : shop.address,
                    style: T.tiny,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MealTile extends StatelessWidget {
  MealTile({super.key, required this.meal, this.onTap});

  final Meal meal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final channelColor = meal.channel == MealChannel.delivery
        ? Steel.steel
        : Steel.gold;
    return HoverPanel(
      onTap: onTap,
      padding: EdgeInsets.all(10),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            height: 52,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SteelImage(
                name: meal.image,
                icon: Icons.restaurant_rounded,
              ),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (meal.favorite) ...[
                      Icon(
                        Icons.favorite_rounded,
                        size: 12,
                        color: Steel.ember,
                      ),
                      SizedBox(width: 4),
                    ],
                    Flexible(
                      flex: 3,
                      child: AppText(
                        meal.shopName.isEmpty ? '未命名小店' : meal.shopName,
                        style: T.h3,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      flex: 2,
                      child: TagBadge(
                        text: meal.channel.label,
                        color: channelColor,
                      ),
                    ),
                    if (meal.channel == MealChannel.delivery &&
                        meal.platform.isNotEmpty) ...[
                      SizedBox(width: 5),
                      Flexible(
                        flex: 2,
                        child: TagBadge(text: meal.platform),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 3),
                AppText(
                  meal.summary.isEmpty ? '未记录菜品' : meal.summary,
                  style: T.tiny,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (meal.discount > 0 || meal.people > 1) ...[
                  SizedBox(height: 3),
                  AppText(
                    [
                      if (meal.discount > 0) '优惠 ${fmtMoney(meal.discount)}',
                      if (meal.people > 1)
                        '${meal.people} 人 · 人均 ${fmtMoney(meal.perPerson)}',
                    ].join(' · '),
                    style: T.tiny.copyWith(color: Steel.steel),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (meal.tags.isNotEmpty) ...[
                  SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final tag in meal.tags.take(3))
                        TagBadge(text: tag),
                    ],
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppText(
                fmtMoney(meal.effectiveTotal),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Steel.text,
                ),
              ),
              SizedBox(height: 4),
              AppText(fmtDate(meal.eatenAt), style: T.tiny),
            ],
          ),
        ],
      ),
    );
  }
}

class BrandCard extends StatelessWidget {
  const BrandCard({
    super.key,
    required this.brand,
    this.shopCount = 0,
    this.onTap,
  });

  final Brand brand;
  final int shopCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return HoverPanel(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 112,
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(5),
              ),
              child: SteelImage(
                name: brand.cover,
                icon: Icons.business_rounded,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AppText(
                          brand.name.isEmpty ? '未命名品牌' : brand.name,
                          style: T.h3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (brand.category.isNotEmpty)
                        TagBadge(text: brand.category, color: Steel.dim),
                    ],
                  ),
                  SizedBox(height: 5),
                  AppText(
                    '$shopCount 家店 · ${brand.dishes.length} 道共享菜',
                    style: T.tiny,
                  ),
                  Spacer(),
                  AppText(
                    brand.note.isEmpty ? '共享菜单，价格可按店单独覆盖' : brand.note,
                    style: T.tiny,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}


/// 店铺列表里的一行，品牌详情、同类店铺共用。
class ShopRow extends StatelessWidget {
  const ShopRow({
    super.key,
    required this.shop,
    this.brandName,
    this.dishCount = 0,
    this.onTap,
  });

  final Shop shop;
  final String? brandName;
  final int dishCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bits = <String>[
      if (brandName != null && brandName!.isNotEmpty) brandName!,
      '$dishCount 道在售',
      if (shop.address.isNotEmpty) shop.address,
    ];
    return HoverPanel(
      onTap: onTap,
      padding: EdgeInsets.all(10),
      child: Row(
        children: [
          SizedBox(
            width: 46,
            height: 46,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SteelImage(
                name: shop.cover,
                icon: Icons.storefront_rounded,
              ),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: AppText(
                        shop.name.isEmpty ? '未命名店铺' : shop.name,
                        style: T.bodyStrong.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (shop.closed) ...[
                      SizedBox(width: 6),
                      TagBadge(text: '已歇业', color: Steel.red),
                    ],
                    SizedBox(width: 8),
                    TagBadge(text: shop.channelLabel, color: Steel.dim),
                    if (shop.rating > 0) ...[
                      SizedBox(width: 6),
                      Icon(
                        Icons.star_rounded,
                        size: 11,
                        color: Steel.gold,
                      ),
                      SizedBox(width: 2),
                      AppText(
                        shop.rating.toStringAsFixed(1),
                        style: T.tiny,
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 3),
                AppText(
                  bits.join(' · '),
                  style: T.tiny,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          SizedBox(width: 8),
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: Steel.faint,
          ),
        ],
      ),
    );
  }
}
