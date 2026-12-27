import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../layout.dart';
import '../widgets/steel_widgets.dart';
import 'meal_edit_page.dart';

/// 按月回看哪天吃过、花了多少；点某天查看当天记录。
class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late DateTime _month;
  DateTime? _selected;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month, 1);
    _selected = DateUtils.dateOnly(now);
  }

  List<DateTime> _cells() {
    final first = DateTime(_month.year, _month.month, 1);
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = first.weekday - 1;
    final cells = <DateTime>[
      for (var i = 0; i < leading; i++)
        DateTime(_month.year, _month.month, 1 - (leading - i)),
      for (var day = 1; day <= days; day++)
        DateTime(_month.year, _month.month, day),
    ];
    while (cells.length % 7 != 0) {
      final last = cells.last;
      cells.add(DateTime(last.year, last.month, last.day + 1));
    }
    return cells;
  }

  void _shift(int months) {
    setState(() {
      _month = DateTime(_month.year, _month.month + months, 1);
      _selected = null;
    });
  }

  void _openMeal(BuildContext context, Meal meal) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => MealEditPage(meal: meal)));
  }

  void _addForSelected(BuildContext context) {
    final day = _selected;
    if (day == null) return;
    final now = DateTime.now();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MealEditPage(
          initialDate: DateTime(
            day.year,
            day.month,
            day.day,
            now.hour,
            now.minute,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final cells = _cells();
    final byDay = <DateTime, List<Meal>>{};
    for (final meal in app.meals) {
      final day = DateUtils.dateOnly(meal.eatenAt);
      byDay.putIfAbsent(day, () => <Meal>[]).add(meal);
    }
    final selected = _selected;
    final selectedMeals = selected == null
        ? const <Meal>[]
        : (byDay[selected] ?? const <Meal>[]);
    final selectedTotal = selectedMeals.fold<double>(
      0,
      (sum, meal) => sum + meal.effectiveTotal,
    );
    final today = DateUtils.dateOnly(DateTime.now());

    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: 'CALENDAR / 日历',
            title: '吃饭日历',
            onBack: () => Navigator.of(context).maybePop(),
            actions: [
              SteelButton(
                label: '今天',
                icon: Icons.today_rounded,
                kind: SteelButtonKind.ghost,
                dense: true,
                onTap: () {
                  final now = DateTime.now();
                  setState(() {
                    _month = DateTime(now.year, now.month, 1);
                    _selected = DateUtils.dateOnly(now);
                  });
                },
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 900),
                child: ListView(
                  padding: pagePadding(context, top: 24, bottom: 56),
                  children: [
                    Row(
                      children: [
                        SteelIconButton(
                          icon: Icons.chevron_left_rounded,
                          onTap: () => _shift(-1),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Center(
                            child: AppText(
                              '${_month.year} 年 ${_month.month} 月',
                              style: T.h2,
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        SteelIconButton(
                          icon: Icons.chevron_right_rounded,
                          onTap: () => _shift(1),
                        ),
                      ],
                    ),
                    SizedBox(height: 18),
                    SteelPanel(
                      padding: EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              for (final label in [
                                '一',
                                '二',
                                '三',
                                '四',
                                '五',
                                '六',
                                '日',
                              ])
                                Expanded(
                                  child: Center(
                                    child: AppText(label, style: T.kicker),
                                  ),
                                ),
                            ],
                          ),
                          SizedBox(height: 8),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: NeverScrollableScrollPhysics(),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 7,
                                  mainAxisExtent:
                                      ((isPhoneWidth(context) ? 76 : 62) *
                                              MediaQuery.textScalerOf(context)
                                                  .scale(1.0)
                                                  .clamp(1.0, 1.3))
                                          .toDouble(),
                                ),
                            itemCount: cells.length,
                            itemBuilder: (context, index) {
                              final day = cells[index];
                              final inMonth =
                                  day.year == _month.year &&
                                  day.month == _month.month;
                              final meals = byDay[day] ?? const <Meal>[];
                              final isToday = day == today;
                              final isSelected = day == selected;
                              final spend = meals.fold<double>(
                                0,
                                (sum, meal) => sum + meal.effectiveTotal,
                              );
                              return HoverPanel(
                                onTap: () => setState(() {
                                  if (!inMonth) {
                                    _month = DateTime(day.year, day.month, 1);
                                  }
                                  _selected = day;
                                }),
                                selected: isSelected,
                                padding: EdgeInsets.all(6),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppText(
                                      '${day.day}',
                                      style: T.small.copyWith(
                                        color: isToday
                                            ? Steel.ember
                                            : (inMonth
                                                  ? Steel.text
                                                  : Steel.faint),
                                        fontWeight: isToday
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                      ),
                                    ),
                                    Spacer(),
                                    if (meals.isNotEmpty) ...[
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: AppText(
                                          '${meals.length} 顿',
                                          style: T.tiny.copyWith(
                                            color: Steel.steel,
                                          ),
                                          maxLines: 1,
                                        ),
                                      ),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: AppText(
                                          fmtMoneyShort(spend),
                                          style: T.tiny.copyWith(
                                            color: Steel.gold,
                                          ),
                                          maxLines: 1,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 26),
                    SectionLabel(
                      text: selected == null
                          ? '某天详情 · DAY DETAIL'
                          : '${fmtDate(selected)} · DAY DETAIL',
                      trailing: SteelButton(
                        label: '记一顿',
                        icon: Icons.add_rounded,
                        dense: true,
                        onTap: selected == null
                            ? null
                            : () => _addForSelected(context),
                      ),
                    ),
                    SizedBox(height: 12),
                    SteelPanel(
                      padding: EdgeInsets.all(16),
                      child: selected == null
                          ? AppText('选一天看看。', style: T.small)
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  '${selectedMeals.length} 顿 · ${fmtMoney(selectedTotal)}',
                                  style: T.bodyStrong,
                                ),
                                SizedBox(height: 10),
                                if (selectedMeals.isEmpty)
                                  AppText('这天还没有记录。', style: T.small)
                                else
                                  for (final meal in selectedMeals)
                                    HoverPanel(
                                      onTap: () => _openMeal(context, meal),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 9,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            meal.channel == MealChannel.delivery
                                                ? Icons.delivery_dining_rounded
                                                : Icons
                                                      .table_restaurant_rounded,
                                            size: 16,
                                            color: Steel.faint,
                                          ),
                                          SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                AppText(
                                                  meal.shopName.isEmpty
                                                      ? meal.summary
                                                      : meal.shopName,
                                                  style: T.bodyStrong,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                SizedBox(height: 2),
                                                AppText(
                                                  meal.summary,
                                                  style: T.tiny,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                          AppText(
                                            fmtMoney(meal.effectiveTotal),
                                            style: T.mono,
                                          ),
                                        ],
                                      ),
                                    ),
                              ],
                            ),
                    ),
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
