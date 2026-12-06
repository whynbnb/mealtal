import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../layout.dart';
import '../widgets/cards.dart';
import '../widgets/steel_widgets.dart';
import 'meal_edit_page.dart';
import 'calendar_page.dart';
import 'random_page.dart';
import 'recipe_detail_page.dart';
import 'recipe_edit_page.dart';
import 'search_page.dart';
import 'shop_detail_page.dart';

class DashboardPage extends StatelessWidget {
  DashboardPage({super.key, required this.onNavigate, this.onMore});

  final ValueChanged<int> onNavigate;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final now = DateTime.now();
    final phone = isPhoneWidth(context);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 1180),
        child: ListView(
          padding: pagePadding(context, top: 30, bottom: 56),
          children: [
            PageHeader(
              kicker: 'MEALTAL / 总览',
              title: '今天吃什么',
              subtitle: phone
                  ? '${fmtDate(now)} · ${fmtWeekday(now)} · '
                        '菜谱 ${app.recipeCount} 道 · 用餐 ${app.mealCount} 顿'
                  : '${fmtDate(now)} · ${fmtWeekday(now)} · '
                        '菜谱 ${app.recipeCount} 道 · 品牌 ${app.brandCount} 个 · 店铺 ${app.shopCount} 家 · 用餐 ${app.mealCount} 顿',
              actions: phone
                  ? const <Widget>[]
                  : [
                      if (onMore != null)
                        SteelButton(
                          label: '更多',
                          icon: Icons.more_horiz_rounded,
                          kind: SteelButtonKind.ghost,
                          onTap: onMore,
                        ),
                      SteelButton(
                        label: '日历',
                        icon: Icons.calendar_month_rounded,
                        kind: SteelButtonKind.ghost,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const CalendarPage(),
                          ),
                        ),
                      ),
                      SteelButton(
                        label: '搜索',
                        icon: Icons.search_rounded,
                        kind: SteelButtonKind.ghost,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => SearchPage(onNavigate: onNavigate),
                          ),
                        ),
                      ),
                      SteelButton(
                        label: '新建菜谱',
                        icon: Icons.add_rounded,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => RecipeEditPage(),
                          ),
                        ),
                      ),
                      SteelButton(
                        label: '记一顿',
                        icon: Icons.receipt_long_rounded,
                        kind: SteelButtonKind.ghost,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => MealEditPage(),
                          ),
                        ),
                      ),
                    ],
            ),
            if (phone) ...[
              SizedBox(height: 16),
              _QuickActions(onNavigate: onNavigate, onMore: onMore),
            ],
            SizedBox(height: phone ? 20 : 26),
            _Stats(app: app),
            SizedBox(height: 14),
            _DicePanel(),
            SizedBox(height: phone ? 24 : 30),
            _RecentRecipes(app: app, onSeeAll: () => onNavigate(1)),
            SizedBox(height: phone ? 26 : 32),
            _RecentMeals(app: app, onSeeAll: () => onNavigate(4)),
            SizedBox(height: phone ? 26 : 32),
            _RecentShops(app: app, onSeeAll: () => onNavigate(3)),
          ],
        ),
      ),
    );
  }
}

/// 手机上的快捷入口：用紧凑按钮换成两行，避免页头被五颗大按钮撑高。
class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onNavigate, this.onMore});

  final ValueChanged<int> onNavigate;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final items = <({String label, IconData icon, VoidCallback onTap})>[
      (
        label: '记一顿',
        icon: Icons.receipt_long_rounded,
        onTap: () =>
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => MealEditPage())),
      ),
      (
        label: '新建菜谱',
        icon: Icons.add_rounded,
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => RecipeEditPage())),
      ),
      (
        label: '日历',
        icon: Icons.calendar_month_rounded,
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const CalendarPage())),
      ),
      (
        label: '搜索',
        icon: Icons.search_rounded,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SearchPage(onNavigate: onNavigate),
          ),
        ),
      ),
      if (onMore != null)
        (label: '更多', icon: Icons.more_horiz_rounded, onTap: onMore!),
    ];

    return Wrap(
      key: const ValueKey<String>('dashboard-quick-actions'),
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < items.length; i++)
          SteelButton(
            label: items[i].label,
            icon: items[i].icon,
            kind: i == 0 ? SteelButtonKind.primary : SteelButtonKind.ghost,
            dense: true,
            onTap: items[i].onTap,
          ),
      ],
    );
  }
}

