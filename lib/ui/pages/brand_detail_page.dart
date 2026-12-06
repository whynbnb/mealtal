import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../layout.dart';
import '../widgets/cards.dart';
import '../widgets/steel_image.dart';
import '../widgets/steel_widgets.dart';
import 'brand_edit_page.dart';
import 'shop_detail_page.dart';
import 'shop_edit_page.dart';

class BrandDetailPage extends StatelessWidget {
  BrandDetailPage({super.key, required this.brandId});

  final String brandId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final brand = app.brand(brandId);

    if (brand == null) {
      return Scaffold(
        backgroundColor: Steel.bg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppText('这个品牌已经不在了', style: T.h2),
              SizedBox(height: 16),
              SteelButton(
                label: '返回',
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
      );
    }

    final allShops = app.shopsOfBrand(brand.id);
    final shops = [
      ...allShops.where((item) => !item.closed),
      ...allShops.where((item) => item.closed),
    ];

    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: 'BRAND / 品牌',
            title: brand.name,
            onBack: () => Navigator.of(context).maybePop(),
            actions: [
              SteelButton(
                label: '添加店铺',
                icon: Icons.add_business_rounded,
                dense: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ShopEditPage(brand: brand),
                  ),
                ),
              ),
              SteelButton(
                label: '编辑',
                icon: Icons.edit_rounded,
                kind: SteelButtonKind.ghost,
                dense: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BrandEditPage(brand: brand),
                  ),
                ),
              ),
              SteelButton(
                label: '删除',
                icon: Icons.delete_outline_rounded,
                kind: SteelButtonKind.danger,
                dense: true,
                onTap: () async {
                  final ok = await confirmAction(
                    context,
                    title: '删除这个品牌？',
                    message: shops.isEmpty
                        ? '「${brand.name}」的共享菜单会被移除，会先放进回收站，可从设置里的回收站恢复。'
                        : '「${brand.name}」的共享菜单会被移除。旗下 ${shops.length} 家店铺会变成独立店铺，'
                              '共享菜单会按各店当前价格复制成自己的菜单，店铺特有菜品保留。',
                    confirmLabel: '删除品牌',
                    danger: true,
                  );
                  if (!ok || !context.mounted) return;
                  await app.deleteBrand(brand.id);
                  if (context.mounted) Navigator.of(context).maybePop();
                },
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 900),
                child: ListView(
                  padding: pagePadding(context, top: 22, bottom: 64),
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        height: isPhoneWidth(context) ? 180 : 240,
                        width: double.infinity,
                        child: SteelImage(
                          name: brand.cover,
                          icon: Icons.business_rounded,
                        ),
                      ),
                    ),
                    SizedBox(height: 22),
                    AppText(brand.name, style: T.h1),
                    SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (brand.category.isNotEmpty)
                          TagBadge(text: brand.category),
                        for (final tag in brand.tags)
                          if (tag != brand.category)
                            TagBadge(text: '#$tag', color: Steel.ember),
                        AppText(
                          '${shops.length} 家店 · ${brand.dishes.length} 道共享菜',
                          style: T.tiny,
                        ),
                      ],
                    ),
                    if (brand.note.isNotEmpty) ...[
                      SizedBox(height: 16),
                      SteelPanel(
                        padding: EdgeInsets.all(14),
                        child: AppText(brand.note, style: T.bodyStrong),
                      ),
                    ],
                    SizedBox(height: 26),
                    SectionLabel(
                      text: '共享菜单 · BRAND MENU',
                      trailing: AppText('价格可按店覆盖', style: T.tiny),
                    ),
                    SizedBox(height: 12),
                    if (brand.dishes.isEmpty)
                      AppText('还没有共享菜品。', style: T.small)
                    else
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final tileWidth =
                              constraints.maxWidth < phoneBreakpoint
                              ? constraints.maxWidth
                              : 272.0;
                          return Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (final dish in brand.dishes)
                                SizedBox(
                                  width: tileWidth,
                                  child: _BrandDishTile(dish: dish),
                                ),
                            ],
                          );
                        },
                      ),
                    SizedBox(height: 30),
                    SectionLabel(
                      text: '旗下店铺 · STORES',
                      trailing: AppText('${shops.length} 家', style: T.tiny),
                    ),
                    SizedBox(height: 12),
                    if (shops.isEmpty)
                      Row(
                        children: [
                          Expanded(
                            child: AppText('这个品牌还没有门店。', style: T.small),
                          ),
                          SteelButton(
                            label: '添加店铺',
                            icon: Icons.add_rounded,
                            kind: SteelButtonKind.ghost,
                            dense: true,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ShopEditPage(brand: brand),
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      for (final shop in shops)
                        Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: ShopRow(
                            shop: shop,
                            dishCount: app.menuForShop(shop).length,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ShopDetailPage(shopId: shop.id),
                              ),
                            ),
                          ),
                        ),
                    SizedBox(height: 18),
                    AppText(
                      '创建于 ${fmtDate(brand.createdAt)} · 更新于 ${fmtRelative(brand.updatedAt)}',
                      style: T.tiny,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandDishTile extends StatelessWidget {
  _BrandDishTile({required this.dish});

  final BrandDish dish;

  @override
  Widget build(BuildContext context) {
    return SteelPanel(
      padding: EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 52,
            height: 52,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SteelImage(
                name: dish.image,
                icon: Icons.ramen_dining_rounded,
              ),
            ),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppText(
                        dish.name.isEmpty ? '未命名' : dish.name,
                        style: T.bodyStrong,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (dish.price > 0) ...[
                      SizedBox(width: 8),
                      AppText(
                        fmtMoney(dish.price),
                        style: T.small.copyWith(
                          color: Steel.steel,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
                if (dish.note.isNotEmpty) ...[
                  SizedBox(height: 3),
                  AppText(
                    dish.note,
                    style: T.tiny,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
