import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../widgets/cards.dart';
import '../widgets/steel_image.dart';
import '../widgets/steel_widgets.dart';
import 'brand_detail_page.dart';
import 'meal_edit_page.dart';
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
              Text('这家店铺已经不在了', style: T.h2),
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

    final meals = app.mealsForShop(shop.id);
    final spend = meals.fold<double>(0, (sum, item) => sum + item.total);
    final brand = app.brand(shop.brandId);
    final menu = app.menuForShop(shop);
    final similar = app.similarShops(shop);
    final brandMenu = menu.where((item) => item.fromBrand).toList();
    final ownMenu = menu.where((item) => !item.fromBrand).toList();
    final frequent = app.favoriteDishesForShop(shop);

    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: 'PLACE / 店铺',
            title: shop.name,
            onBack: () => Navigator.of(context).maybePop(),
            actions: [
              SteelButton(
                label: '记一顿',
                icon: Icons.receipt_long_rounded,
                dense: true,
                onTap: shop.closed
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => MealEditPage(shop: shop),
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
                    title: '删除这家店铺？',
                    message: meals.isEmpty
                        ? '「${shop.name}」的菜单和照片都会被移除，无法恢复。'
                        : '「${shop.name}」的菜单、照片，以及关联的 ${meals.length} 条用餐记录都会被移除，无法恢复。',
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
                    if (shop.closed) ...[
                      SteelPanel(
                        padding: const EdgeInsets.all(14),
                        color: Steel.a(Steel.red, 0.06),
                        borderColor: Steel.a(Steel.red, 0.35),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.do_not_disturb_on_outlined,
                              size: 18,
                              color: Steel.red,
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                '这家店已标记歇业。历史与菜单都保留，但不会再出现在同类推荐里，也不能记新的用餐。',
                                style: T.small,
                              ),
                            ),
                            const SizedBox(width: 12),
                            SteelButton(
                              label: '重新营业',
                              kind: SteelButtonKind.ghost,
                              dense: true,
                              onTap: () async {
                                await app.saveShop(
                                  shop.withState(
                                    closed: false,
                                    updatedAt: DateTime.now(),
                                  ),
                                );
                                if (context.mounted) {
                                  toast(context, '已重新营业');
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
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
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final channel in shop.channels)
                          TagBadge(
                            text: channel.label,
                            color: channel == MealChannel.delivery
                                ? Steel.steel
                                : Steel.gold,
                          ),
                        if (brand != null)
                          MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      BrandDetailPage(brandId: brand.id),
                                ),
                              ),
                              child: TagBadge(
                                text: brand.name,
                                color: Steel.ember,
                              ),
                            ),
                          ),
                        if (shop.category.isNotEmpty)
                          TagBadge(text: shop.category),
                        for (final tag in app.tagsOfShop(shop))
                          if (tag != shop.category && tag != brand?.category)
                            TagBadge(text: '#$tag', color: Steel.ember),
                        Text(
                          '${menu.length} 道在售 · 吃过 ${meals.length} 顿',
                          style: T.tiny,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (shop.price.configured)
                      _InfoRow(
                        icon: Icons.attach_money_rounded,
                        label: '参考价',
                        value: fmtPriceInfo(shop.price),
                      ),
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
                      label: '收录于',
                      value: fmtDate(shop.createdAt),
                    ),
                    if (shop.note.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      SteelPanel(
                        padding: const EdgeInsets.all(14),
                        child: Text(shop.note, style: T.bodyStrong),
                      ),
                    ],
                    if (frequent.isNotEmpty) ...[
                      const SizedBox(height: 28),
                      SectionLabel(
                        text: '你常点的 · FREQUENT',
                        trailing: Text(
                          '来自 ${meals.length} 顿历史',
                          style: T.tiny,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final item in frequent)
                            TagBadge(
                              text: '${item.name} ×${item.count}',
                              color: Steel.gold,
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 30),
                    if (brand != null) ...[
                      SectionLabel(
                        text: '品牌共享菜单 · ${brand.name}',
                        trailing: Text('价格可按店覆盖', style: T.tiny),
                      ),
                      const SizedBox(height: 12),
                      if (brandMenu.isEmpty)
                        Text('品牌还没有共享菜品。', style: T.small)
                      else
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final entry in brandMenu)
                              SizedBox(
                                width: 272,
                                child: _MenuTile(entry: entry),
                              ),
                          ],
                        ),
                      const SizedBox(height: 30),
                    ],
                    SectionLabel(
                      text: brand == null ? '菜单 · MENU' : '本店特色 · ONLY HERE',
                      trailing: Text(shop.channelLabel, style: T.tiny),
                    ),
                    const SizedBox(height: 12),
                    if (ownMenu.isEmpty && brandMenu.isEmpty)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              brand == null
                                  ? '还没有录入菜品。'
                                  : '还没有品牌共享菜单，也没有本店特有菜品。',
                              style: T.small,
                            ),
                          ),
                          SteelButton(
                            label: '去添加菜品',
                            icon: Icons.add_rounded,
                            kind: SteelButtonKind.ghost,
                            dense: true,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ShopEditPage(shop: shop),
                              ),
                            ),
                          ),
                        ],
                      )
                    else if (ownMenu.isEmpty)
                      Text(
                        '本店没有额外菜品，全部来自品牌共享菜单。',
                        style: T.small,
                      )
                    else
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final entry in ownMenu)
                            SizedBox(
                              width: 272,
                              child: _MenuTile(entry: entry),
                            ),
                        ],
                      ),
                    const SizedBox(height: 30),
                    SectionLabel(
                      text: '在这吃过 · MEALS',
                      trailing: meals.isEmpty
                          ? null
                          : Text(
                              '${meals.length} 顿 · ${fmtMoney(spend)}',
                              style: T.tiny,
                            ),
                    ),
                    const SizedBox(height: 12),
                    if (meals.isEmpty)
                      Text('还没有在这家吃过，点右上角「记一顿」。', style: T.small)
                    else
                      for (var i = 0; i < meals.length && i < 8; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: MealTile(
                            meal: meals[i],
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => MealEditPage(meal: meals[i]),
                              ),
                            ),
                          ),
                        ),
                    if (similar.isNotEmpty) ...[
                      const SizedBox(height: 30),
                      SectionLabel(
                        text: '同类店铺 · SAME CATEGORY',
                        trailing: Text(
                          '${app.categoryOf(shop)} · ${similar.length} 家',
                          style: T.tiny,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final item in similar)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ShopRow(
                            shop: item,
                            brandName: app.brand(item.brandId)?.name,
                            dishCount: app.menuForShop(item).length,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    ShopDetailPage(shopId: item.id),
                              ),
                            ),
                          ),
                        ),
                    ],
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

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.entry});

  final MenuEntry entry;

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
                name: entry.image,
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
                        entry.name.isEmpty ? '未命名' : entry.name,
                        style: T.bodyStrong,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (entry.price > 0) ...[
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            fmtMoney(entry.price),
                            style: T.small.copyWith(
                              color: entry.overridden
                                  ? Steel.ember
                                  : Steel.steel,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (entry.overridden)
                            Text(
                              '本店价',
                              style: T.tiny.copyWith(
                                color: Steel.a(Steel.ember, 0.8),
                                fontSize: 9.5,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
                if (entry.note.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    entry.note,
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
