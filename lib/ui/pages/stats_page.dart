import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../layout.dart';
import '../widgets/steel_widgets.dart';

class StatsPage extends StatefulWidget {
  StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  DateTime? _month;

  bool get _allTime => _month == null;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final phone = isPhoneWidth(context);
    final month = _month;
    final months = app.monthlyStats(6, end: month ?? DateTime.now());
    final shops = app.shopSpending(month: month);
    final channels = app.channelCounts(month: month);
    final tags = app.mealTagSpending(month: month);
    final slots = app.slotCounts(month: month);
    final spend = month == null ? app.mealSpend : app.spendForMonth(month);
    final count = month == null ? app.mealCount : app.countForMonth(month);
    final budget = month == null ? app.monthlyBudget : app.budgetFor(month);
    final remaining = month == null
        ? app.budgetRemaining
        : app.budgetRemainingFor(month);
    final ratio = month == null ? app.budgetRatio : app.budgetRatioFor(month);
    final budgetSpend = month == null ? app.mealSpendThisMonth : spend;
    final budgetCount = month == null ? app.mealCountThisMonth : count;
    final rating = month == null
        ? app.averageMealRating
        : app.averageMealRatingFor(month);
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
    final totalSlot = slots.values.fold(0, (sum, count) => sum + count);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 1180),
        child: ListView(
          padding: pagePadding(context, top: 30, bottom: 56),
          children: [
            PageHeader(
              kicker: 'STATS / 统计',
              title: '吃饭账本',
              subtitle:
                  '共 $count 顿 · 累计 ${fmtMoney(spend)} · '
                  '数据全部来自本机记录',
            ),
            SizedBox(height: 18),
            if (phone)
              Column(
                children: [
                  Row(
                    children: [
                      SteelIconButton(
                        icon: Icons.chevron_left_rounded,
                        onTap: () {
                          final base = _month ?? DateTime.now();
                          setState(
                            () => _month = DateTime(base.year, base.month - 1),
                          );
                        },
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Center(
                          child: AppText(
                            _allTime
                                ? '全部时间'
                                : '${_month!.year} 年 ${_month!.month} 月',
                            style: T.bodyStrong,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      SteelIconButton(
                        icon: Icons.chevron_right_rounded,
                        onTap: () {
                          final base = _month ?? DateTime.now();
                          setState(
                            () => _month = DateTime(base.year, base.month + 1),
                          );
                        },
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        SteelChip(
                          label: '全部时间',
                          dense: true,
                          selected: _allTime,
                          onTap: () => setState(() => _month = null),
                        ),
                        SteelChip(
                          label: '本月',
                          dense: true,
                          selected:
                              !_allTime &&
                              _month!.year == DateTime.now().year &&
                              _month!.month == DateTime.now().month,
                          onTap: () {
                            final now = DateTime.now();
                            setState(
                              () => _month = DateTime(now.year, now.month),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  SteelIconButton(
                    icon: Icons.chevron_left_rounded,
                    onTap: () {
                      final base = _month ?? DateTime.now();
                      setState(
                        () => _month = DateTime(base.year, base.month - 1),
                      );
                    },
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Center(
                      child: AppText(
                        _allTime
                            ? '全部时间'
                            : '${_month!.year} 年 ${_month!.month} 月',
                        style: T.bodyStrong,
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  SteelIconButton(
                    icon: Icons.chevron_right_rounded,
                    onTap: () {
                      final base = _month ?? DateTime.now();
                      setState(
                        () => _month = DateTime(base.year, base.month + 1),
                      );
                    },
                  ),
                  SizedBox(width: 8),
                  SteelChip(
                    label: '全部时间',
                    dense: true,
                    selected: _allTime,
                    onTap: () => setState(() => _month = null),
                  ),
                  SizedBox(width: 8),
                  SteelChip(
                    label: '本月',
                    dense: true,
                    selected:
                        !_allTime &&
                        _month!.year == DateTime.now().year &&
                        _month!.month == DateTime.now().month,
                    onTap: () {
                      final now = DateTime.now();
                      setState(() => _month = DateTime(now.year, now.month));
                    },
                  ),
                ],
              ),
            SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 880 ? 4 : 2;
                const gap = 12.0;
                final width =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;
                final avg = count == 0 ? 0.0 : spend / count;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    SizedBox(
                      key: const ValueKey<String>('stats-tile-0'),
                      width: width,
                      child: _Tile(
                        label: _allTime ? '总花销' : '当月花销',
                        value: fmtMoney(spend),
                        hint: '$count 顿',
                        color: Steel.ember,
                      ),
                    ),
                    SizedBox(
                      key: const ValueKey<String>('stats-tile-1'),
                      width: width,
                      child: _Tile(
                        label: '平均每顿',
                        value: fmtMoney(avg),
                        hint: _allTime ? '全部记录' : '当月记录',
                        color: Steel.gold,
                      ),
                    ),
                    SizedBox(
                      key: const ValueKey<String>('stats-tile-2'),
                      width: width,
                      child: _Tile(
                        label: '平均评分',
                        value: rating == 0 ? '—' : rating.toStringAsFixed(1),
                        hint: '满分 5',
                        color: Steel.steel,
                      ),
                    ),
                    SizedBox(
                      key: const ValueKey<String>('stats-tile-3'),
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
            SizedBox(height: 30),
            _budgetPanel(
              context,
              app,
              month: month,
              budget: budget,
              remaining: remaining,
              ratio: ratio,
              spend: budgetSpend,
              count: budgetCount,
            ),
            SizedBox(height: 30),
            SectionLabel(
              text: '月度趋势 · LAST 6 MONTHS',
              trailing: InfoHint(message: '花销 / 顿数 / 均价'),
            ),
            SizedBox(height: 12),
            SteelPanel(
              padding: EdgeInsets.all(16),
              child: months.every((item) => item.total == 0)
                  ? AppText('还没有用餐记录。', style: T.small)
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
            SizedBox(height: 26),
            SectionLabel(
              text: '店铺排行 · TOP SHOPS',
              trailing: InfoHint(message: '按累计花销'),
            ),
            SizedBox(height: 12),
            SteelPanel(
              padding: EdgeInsets.all(16),
              child: shops.isEmpty
                  ? AppText('还没有店铺花销。', style: T.small)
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
            SizedBox(height: 26),
            SectionLabel(text: '渠道占比 · CHANNELS'),
            SizedBox(height: 12),
            SteelPanel(
              padding: EdgeInsets.all(16),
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
            SizedBox(height: 26),
            SectionLabel(text: '餐次分布 · MEAL SLOTS'),
            SizedBox(height: 12),
            SteelPanel(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  for (final entry in slots.entries)
                    _bar(
                      entry.key.label,
                      entry.value.toDouble(),
                      totalSlot.toDouble(),
                      '${entry.value} 顿',
                    ),
                ],
              ),
            ),
            if (tags.isNotEmpty) ...[
              SizedBox(height: 26),
              SectionLabel(
                text: '标签花销 · MEAL TAGS',
                trailing: InfoHint(message: '一顿可以计入多个标签'),
              ),
              SizedBox(height: 12),
              SteelPanel(
                padding: EdgeInsets.all(16),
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
            SizedBox(height: 26),
            SectionLabel(
              text: '常点菜 · FAVORITE DISHES',
              trailing: InfoHint(message: '按历史用餐里的菜名与份数统计'),
            ),
            SizedBox(height: 12),
            SteelPanel(
              padding: EdgeInsets.all(16),
              child: _dishList(
                items: app.dishRanking(month: month),
                name: (item) => item.name,
                value: (item) => item.count.toDouble(),
                trailing: (item) =>
                    '${item.count} 份 · ${fmtMoney(item.total)} · ${fmtRelative(item.lastAt)}',
              ),
            ),
            SizedBox(height: 26),
            SectionLabel(
              text: '菜品花销 · DISH SPENDING',
              trailing: InfoHint(message: '按历史菜品小计统计'),
            ),
            SizedBox(height: 12),
            SteelPanel(
              padding: EdgeInsets.all(16),
              child: _dishList(
                items: app.dishSpending(month: month),
                name: (item) => item.name,
                value: (item) => item.total,
                trailing: (item) => '${fmtMoney(item.total)} · ${item.count} 份',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editBudget(
    BuildContext context,
    DateTime? month,
    double budget,
  ) async {
    final app = context.read<AppState>();
    final controller = TextEditingController(
      text: budget <= 0 ? '' : budget.toStringAsFixed(0),
    );
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: Steel.a(Colors.black, 0.66),
      builder: (_) => Dialog(
        backgroundColor: Steel.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: Steel.lineHi),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText('本月预算', style: T.h2),
                SizedBox(height: 14),
                SteelField(
                  label: '金额',
                  controller: controller,
                  hint: '例如：2000',
                  autofocus: true,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                ),
                SizedBox(height: 18),
                Row(
                  children: [
                    SteelButton(
                      label: '取消',
                      kind: SteelButtonKind.ghost,
                      dense: true,
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                    Spacer(),
                    SteelButton(
                      label: '保存',
                      dense: true,
                      onTap: () => Navigator.of(context).pop(true),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final value = double.tryParse(controller.text.trim()) ?? 0;
    controller.dispose();
    if (ok == true && context.mounted) {
      await app.setBudgetFor(month ?? DateTime.now(), value);
    }
  }

  Widget _budgetPanel(
    BuildContext context,
    AppState app, {
    required DateTime? month,
    required double budget,
    required double remaining,
    required double ratio,
    required double spend,
    required int count,
  }) {
    final monthLabel = month == null ? '当前月' : '${month.month} 月';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(
          text: '月度预算 · BUDGET',
          trailing: SteelButton(
            label: budget <= 0 ? '设置预算' : '修改预算',
            icon: Icons.tune_rounded,
            dense: true,
            kind: SteelButtonKind.ghost,
            onTap: () => _editBudget(context, month, budget),
          ),
        ),
        SizedBox(height: 12),
        SteelPanel(
          padding: EdgeInsets.all(16),
          child: budget <= 0
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText('还没设置$monthLabel预算。', style: T.small),
                    SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final value in [1000.0, 1500.0, 2000.0, 3000.0])
                          SteelChip(
                            label: '¥${fmtMoneyShort(value)}',
                            dense: true,
                            onTap: () => app.setBudgetFor(
                              month ?? DateTime.now(),
                              value,
                            ),
                          ),
                      ],
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: AppText(
                            '$monthLabel预算 ${fmtMoney(budget)}',
                            style: T.bodyStrong,
                          ),
                        ),
                        AppText(
                          remaining >= 0
                              ? '剩余 ${fmtMoney(remaining)}'
                              : '超出 ${fmtMoney(-remaining)}',
                          style: T.bodyStrong.copyWith(
                            color: remaining >= 0 ? Steel.green : Steel.red,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: SizedBox(
                        height: 8,
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 8,
                          backgroundColor: Steel.bgDeep,
                          color: remaining >= 0 ? Steel.ember : Steel.red,
                        ),
                      ),
                    ),
                    SizedBox(height: 8),
                    AppText(
                      '$monthLabel已用 ${(ratio * 100).round()}% · '
                      '$count 顿 · 均 ${fmtMoney(count == 0 ? 0 : spend / count)}',
                      style: T.tiny,
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _dishList<E>({
    required List<E> items,
    required String Function(E) name,
    required double Function(E) value,
    required String Function(E) trailing,
  }) {
    if (items.isEmpty) {
      return AppText('还没有菜品记录。', style: T.small);
    }
    final max = items.fold<double>(
      0,
      (current, item) => value(item) > current ? value(item) : current,
    );
    return Column(
      children: [
        for (final item in items)
          _bar(name(item), value(item), max, trailing(item)),
      ],
    );
  }

  Widget _bar(String label, double value, double max, String trailing) {
    final ratio = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    Widget progress() => ClipRRect(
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
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 320) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AppText(
                        label,
                        style: T.small,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: AppText(
                        trailing,
                        style: T.mono,
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 5),
                progress(),
              ],
            ),
          );
        }
        final labelWidth = (constraints.maxWidth * 0.24)
            .clamp(64.0, 92.0)
            .toDouble();
        final trailingWidth = (constraints.maxWidth * 0.42)
            .clamp(100.0, 168.0)
            .toDouble();
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              SizedBox(
                width: labelWidth,
                child: AppText(
                  label,
                  style: T.small,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Expanded(child: progress()),
              SizedBox(width: 10),
              SizedBox(
                width: trailingWidth,
                child: AppText(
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
      },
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
      padding: EdgeInsets.all(16),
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
              SizedBox(width: 8),
              AppText(label, style: T.kicker),
            ],
          ),
          SizedBox(height: 12),
          AppText(value, style: T.h2),
          SizedBox(height: 4),
          AppText(hint, style: T.tiny),
        ],
      ),
    );
  }
}
