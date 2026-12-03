import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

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
      if (activeCategory != '全部' && shop.category != activeCategory) {
        return false;
      }
      if (query.isEmpty) return true;
      return shop.name.toLowerCase().contains(query) ||
          shop.address.toLowerCase().contains(query) ||
          shop.note.toLowerCase().contains(query) ||
          shop.dishes.any(
            (dish) => dish.name.toLowerCase().contains(query),
          );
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
                  kicker: 'PLACES / 小店',
                  title: '常去的小店',
                  subtitle:
                      '共 ${app.shopCount} 家 · 收藏 ${app.shops.where((s) => s.favorite).length} 家 · '
                      '地址、招牌菜和照片都存本地',
                  actions: [
                    SteelButton(
                      label: '添加小店',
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
                            hint: '搜索店名 / 地址 / 招牌菜',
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
                            label: '全部',
                            dense: true,
                            selected: activeCategory == '全部',
                            onTap: () =>
                                setState(() => _category = '全部'),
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
                              title: '还没有小店',
                              hint: '把常去的小馆子记下来：地址、电话、招牌菜，最好再来两张照片。',
                              action: SteelButton(
                                label: '添加第一家',
                                icon: Icons.add_rounded,
                                onTap: _openEditor,
                              ),
                            )
                          : const EmptyState(
                              icon: Icons.search_off_rounded,
                              title: '没有匹配的小店',
                              hint: '换个关键词，或者关掉筛选条件。',
                            ),
                    )
                  : SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 330,
                            mainAxisExtent: 210,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                          ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final shop = list[index];
                        return ShopCard(
                          shop: shop,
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
