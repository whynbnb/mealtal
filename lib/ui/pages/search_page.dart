import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mealtal/state/app_state.dart';

import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../layout.dart';
import '../widgets/steel_widgets.dart';
import 'brand_detail_page.dart';
import 'meal_edit_page.dart';
import 'recipe_detail_page.dart';
import 'shop_detail_page.dart';
import 'shopping_page.dart';

enum SearchKind { recipe, brand, shop, meal, shopping }

class SearchHit {
  const SearchHit({
    required this.kind,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.score = 0,
  });

  final SearchKind kind;
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final double score;

  SearchHit withScore(double value) => SearchHit(
    kind: kind,
    id: id,
    title: title,
    subtitle: subtitle,
    icon: icon,
    score: value,
  );
}

/// 一次搜遍菜谱、品牌、店铺、用餐和购物清单。
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';
  SearchKind? _kind;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static bool _has(String query, Iterable<String> values) =>
      values.any((value) => value.toLowerCase().contains(query));

  List<SearchHit> _search(AppState app, String query) {
    final hits = <SearchHit>[];
    for (final recipe in app.recipes) {
      if (_has(query, [
        recipe.title,
        recipe.summary,
        ...recipe.tags,
        for (final item in recipe.ingredients) ...[item.name, item.note],
        for (final step in recipe.steps) ...[step.title, step.description],
      ])) {
        hits.add(
          SearchHit(
            kind: SearchKind.recipe,
            id: recipe.id,
            title: recipe.title,
            subtitle: [
              if (recipe.minutes > 0) '${recipe.minutes} 分钟',
              if (recipe.tags.isNotEmpty) '#${recipe.tags.join(' #')}',
            ].join(' · '),
            icon: Icons.menu_book_rounded,
          ),
        );
      }
    }
    for (final brand in app.brands) {
      if (_has(query, [
        brand.name,
        brand.category,
        brand.note,
        ...brand.tags,
        for (final dish in brand.dishes) ...[dish.name, dish.note],
      ])) {
        hits.add(
          SearchHit(
            kind: SearchKind.brand,
            id: brand.id,
            title: brand.name,
            subtitle: [
              if (brand.category.isNotEmpty) brand.category,
              '${app.shopsOfBrand(brand.id).length} 家门店',
            ].join(' · '),
            icon: Icons.business_rounded,
          ),
        );
      }
    }
    for (final shop in app.shops) {
      if (_has(query, [
        shop.name,
        shop.category,
        shop.address,
        shop.note,
        ...app.tagsOfShop(shop),
        for (final dish in shop.dishes) ...[dish.name, dish.note],
      ])) {
        hits.add(
          SearchHit(
            kind: SearchKind.shop,
            id: shop.id,
            title: shop.name,
            subtitle: [
              if (shop.category.isNotEmpty) shop.category,
              shop.channelLabel,
              if (shop.closed) '已歇业',
            ].where((value) => value.isNotEmpty).join(' · '),
            icon: Icons.storefront_rounded,
          ),
        );
      }
    }
    for (final meal in app.meals) {
      if (_has(query, [
        meal.shopName,
        meal.title,
        meal.summary,
        meal.platform,
        meal.note,
        ...meal.tags,
        for (final item in meal.items) item.name,
      ])) {
        hits.add(
          SearchHit(
            kind: SearchKind.meal,
            id: meal.id,
            title: meal.shopName.isEmpty ? meal.summary : meal.shopName,
            subtitle: [
              fmtDate(meal.eatenAt),
              meal.summary,
              fmtMoney(meal.effectiveTotal),
            ].where((value) => value.isNotEmpty).join(' · '),
            icon: Icons.restaurant_menu_rounded,
          ),
        );
      }
    }
    for (final item in app.shoppingList.items) {
      if (_has(query, [item.name, item.amount, item.note, item.recipe])) {
        hits.add(
          SearchHit(
            kind: SearchKind.shopping,
            id: item.id,
            title: item.name,
            subtitle: [
              if (item.amount.isNotEmpty) item.amount,
              if (item.recipe.isNotEmpty) '#${item.recipe}',
              item.checked ? '已买' : '待买',
            ].join(' · '),
            icon: Icons.shopping_basket_outlined,
          ),
        );
      }
    }
    return hits.map((hit) => hit.withScore(_score(query, hit))).toList()
      ..sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        return byScore != 0 ? byScore : a.title.compareTo(b.title);
      });
  }

  static double _score(String query, SearchHit hit) {
    final title = hit.title.toLowerCase();
    final subtitle = hit.subtitle.toLowerCase();
    if (title == query) return 120;
    if (title.startsWith(query)) return 90;
    if (title.contains(query)) return 60;
    if (subtitle.contains(query)) return 30;
    return 10;
  }

  void _open(BuildContext context, SearchHit hit) {
    final app = context.read<AppState>();
    switch (hit.kind) {
      case SearchKind.recipe:
        if (app.recipe(hit.id) == null) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => RecipeDetailPage(recipeId: hit.id),
          ),
        );
      case SearchKind.brand:
        if (app.brand(hit.id) == null) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => BrandDetailPage(brandId: hit.id),
          ),
        );
      case SearchKind.shop:
        if (app.shop(hit.id) == null) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ShopDetailPage(shopId: hit.id),
          ),
        );
      case SearchKind.meal:
        final meal = app.meal(hit.id);
        if (meal == null) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => MealEditPage(meal: meal)),
        );
      case SearchKind.shopping:
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => ShoppingPage()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final query = _query.trim().toLowerCase();
    final hits = query.isEmpty ? const <SearchHit>[] : _search(app, query);
    final visible = _kind == null
        ? hits
        : hits.where((hit) => hit.kind == _kind).toList();
    final groups = <SearchKind, List<SearchHit>>{};
    for (final hit in visible) {
      groups.putIfAbsent(hit.kind, () => <SearchHit>[]).add(hit);
    }
    void openFirst() {
      if (visible.isEmpty) return;
      app.addRecentSearch(_query.trim());
      _open(context, visible.first);
    }

    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: 'SEARCH / 全局搜索',
            title: '找点什么',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          Padding(
            padding: pagePadding(context, top: 16, bottom: 0),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 860),
                child: SteelField(
                  controller: _controller,
                  hint: '搜菜名、材料、品牌、店铺、菜品、用餐或购物项',
                  autofocus: true,
                  onChanged: (value) => setState(() => _query = value),
                  onSubmitted: (_) => openFirst(),
                  suffixIcon: Icon(
                    Icons.search_rounded,
                    size: 16,
                    color: Steel.faint,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: pagePadding(context, top: 10, bottom: 0),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 860),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    SteelChip(
                      label: '全部',
                      dense: true,
                      selected: _kind == null,
                      onTap: () => setState(() => _kind = null),
                    ),
                    for (final kind in SearchKind.values)
                      SteelChip(
                        label: switch (kind) {
                          SearchKind.recipe => '菜谱',
                          SearchKind.brand => '品牌',
                          SearchKind.shop => '店铺',
                          SearchKind.meal => '用餐',
                          SearchKind.shopping => '购物',
                        },
                        dense: true,
                        selected: _kind == kind,
                        onTap: () => setState(() => _kind = kind),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 860),
                child: ListView(
                  padding: pagePadding(context, top: 24, bottom: 56),
                  children: [
                    if (query.isEmpty) ...[
                      EmptyState(
                        icon: Icons.travel_explore_rounded,
                        title: '输入关键词开始搜索',
                        hint: '一个搜索框覆盖菜谱、品牌、店铺、用餐和购物清单。',
                      ),
                      if (app.recentSearches.isNotEmpty) ...[
                        SectionLabel(
                          text: '最近搜索 · RECENT',
                          trailing: SteelButton(
                            label: '清空',
                            kind: SteelButtonKind.ghost,
                            dense: true,
                            onTap: () => app.clearRecentSearches(),
                          ),
                        ),
                        SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final text in app.recentSearches)
                              SteelChip(
                                label: text,
                                dense: true,
                                onTap: () {
                                  _controller.text = text;
                                  setState(() => _query = text);
                                },
                              ),
                          ],
                        ),
                      ],
                    ] else if (visible.isEmpty)
                      EmptyState(
                        icon: Icons.search_off_rounded,
                        title: '没有找到相关记录',
                        hint: '换个关键词试试。',
                      )
                    else
                      for (final entry in groups.entries) ...[
                        SectionLabel(
                          text: switch (entry.key) {
                            SearchKind.recipe => '菜谱 · RECIPES',
                            SearchKind.brand => '品牌 · BRANDS',
                            SearchKind.shop => '店铺 · PLACES',
                            SearchKind.meal => '用餐 · MEALS',
                            SearchKind.shopping => '购物 · SHOPPING',
                          },
                          trailing: AppText(
                            '${entry.value.length} 条',
                            style: T.tiny,
                          ),
                        ),
                        SizedBox(height: 8),
                        SteelPanel(
                          padding: EdgeInsets.all(12),
                          child: Column(
                            children: [
                              for (final hit in entry.value)
                                _HitRow(
                                  hit: hit,
                                  onTap: () => _open(context, hit),
                                ),
                            ],
                          ),
                        ),
                        SizedBox(height: 22),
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

class _HitRow extends StatelessWidget {
  const _HitRow({required this.hit, required this.onTap});

  final SearchHit hit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HoverPanel(
      onTap: onTap,
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Row(
        children: [
          Icon(hit.icon, size: 17, color: Steel.ember),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(hit.title, style: T.bodyStrong),
                if (hit.subtitle.isNotEmpty) ...[
                  SizedBox(height: 3),
                  AppText(
                    hit.subtitle,
                    style: T.tiny,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, size: 16, color: Steel.faint),
        ],
      ),
    );
  }
}
