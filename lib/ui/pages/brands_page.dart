import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../layout.dart';
import '../widgets/cards.dart';
import '../widgets/steel_widgets.dart';
import 'brand_detail_page.dart';
import 'brand_edit_page.dart';

class BrandsPage extends StatefulWidget {
  BrandsPage({super.key});

  @override
  State<BrandsPage> createState() => _BrandsPageState();
}

class _BrandsPageState extends State<BrandsPage> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openEditor() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => BrandEditPage()));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final query = _query.trim().toLowerCase();
    final list = app.brands.where((brand) {
      if (query.isEmpty) return true;
      return brand.name.toLowerCase().contains(query) ||
          brand.category.toLowerCase().contains(query) ||
          brand.note.toLowerCase().contains(query) ||
          brand.tags.any((tag) => tag.toLowerCase().contains(query)) ||
          brand.dishes.any((dish) => dish.name.toLowerCase().contains(query));
    }).toList();
    final covered = app.shops.where((shop) => shop.hasBrand).length;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 1180),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: pagePadding(context, top: 30, bottom: 0),
              sliver: SliverToBoxAdapter(
                child: PageHeader(
                  kicker: 'BRANDS / 品牌',
                  title: '连锁品牌',
                  subtitle:
                      '共 ${app.brands.length} 个品牌 · 覆盖 $covered 家店铺 · '
                      '共享一份菜单，各店只覆盖差异价格',
                  actions: [
                    SteelButton(
                      label: '添加品牌',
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
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: isPhoneWidth(context)
                        ? MediaQuery.sizeOf(context).width -
                              pageGutter(context) * 2
                        : 300,
                    child: SteelField(
                      controller: _search,
                      hint: '搜索品牌 / 菜品',
                      dense: true,
                      onChanged: (value) => setState(() => _query = value),
                      suffixIcon: Icon(
                        Icons.search_rounded,
                        size: 16,
                        color: Steel.faint,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: pagePadding(context, top: 18, bottom: 52),
              sliver: list.isEmpty
                  ? SliverToBoxAdapter(
                      child: app.brands.isEmpty
                          ? EmptyState(
                              icon: Icons.business_rounded,
                              title: '还没有品牌',
                              hint:
                                  '连锁品牌可以统一维护共享菜单和默认价，'
                                  '各门店只覆盖自己不同的价格或加几道特有菜。',
                              action: SteelButton(
                                label: '创建第一个品牌',
                                icon: Icons.add_rounded,
                                onTap: _openEditor,
                              ),
                            )
                          : EmptyState(
                              icon: Icons.search_off_rounded,
                              title: '没有匹配的品牌',
                              hint: '换个关键词试试。',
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
                        final brand = list[index];
                        return BrandCard(
                          brand: brand,
                          shopCount: app.shopsOfBrand(brand.id).length,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  BrandDetailPage(brandId: brand.id),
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
