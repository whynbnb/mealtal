import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../widgets/cards.dart';
import '../widgets/steel_widgets.dart';
import 'shop_detail_page.dart';
import 'shop_edit_page.dart';

class ShopsPage extends StatefulWidget {
  const ShopsPage({super.key});

  @override
  State<ShopsPage> createState() => _ShopsPageState();
}

class _ShopsPageState extends State<ShopsPage> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  String _category = '全部';
  MealChannel? _channel;
  bool _onlyFavorite = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openEditor() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ShopEditPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final categories = app.allCategories;
    final activeCategory = categories.contains(_category) ? _category : '全部';
    final query = _query.trim().toLowerCase();

    final list = app.shops.where((shop) {
      if (_onlyFavorite && !shop.favorite) return false;
      if (_channel != null && !shop.supports(_channel!)) return false;
      if (activeCategory != '全部' && shop.category != activeCategory) {
        return false;
      }
      if (query.isEmpty) return true;
      return shop.name.toLowerCase().contains(query) ||
          shop.address.toLowerCase().contains(query) ||
          shop.note.toLowerCase().contains(query) ||
          shop.dishes.any((dish) => dish.name.toLowerCase().contains(query));
    }).toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 30, 24, 0),
              sliver: SliverToBoxAdapter(
                child: PageHeader(
                  kicker: 'PLACES / 店铺',
                  title: '常去的小店',
                  subtitle:
                      '共 ${app.shopCount} 家 · 外卖 ${app.deliveryShopCount} 家 · '
                      '堂食 ${app.dineInShopCount} 家 · 菜单与用餐记录共用同一份店铺数据',
                  actions: [
                    SteelButton(
                      label: '添加店铺',
                      icon: Icons.add_rounded,
                      onTap: _openEditor,
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 258,
                          child: SteelField(
                            controller: _search,
                            hint: '搜索店名 / 地址 / 菜品',
                            dense: true,
                            onChanged: (value) =>
                                setState(() => _query = value),
                            suffixIcon: const Icon(
                              Icons.search_rounded,
                              size: 16,
                              color: Steel.faint,
                            ),
                          ),
                        ),
                        SteelChip(
                          label: '全部',
                          dense: true,
                          selected: _channel == null,
                          onTap: () => setState(() => _channel = null),
                        ),
                        SteelChip(
                          label: '外卖',
                          icon: Icons.delivery_dining_rounded,
                          dense: true,
                          selected: _channel == MealChannel.delivery,
                          onTap: () => setState(
                            () => _channel = _channel == MealChannel.delivery
                                ? null
                                : MealChannel.delivery,
                          ),
                        ),
                        SteelChip(
                          label: '堂食',
                          icon: Icons.table_restaurant_rounded,
                          dense: true,
                          selected: _channel == MealChannel.dineIn,
                          onTap: () => setState(
                            () => _channel = _channel == MealChannel.dineIn
                                ? null
                                : MealChannel.dineIn,
                          ),
                        ),
                        SteelChip(
                          label: '只看收藏',
                          icon: Icons.favorite_rounded,
                          dense: true,
                          selected: _onlyFavorite,
                          onTap: () => setState(
                            () => _onlyFavorite = !_onlyFavorite,
                          ),
                        ),
                      ],
                    ),
                    if (categories.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          SteelChip(
                            label: '全部分类',
                            dense: true,
                            selected: activeCategory == '全部',
                            onTap: () => setState(() => _category = '全部'),
                          ),
                          for (final category in categories)
                            SteelChip(
                              label: category,
                              dense: true,
                              selected: activeCategory == category,
                              onTap: () =>
                                  setState(() => _category = category),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 52),
              sliver: list.isEmpty
                  ? SliverToBoxAdapter(
                      child: app.shops.isEmpty
                          ? EmptyState(
                              icon: Icons.storefront_rounded,
                              title: '还没有店铺',
                              hint: '把常去的小馆子记下来：地址、电话、菜单，还能标好是外卖、堂食还是都做。',
                              action: SteelButton(
                                label: '添加第一家',
                                icon: Icons.add_rounded,
                                onTap: _openEditor,
                              ),
                            )
                          : const EmptyState(
                              icon: Icons.search_off_rounded,
                              title: '没有匹配的店铺',
                              hint: '换个关键词，或者把筛选条件清掉。',
                            ),
                    )
                  : SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 330,
                            mainAxisExtent: 216,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                          ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final shop = list[index];
                        return ShopCard(
                          shop: shop,
                          brandName: app.brand(shop.brandId)?.name,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ShopDetailPage(shopId: shop.id),
                            ),
                          ),
                        );
                      }, childCount: list.length),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
