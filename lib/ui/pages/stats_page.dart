import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../widgets/steel_widgets.dart';

class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final months = app.monthlyStats(6);
    final shops = app.shopSpending();
    final channels = app.channelCounts();
    final tags = app.mealTagSpending();
    final maxMonth = months.fold<double>(
      0,
      (max, item) => item.total > max ? item.total : max,
    );
    final maxShop = shops.fold<double>(
      0,
      (max, item) => item.total > max ? item.total : max,
    );
    final maxTag = tags.fold<double>(
      0,
      (max, item) => item.total > max ? item.total : max,
    );
    final totalChannel = channels.values.fold(0, (sum, count) => sum + count);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 30, 24, 56),
          children: [
            PageHeader(
              kicker: 'STATS / 统计',
              title: '吃饭账本',
              subtitle:
                  '共 ${app.mealCount} 顿 · 累计 ${fmtMoney(app.mealSpend)} · '
                  '数据全部来自本机记录',
            ),
            const SizedBox(height: 26),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 880
                    ? 4
                    : (constraints.maxWidth >= 520 ? 2 : 1);
                const gap = 12.0;
                final width =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;
                final avg = app.mealCount == 0
                    ? 0.0
                    : app.mealSpend / app.mealCount;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    SizedBox(
                      width: width,
                      child: _Tile(
                        label: '本月花销',
                        value: fmtMoney(app.mealSpendThisMonth),
                        hint: '${app.mealCountThisMonth} 顿',
                        color: Steel.ember,
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _Tile(
                        label: '平均每顿',
                        value: fmtMoney(avg),
                        hint: '全部记录',
                        color: Steel.gold,
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _Tile(
                        label: '平均评分',
                        value: app.averageMealRating == 0
                            ? '—'
                            : app.averageMealRating.toStringAsFixed(1),
                        hint: '满分 5',
                        color: Steel.steel,
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _Tile(
                        label: '店铺 / 品牌',
                        value: '${app.shopCount} / ${app.brandCount}',
                        hint: '营业 ${app.openShopCount} 家',
                        color: Steel.green,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 30),
            SectionLabel(
              text: '月度趋势 · LAST 6 MONTHS',
              trailing: const InfoHint(message: '花销 / 顿数 / 均价'),
            ),
            const SizedBox(height: 12),
            SteelPanel(
              padding: const EdgeInsets.all(16),
              child: months.every((item) => item.total == 0)
                  ? Text('还没有用餐记录。', style: T.small)
                  : Column(
                      children: [
                        for (final item in months)
                          _bar(
                            item.label,
                            item.total,
                            maxMonth,
                            '${fmtMoney(item.total)} · ${item.count} 顿'
                            '${item.count == 0 ? '' : ' · 均 ${fmtMoney(item.total / item.count)}'}',
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: 26),
            SectionLabel(
              text: '店铺排行 · TOP SHOPS',
              trailing: const InfoHint(message: '按累计花销'),
            ),
            const SizedBox(height: 12),
            SteelPanel(
              padding: const EdgeInsets.all(16),
              child: shops.isEmpty
                  ? Text('还没有店铺花销。', style: T.small)
                  : Column(
                      children: [
                        for (final item in shops)
                          _bar(
                            item.name,
                            item.total,
                            maxShop,
                            '${fmtMoney(item.total)} · ${item.count} 顿',
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: 26),
            SectionLabel(text: '渠道占比 · CHANNELS'),
            const SizedBox(height: 12),
            SteelPanel(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  for (final entry in channels.entries)
                    _bar(
                      entry.key.label,
                      entry.value.toDouble(),
                      totalChannel.toDouble(),
                      '${entry.value} 顿',
                    ),
                ],
              ),
            ),
            if (tags.isNotEmpty) ...[
              const SizedBox(height: 26),
              SectionLabel(
                text: '标签花销 · MEAL TAGS',
                trailing: const InfoHint(message: '一顿可以计入多个标签'),
              ),
              const SizedBox(height: 12),
              SteelPanel(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    for (final item in tags)
                      _bar(
                        '#${item.tag}',
                        item.total,
                        maxTag,
                        '${fmtMoney(item.total)} · ${item.count} 顿',
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _bar(String label, double value, double max, String trailing) {
    final ratio = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: T.small,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: SizedBox(
                height: 10,
                child: Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: ratio,
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: Steel.a(Steel.ember, 0.75),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 168,
            child: Text(
              trailing,
              style: T.mono,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.value,
    required this.hint,
    required this.color,
  });

  final String label;
  final String value;
  final String hint;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SteelPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(label, style: T.kicker),
            ],
          ),
          const SizedBox(height: 12),
          Text(value, style: T.h2),
          const SizedBox(height: 4),
          Text(hint, style: T.tiny),
        ],
      ),
    );
  }
}
