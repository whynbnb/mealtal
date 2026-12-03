import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../widgets/steel_image.dart';
import '../widgets/steel_widgets.dart';
import 'shop_edit_page.dart';

class ShopDetailPage extends StatelessWidget {
  const ShopDetailPage({super.key, required this.shopId});

  final String shopId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final shop = app.shop(shopId);

    if (shop == null) {
      return Scaffold(
        backgroundColor: Steel.bg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('这家小店已经不在了', style: T.h2),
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

    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: 'PLACE / 小店',
            title: shop.name,
            onBack: () => Navigator.of(context).maybePop(),
            actions: [
              SteelButton(
                label: '编辑',
                icon: Icons.edit_rounded,
                kind: SteelButtonKind.ghost,
                dense: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ShopEditPage(shop: shop),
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
                    title: '删除这家小店？',
                    message: '「${shop.name}」的地址、招牌菜和照片都会被移除，无法恢复。',
                    confirmLabel: '删除',
                    danger: true,
                  );
                  if (!ok || !context.mounted) return;
                  await app.deleteShop(shop.id);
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
                        height: 300,
                        width: double.infinity,
                        child: SteelImage(
                          name: shop.cover,
                          icon: Icons.storefront_rounded,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Text(shop.name, style: T.h1)),
                        if (shop.favorite) ...[
                          const SizedBox(width: 10),
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Icon(
                              Icons.favorite_rounded,
                              size: 18,
                              color: Steel.ember,
                            ),
                          ),
                        ],
                        if (shop.rating > 0) ...[
                          const SizedBox(width: 12),
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: RatingStars(value: shop.rating, size: 17),
                          ),
                        ],
                      ],
                    ),
                    if (shop.category.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [TagBadge(text: shop.category)],
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (shop.address.isNotEmpty)
                      _InfoRow(
                        icon: Icons.location_on_outlined,
                        label: '地址',
                        value: shop.address,
                      ),
                    if (shop.phone.isNotEmpty)
                      _InfoRow(
                        icon: Icons.phone_outlined,
                        label: '电话',
                        value: shop.phone,
                      ),
                    _InfoRow(
                      icon: Icons.event_outlined,
                      label: '收藏于',
                      value: fmtDate(shop.createdAt),
                    ),
                    if (shop.note.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      SteelPanel(
                        padding: const EdgeInsets.all(14),
                        child: Text(shop.note, style: T.bodyStrong),
                      ),
                    ],
                    const SizedBox(height: 30),
                    SectionLabel(text: '招牌菜 · DISHES'),
                    const SizedBox(height: 12),
                    if (shop.dishes.isEmpty)
                      Text('还没有记录招牌菜。', style: T.small)
                    else
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final dish in shop.dishes)
                            SizedBox(
                              width: 272,
                              child: _DishTile(dish: dish),
                            ),
                        ],
                      ),
                    if (shop.images.length > 1) ...[
                      const SizedBox(height: 30),
                      SectionLabel(text: '照片 · PHOTOS'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final image in shop.images)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: SizedBox(
                                width: 148,
                                height: 110,
                                child: SteelImage(name: image),
                              ),
                            ),
                        ],
                      ),
                    ],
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: Steel.faint),
          const SizedBox(width: 8),
          SizedBox(
            width: 48,
            child: Text(label, style: T.tiny.copyWith(height: 1.7)),
          ),
          Expanded(
            child: Text(
              value,
              style: T.bodyStrong.copyWith(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _DishTile extends StatelessWidget {
  const _DishTile({required this.dish});

  final ShopDish dish;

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
