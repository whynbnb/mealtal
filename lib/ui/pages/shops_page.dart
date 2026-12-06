import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../layout.dart';
import '../widgets/cards.dart';
import '../widgets/steel_widgets.dart';
import 'shop_detail_page.dart';
import 'shop_edit_page.dart';

class ShopsPage extends StatefulWidget {
  ShopsPage({super.key});

  @override
  State<ShopsPage> createState() => _ShopsPageState();
}

class _ShopsPageState extends State<ShopsPage> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  String _category = '全部';
  MealChannel? _channel;
  String? _tag;
  bool _onlyFavorite = false;
  bool _includeClosed = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openEditor() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => ShopEditPage()));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final categories = app.allCategories;
    final activeCategory = categories.contains(_category) ? _category : '全部';
    final activeTag =
        app.allShopTags.any((tag) => tag.toLowerCase() == _tag?.toLowerCase())
        ? _tag
        : null;
    final query = _query.trim().toLowerCase();

    final list = app.shops.where((shop) {
      if (!_includeClosed && shop.closed) return false;
      if (_onlyFavorite && !shop.favorite) return false;
      if (_channel != null && !shop.supports(_channel!)) return false;
      if (activeTag != null &&
          !app
              .tagsOfShop(shop)
              .any((tag) => tag.toLowerCase() == activeTag.toLowerCase())) {
        return false;
      }
      if (activeCategory != '全部' && app.categoryOf(shop) != activeCategory) {
        return false;
      }
      if (query.isEmpty) return true;
      final brand = app.brand(shop.brandId);
      return shop.name.toLowerCase().contains(query) ||
          shop.address.toLowerCase().contains(query) ||
          shop.note.toLowerCase().contains(query) ||
          app.categoryOf(shop).toLowerCase().contains(query) ||
          (brand?.name.toLowerCase().contains(query) ?? false) ||
          app
              .tagsOfShop(shop)
              .any((tag) => tag.toLowerCase().contains(query)) ||
          shop.dishes.any((dish) => dish.name.toLowerCase().contains(query));
    }).toList();

    // 营业中的排前面，歇业的沉底。
    final ordered = [
      ...list.where((shop) => !shop.closed),
      ...list.where((shop) => shop.closed),
    ];

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 1180),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: pagePadding(context, top: 30, bottom: 0),
              sliver: SliverToBoxAdapter(
                child: PageHeader(
                  kicker: 'PLACES / 店铺',
                  title: '常去的小店',
                  subtitle:
                      '共 ${app.shopCount} 家 · 营业 ${app.openShopCount} · '
                      '歇业 ${app.closedShopCount} · 外卖 ${app.deliveryShopCount} · '
                      '堂食 ${app.dineInShopCount}',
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
              padding: pagePadding(context, top: 22, bottom: 0),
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
                          width: isPhoneWidth(context)
                              ? MediaQuery.sizeOf(context).width -
                                    pageGutter(context) * 2
                              : 258,
                          child: SteelField(
                            controller: _search,
                            hint: '搜索店名 / 地址 / 菜品',
                            dense: true,
                            onChanged: (value) =>
                                setState(() => _query = value),
                            suffixIcon: Icon(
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
                          onTap: () =>
                              setState(() => _onlyFavorite = !_onlyFavorite),
                        ),
                        if (app.closedShopCount > 0)
                          SteelChip(
                            label: '含歇业 (${app.closedShopCount})',
                            icon: Icons.do_not_disturb_on_outlined,
                            dense: true,
                            selected: _includeClosed,
                            onTap: () => setState(
                              () => _includeClosed = !_includeClosed,
                            ),
                          ),
                      ],
                    ),
                    if (categories.isNotEmpty) ...[
                      SizedBox(height: 12),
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
                              onTap: () => setState(() => _category = category),
                            ),
                        ],
                      ),
                    ],
                    if (app.allShopTags.isNotEmpty) ...[
                      SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final tag in app.allShopTags)
                            SteelChip(
                              label: '#$tag',
                              dense: true,
                              selected: _tag == tag,
                              onTap: () => setState(
                                () => _tag = _tag == tag ? null : tag,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: pagePadding(context, top: 18, bottom: 52),
              sliver: ordered.isEmpty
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
                          : app.openShopCount == 0 && !_includeClosed
                          ? EmptyState(
                              icon: Icons.do_not_disturb_on_outlined,
                              title: '没有营业中的店铺',
                              hint: '所有店铺都被标记为歇业了。打开「含歇业」可以查看它们和保留的菜单。',
                              action: SteelButton(
                                label: '含歇业 (${app.closedShopCount})',
                                icon: Icons.visibility_outlined,
                                onTap: () =>
                                    setState(() => _includeClosed = true),
                              ),
                            )
                          : EmptyState(
                              icon: Icons.search_off_rounded,
                              title: '没有匹配的店铺',
                              hint: '换个关键词，或者把筛选条件清掉。',
                            ),
                    )
                  : SliverGrid(
                      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 330,
                        mainAxisExtent: 216,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final shop = ordered[index];
                        return ShopCard(
                          shop: shop,
                          brandName: app.brand(shop.brandId)?.name,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ShopDetailPage(shopId: shop.id),
                            ),
                          ),
                        );
                      }, childCount: ordered.length),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
