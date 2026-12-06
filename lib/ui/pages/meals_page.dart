import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../layout.dart';
import '../widgets/cards.dart';
import '../widgets/steel_widgets.dart';
import 'meal_edit_page.dart';

class MealsPage extends StatefulWidget {
  MealsPage({super.key});

  @override
  State<MealsPage> createState() => _MealsPageState();
}

class _MealsPageState extends State<MealsPage> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  MealChannel? _channel;
  String _tag = '全部';
  bool _onlyFavorite = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openEditor([Meal? meal]) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => MealEditPage(meal: meal)));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final query = _query.trim().toLowerCase();
    final tags = app.allMealTags;
    final activeTag = tags.contains(_tag) ? _tag : '全部';

    final list = app.meals.where((item) {
      if (_onlyFavorite && !item.favorite) return false;
      if (_channel != null && item.channel != _channel) return false;
      if (activeTag != '全部' &&
          !item.tags.any(
            (tag) => tag.toLowerCase() == activeTag.toLowerCase(),
          )) {
        return false;
      }
      if (query.isEmpty) return true;
      return item.shopName.toLowerCase().contains(query) ||
          item.summary.toLowerCase().contains(query) ||
          item.platform.toLowerCase().contains(query) ||
          item.note.toLowerCase().contains(query) ||
          item.tags.any((tag) => tag.toLowerCase().contains(query));
    }).toList();

    final groups = <String, List<Meal>>{};
    for (final item in list) {
      groups.putIfAbsent(fmtMonth(item.eatenAt), () => <Meal>[]).add(item);
    }

    final slivers = <Widget>[
      SliverPadding(
        padding: pagePadding(context, top: 30, bottom: 0),
        sliver: SliverToBoxAdapter(
          child: PageHeader(
            kicker: 'MEALS / 用餐',
            title: '用餐记录',
            subtitle:
                '共 ${app.mealCount} 顿 · 累计 ${fmtMoney(app.mealSpend)} · '
                '本月 ${fmtMoney(app.mealSpendThisMonth)}',
            actions: [
              SteelButton(
                label: '记一顿',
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
          child: LayoutBuilder(
            builder: (context, constraints) {
              final searchWidth = constraints.maxWidth < phoneBreakpoint
                  ? constraints.maxWidth
                  : 258.0;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: searchWidth,
                    child: SteelField(
                      controller: _search,
                      hint: '搜索店名 / 菜品 / 平台',
                      dense: true,
                      onChanged: (value) => setState(() => _query = value),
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
                    onTap: () => setState(() => _onlyFavorite = !_onlyFavorite),
                  ),
                  SteelChip(
                    label:
                        '平均评分 ${app.averageMealRating == 0 ? '—' : app.averageMealRating.toStringAsFixed(1)}',
                    dense: true,
                  ),
                  if (tags.isNotEmpty) ...[
                    SizedBox(width: 8),
                    for (final tag in tags)
                      SteelChip(
                        label: '#$tag',
                        dense: true,
                        selected: activeTag == tag,
                        onTap: () =>
                            setState(() => _tag = _tag == tag ? '全部' : tag),
                      ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    ];

    if (list.isEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: app.meals.isEmpty
              ? EmptyState(
                  icon: Icons.restaurant_menu_rounded,
                  title: '还没有用餐记录',
                  hint: '选一家店，挑几道菜凑成一顿，金额会自动算好。外卖和堂食都能记在同一本账里。',
                  action: SteelButton(
                    label: '记第一顿',
                    icon: Icons.add_rounded,
                    onTap: _openEditor,
                  ),
                )
              : EmptyState(
                  icon: Icons.search_off_rounded,
                  title: '没有匹配的记录',
                  hint: '换个关键词，或者把筛选条件清掉。',
                ),
        ),
      );
    } else {
      for (final entry in groups.entries) {
        final total = entry.value.fold<double>(
          0,
          (sum, item) => sum + item.effectiveTotal,
        );
        slivers.add(
          SliverPadding(
            padding: pagePadding(context, top: 26, bottom: 0),
            sliver: SliverToBoxAdapter(
              child: SectionLabel(
                text: entry.key,
                trailing: AppText(
                  '${entry.value.length} 顿 · ${fmtMoney(total)}',
                  style: T.tiny,
                ),
              ),
            ),
          ),
        );
        slivers.add(
          SliverPadding(
            padding: pagePadding(context, top: 10, bottom: 0),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final item = entry.value[index];
                return Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: MealTile(meal: item, onTap: () => _openEditor(item)),
                );
              }, childCount: entry.value.length),
            ),
          ),
        );
      }
      slivers.add(SliverToBoxAdapter(child: SizedBox(height: 46)));
    }

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 1180),
        child: CustomScrollView(slivers: slivers),
      ),
    );
  }
}
