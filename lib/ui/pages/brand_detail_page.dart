import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../widgets/steel_image.dart';
import '../widgets/steel_widgets.dart';
import 'brand_edit_page.dart';
import 'shop_detail_page.dart';
import 'shop_edit_page.dart';

class BrandDetailPage extends StatelessWidget {
  const BrandDetailPage({super.key, required this.brandId});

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
              Text('这个品牌已经不在了', style: T.h2),
              const SizedBox(height: 16),
              SteelButton(
                label: '返回',
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
      );
    }

    final shops = app.shopsOfBrand(brand.id);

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
                        ? '「${brand.name}」的共享菜单会被移除，无法恢复。'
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
                constraints: const BoxConstraints(maxWidth: 900),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 64),
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        height: 240,
                        width: double.infinity,
                        child: SteelImage(
                          name: brand.cover,
                          icon: Icons.business_rounded,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(brand.name, style: T.h1),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (brand.category.isNotEmpty)
                          TagBadge(text: brand.category),
                        Text(
                          '${shops.length} 家店 · ${brand.dishes.length} 道共享菜',
                          style: T.tiny,
                        ),
                      ],
                    ),
                    if (brand.note.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      SteelPanel(
                        padding: const EdgeInsets.all(14),
                        child: Text(brand.note, style: T.bodyStrong),
                      ),
                    ],
                    const SizedBox(height: 26),
                    SectionLabel(
                      text: '共享菜单 · BRAND MENU',
                      trailing: Text('价格可按店覆盖', style: T.tiny),
                    ),
                    const SizedBox(height: 12),
                    if (brand.dishes.isEmpty)
                      Text('还没有共享菜品。', style: T.small)
                    else
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final dish in brand.dishes)
                            SizedBox(
                              width: 272,
                              child: _BrandDishTile(dish: dish),
                            ),
                        ],
                      ),
                    const SizedBox(height: 30),
                    SectionLabel(
                      text: '旗下店铺 · STORES',
                      trailing: Text('${shops.length} 家', style: T.tiny),
                    ),
                    const SizedBox(height: 12),
                    if (shops.isEmpty)
                      Row(
                        children: [
                          Expanded(
                            child: Text('这个品牌还没有门店。', style: T.small),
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
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _ShopRow(
                            shop: shop,
                            dishCount: app.menuForShop(shop).length,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ShopDetailPage(shopId: shop.id),
                              ),
                            ),
                          ),
                        ),
                    const SizedBox(height: 18),
                    Text(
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
  const _BrandDishTile({required this.dish});

  final BrandDish dish;

  @override
  Widget build(BuildContext context) {
    return SteelPanel(
      padding: const EdgeInsets.all(10),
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
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        dish.name.isEmpty ? '未命名' : dish.name,
                        style: T.bodyStrong,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (dish.price > 0) ...[
                      const SizedBox(width: 8),
                      Text(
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
                  const SizedBox(height: 3),
                  Text(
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

class _ShopRow extends StatelessWidget {
  const _ShopRow({
    required this.shop,
    required this.dishCount,
    required this.onTap,
  });

  final Shop shop;
  final int dishCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HoverPanel(
      onTap: onTap,
      padding: const EdgeInsets.all(10),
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
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        shop.name.isEmpty ? '未命名店铺' : shop.name,
                        style: T.bodyStrong.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    TagBadge(text: shop.channelLabel, color: Steel.dim),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  shop.address.isEmpty
                      ? '$dishCount 道在售'
                      : '$dishCount 道在售 · ${shop.address}',
                  style: T.tiny,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: Steel.faint,
          ),
        ],
      ),
    );
  }
}