class _Stats extends StatelessWidget {
  _Stats({required this.app});

  final AppState app;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 880 ? 4 : 2;
        const gap = 12.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;

        final latest = app.recipes.isEmpty ? '—' : app.recipes.first.title;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            SizedBox(
              key: const ValueKey<String>('dash-stat-0'),
              width: width,
              child: _StatCard(
                label: '菜谱',
                value: '${app.recipeCount}',
                unit: '道',
                accent: Steel.ember,
                hint: app.recipeCount == 0 ? '还没开火' : '最近：$latest',
              ),
            ),
            SizedBox(
              key: const ValueKey<String>('dash-stat-1'),
              width: width,
              child: _StatCard(
                label: '店铺',
                value: '${app.shopCount}',
                unit: '家',
                accent: Steel.steel,
                hint: '营业 ${app.openShopCount} · 歇业 ${app.closedShopCount}',
              ),
            ),
            SizedBox(
              key: const ValueKey<String>('dash-stat-2'),
              width: width,
              child: _StatCard(
                label: '用餐',
                value: '${app.mealCount}',
                unit: '顿',
                accent: Steel.gold,
                hint: '累计 ${fmtMoney(app.mealSpend)}',
              ),
            ),
            SizedBox(
              key: const ValueKey<String>('dash-stat-3'),
              width: width,
              child: _StatCard(
                label: '本月支出',
                value: fmtMoneyShort(app.mealSpendThisMonth),
                unit: '元',
                accent: Steel.green,
                hint: app.mealCountThisMonth == 0
                    ? '这个月还没下馆子'
                    : '${app.mealCountThisMonth} 顿 · 均分 ${app.averageMealRating.toStringAsFixed(1)}',
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.accent,
    required this.hint,
  });

