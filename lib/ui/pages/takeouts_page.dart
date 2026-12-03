import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../widgets/cards.dart';
import '../widgets/steel_widgets.dart';
import 'takeout_edit_page.dart';

class TakeoutsPage extends StatefulWidget {
  const TakeoutsPage({super.key});

  @override
  State<TakeoutsPage> createState() => _TakeoutsPageState();
}

class _TakeoutsPageState extends State<TakeoutsPage> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  bool _onlyFavorite = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openEditor([Takeout? takeout]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TakeoutEditPage(takeout: takeout),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final query = _query.trim().toLowerCase();
    final list = app.takeouts.where((item) {
      if (_onlyFavorite && !item.favorite) return false;
      if (query.isEmpty) return true;
      return item.shopName.toLowerCase().contains(query) ||
          item.dishes.toLowerCase().contains(query) ||
          item.platform.toLowerCase().contains(query) ||
          item.note.toLowerCase().contains(query);
    }).toList();

    final groups = <String, List<Takeout>>{};
    for (final item in list) {
      groups.putIfAbsent(fmtMonth(item.orderedAt), () => <Takeout>[]).add(item);
    }

    final slivers = <Widget>[
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(24, 30, 24, 0),
        sliver: SliverToBoxAdapter(
          child: PageHeader(
            kicker: 'TAKEOUT / 外卖',
            title: '外卖账单',
            subtitle:
                '共 ${app.takeoutCount} 单 · 累计 ${fmtMoney(app.takeoutSpend)} · '
                '本月 ${fmtMoney(app.takeoutSpendThisMonth)}',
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
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
        sliver: SliverToBoxAdapter(
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 258,
                child: SteelField(
                  controller: _search,
                  hint: '搜索店名 / 菜品 / 平台',
                  dense: true,
                  onChanged: (value) => setState(() => _query = value),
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
                onTap: () => setState(() => _onlyFavorite = !_onlyFavorite),
              ),
              SteelChip(
                label: '平均评分 ${app.averageTakeoutRating == 0 ? '—' : app.averageTakeoutRating.toStringAsFixed(1)}',
                dense: true,
              ),
            ],
          ),
        ),
      ),
    ];

    if (list.isEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: app.takeouts.isEmpty
              ? EmptyState(
                  icon: Icons.delivery_dining_rounded,
                  title: '还没有外卖记录',
                  hint: '记下店名、菜品、价格和评分，月底自动汇总花销，也能看出哪家最值得回头。',
                  action: SteelButton(
                    label: '记第一顿',
                    icon: Icons.add_rounded,
                    onTap: _openEditor,
                  ),
                )
              : const EmptyState(
                  icon: Icons.search_off_rounded,
                  title: '没有匹配的记录',
                  hint: '换个关键词，或者关掉「只看收藏」。',
                ),
        ),
      );
    } else {
      for (final entry in groups.entries) {
        final total = entry.value.fold<double>(
          0,
          (sum, item) => sum + item.price,
        );
        slivers.add(
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 26, 24, 0),
            sliver: SliverToBoxAdapter(
              child: SectionLabel(
                text: entry.key,
                trailing: Text(
                  '${entry.value.length} 单 · ${fmtMoney(total)}',
                  style: T.tiny,
                ),
              ),
            ),
          ),
        );
        slivers.add(
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final item = entry.value[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TakeoutTile(
                    takeout: item,
                    onTap: () => _openEditor(item),
                  ),
                );
              }, childCount: entry.value.length),
            ),
          ),
        );
      }
      slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 46)));
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: CustomScrollView(slivers: slivers),
      ),
    );
  }
}