  final String label;
  final String value;
  final String unit;
  final Color accent;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final phone = isPhoneWidth(context);
    return Container(
      padding: phone
          ? EdgeInsets.fromLTRB(12, 12, 12, 12)
          : EdgeInsets.fromLTRB(16, 15, 16, 15),
      decoration: BoxDecoration(
        color: Steel.panel,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Steel.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 6, height: 6, color: accent),
              SizedBox(width: 7),
              Expanded(
                child: AppText(
                  label,
                  style: T.kicker.copyWith(letterSpacing: phone ? 1.2 : 1.8),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: phone ? 10 : 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: AppText(
                  value,
                  style: phone ? T.number.copyWith(fontSize: 24) : T.number,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: 5),
              Padding(
                padding: EdgeInsets.only(bottom: phone ? 2 : 4),
                child: AppText(unit, style: T.tiny),
              ),
            ],
          ),
          SizedBox(height: phone ? 7 : 9),
          AppText(
            hint,
            style: T.tiny,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _SeeAll extends StatelessWidget {
  _SeeAll({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AppText(
          '查看全部 →',
          style: T.tiny.copyWith(color: Steel.a(Steel.steel, 0.9)),
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  _Hint({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return SteelPanel(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Steel.faint),
          SizedBox(width: 12),
          Expanded(child: AppText(text, style: T.small)),
          if (action != null) ...[SizedBox(width: 12), action!],
        ],
      ),
    );
  }
}

class _RecentRecipes extends StatelessWidget {
  _RecentRecipes({required this.app, required this.onSeeAll});

  final AppState app;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final items = app.recipes.take(8).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(
          text: '最近更新 · 菜谱',
          trailing: _SeeAll(onTap: onSeeAll),
        ),
        SizedBox(height: 12),
        if (items.isEmpty)
          _Hint(
            icon: Icons.menu_book_rounded,
            text: '还没有菜谱。把第一道拿手菜记下来，材料与步骤都能配图。',
            action: SteelButton(
              label: '写第一道',
              dense: true,
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => RecipeEditPage())),
            ),
          )
        else
          SizedBox(
            height: 232,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              itemCount: items.length,
              separatorBuilder: (context, index) => SizedBox(width: 12),
              itemBuilder: (context, index) {
                final recipe = items[index];
                return SizedBox(
                  width: 226,
                  child: RecipeCard(
                    recipe: recipe,
                    imageHeight: 126,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RecipeDetailPage(recipeId: recipe.id),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _RecentMeals extends StatelessWidget {
  _RecentMeals({required this.app, required this.onSeeAll});

  final AppState app;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final items = app.meals.take(4).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(
          text: '最近用餐',
          trailing: _SeeAll(onTap: onSeeAll),
        ),
        SizedBox(height: 12),
        if (items.isEmpty)
          _Hint(
            icon: Icons.restaurant_menu_rounded,
            text: '还没有用餐记录。选一家店、点几道菜，凑成一顿记下来。',
            action: SteelButton(
              label: '记一顿',
              dense: true,
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => MealEditPage())),
            ),
          )
        else
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) SizedBox(height: 8),
            MealTile(
              meal: items[i],
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MealEditPage(meal: items[i]),
                ),
              ),
            ),
          ],
      ],
    );
  }
}

class _RecentShops extends StatelessWidget {
  _RecentShops({required this.app, required this.onSeeAll});

  final AppState app;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final items = app.shops.where((shop) => !shop.closed).take(8).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(
          text: '常去小店',
          trailing: _SeeAll(onTap: onSeeAll),
        ),
        SizedBox(height: 12),
        if (items.isEmpty)
          _Hint(
            icon: Icons.storefront_rounded,
            text: '还没有店铺。把楼下那家好吃的小馆子存进来，菜单也一起记下。',
          )
        else
          SizedBox(
            height: 220,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              itemCount: items.length,
              separatorBuilder: (context, index) => SizedBox(width: 12),
              itemBuilder: (context, index) {
                final shop = items[index];
                return SizedBox(
                  width: 240,
                  child: ShopCard(
                    shop: shop,
                    brandName: app.brand(shop.brandId)?.name,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ShopDetailPage(shopId: shop.id),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _DicePanel extends StatelessWidget {
  _DicePanel();

  void _roll(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => RandomPage()));
  }

  @override
  Widget build(BuildContext context) {
    final phone = isPhoneWidth(context);
    final icon = Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Steel.a(Steel.ember, 0.10),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Steel.a(Steel.ember, 0.35)),
      ),
      child: Icon(Icons.casino_rounded, size: 17, color: Steel.ember),
    );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText(
          '选择困难 · 让我替你决定',
          style: T.bodyStrong.copyWith(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 3),
        AppText('随缘 / 外卖 / 下馆子 / 做饭，可设价格目标，也能按标签摇。', style: T.tiny),
      ],
    );
    final button = SteelButton(
      label: '摇一次',
      icon: Icons.casino_rounded,
      dense: true,
      expand: phone,
      onTap: () => _roll(context),
    );

    return HoverPanel(
      padding: EdgeInsets.fromLTRB(16, 13, 14, 13),
      child: phone
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    icon,
                    SizedBox(width: 12),
                    Expanded(child: text),
                  ],
                ),
                SizedBox(height: 12),
                button,
              ],
            )
          : Row(
              children: [
                icon,
                SizedBox(width: 12),
                Expanded(child: text),
                SizedBox(width: 12),
                button,
              ],
            ),
    );
  }
}
