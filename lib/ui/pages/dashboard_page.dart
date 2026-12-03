import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../widgets/cards.dart';
import '../widgets/steel_image.dart';
import '../widgets/steel_widgets.dart';
import 'meal_edit_page.dart';
import 'recipe_detail_page.dart';
import 'recipe_edit_page.dart';
import 'shop_detail_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final now = DateTime.now();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 30, 24, 56),
          children: [
            PageHeader(
              kicker: 'MEALTAL / 总览',
              title: '今天吃什么',
              subtitle:
                  '${fmtDate(now)} · ${fmtWeekday(now)} · '
                  '菜谱 ${app.recipeCount} 道 · 品牌 ${app.brandCount} 个 · 店铺 ${app.shopCount} 家 · 用餐 ${app.mealCount} 顿',
              actions: [
                SteelButton(
                  label: '新建菜谱',
                  icon: Icons.add_rounded,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const RecipeEditPage(),
                    ),
                  ),
                ),
                SteelButton(
                  label: '记一顿',
                  icon: Icons.receipt_long_rounded,
                  kind: SteelButtonKind.ghost,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const MealEditPage(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 26),
            _Stats(app: app),
            const SizedBox(height: 14),
            const _DicePanel(),
            const SizedBox(height: 30),
            _RecentRecipes(app: app, onSeeAll: () => onNavigate(1)),
            const SizedBox(height: 32),
            _RecentMeals(app: app, onSeeAll: () => onNavigate(4)),
            const SizedBox(height: 32),
            _RecentShops(app: app, onSeeAll: () => onNavigate(3)),
          ],
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.app});

  final AppState app;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 880
            ? 4
            : (constraints.maxWidth >= 520 ? 2 : 1);
        const gap = 12.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;

        final latest = app.recipes.isEmpty ? '—' : app.recipes.first.title;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            SizedBox(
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
              width: width,
              child: _StatCard(
                label: '店铺',
                value: '${app.shopCount}',
                unit: '家',
                accent: Steel.steel,
                hint:
                    '营业 ${app.openShopCount} · 歇业 ${app.closedShopCount}',
              ),
            ),
            SizedBox(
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
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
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
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  style: T.kicker.copyWith(letterSpacing: 1.8),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value,
                  style: T.number,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 5),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(unit, style: T.tiny),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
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
  const _SeeAll({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Text(
          '查看全部 →',
          style: T.tiny.copyWith(color: Steel.a(Steel.steel, 0.9)),
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return SteelPanel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Steel.faint),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: T.small)),
          if (action != null) ...[const SizedBox(width: 12), action!],
        ],
      ),
    );
  }
}

class _RecentRecipes extends StatelessWidget {
  const _RecentRecipes({required this.app, required this.onSeeAll});

  final AppState app;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final items = app.recipes.take(8).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(text: '最近更新 · 菜谱', trailing: _SeeAll(onTap: onSeeAll)),
        const SizedBox(height: 12),
        if (items.isEmpty)
          _Hint(
            icon: Icons.menu_book_rounded,
            text: '还没有菜谱。把第一道拿手菜记下来，材料与步骤都能配图。',
            action: SteelButton(
              label: '写第一道',
              dense: true,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RecipeEditPage(),
                ),
              ),
            ),
          )
        else
          SizedBox(
            height: 232,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              itemCount: items.length,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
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
  const _RecentMeals({required this.app, required this.onSeeAll});

  final AppState app;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final items = app.meals.take(4).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(text: '最近用餐', trailing: _SeeAll(onTap: onSeeAll)),
        const SizedBox(height: 12),
        if (items.isEmpty)
          _Hint(
            icon: Icons.restaurant_menu_rounded,
            text: '还没有用餐记录。选一家店、点几道菜，凑成一顿记下来。',
            action: SteelButton(
              label: '记一顿',
              dense: true,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const MealEditPage(),
                ),
              ),
            ),
          )
        else
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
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
  const _RecentShops({required this.app, required this.onSeeAll});

  final AppState app;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final items = app.shops.where((shop) => !shop.closed).take(8).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(text: '常去小店', trailing: _SeeAll(onTap: onSeeAll)),
        const SizedBox(height: 12),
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
              separatorBuilder: (context, index) => const SizedBox(width: 12),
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
  const _DicePanel();

  Future<void> _roll(BuildContext context) async {
    final app = context.read<AppState>();
    if (app.recipes.isEmpty) {
      toast(context, '菜谱库还是空的，先记一道拿手菜');
      return;
    }
    await showDialog<void>(
      context: context,
      barrierColor: Steel.a(Colors.black, 0.66),
      builder: (_) => _RandomRecipeDialog(recipes: app.recipes),
    );
  }

  @override
  Widget build(BuildContext context) {
    return HoverPanel(
      padding: const EdgeInsets.fromLTRB(16, 13, 14, 13),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Steel.a(Steel.ember, 0.10),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Steel.a(Steel.ember, 0.35)),
            ),
            child: const Icon(
              Icons.casino_rounded,
              size: 17,
              color: Steel.ember,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '选择困难 · 让我替你决定',
                  style: T.bodyStrong.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text('从菜谱库里随机抽一道，摇到哪道做哪道。', style: T.tiny),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SteelButton(
            label: '随机一道',
            icon: Icons.casino_rounded,
            dense: true,
            onTap: () => _roll(context),
          ),
        ],
      ),
    );
  }
}

class _RandomRecipeDialog extends StatefulWidget {
  const _RandomRecipeDialog({required this.recipes});

  final List<Recipe> recipes;

  @override
  State<_RandomRecipeDialog> createState() => _RandomRecipeDialogState();
}

class _RandomRecipeDialogState extends State<_RandomRecipeDialog> {
  final Random _random = Random();
  late Recipe _pick;

  @override
  void initState() {
    super.initState();
    _pick = widget.recipes[_random.nextInt(widget.recipes.length)];
  }

  void _reroll() {
    if (widget.recipes.length <= 1) return;
    var next = _pick;
    while (next.id == _pick.id) {
      next = widget.recipes[_random.nextInt(widget.recipes.length)];
    }
    setState(() => _pick = next);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Steel.panel,
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: Steel.lineHi),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(7),
              ),
              child: SizedBox(
                height: 168,
                child: SteelImage(
                  name: _pick.cover,
                  icon: Icons.local_dining_rounded,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('今晚就吃这个', style: T.kickerEmber),
                  const SizedBox(height: 8),
                  Text(_pick.title, style: T.h2),
                  const SizedBox(height: 6),
                  Text(
                    _pick.summary.isEmpty
                        ? '${_pick.ingredients.length} 种材料 · ${_pick.steps.length} 个步骤'
                        : _pick.summary,
                    style: T.small,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SteelButton(
                        label: '再来一个',
                        icon: Icons.casino_rounded,
                        kind: SteelButtonKind.ghost,
                        dense: true,
                        onTap: _reroll,
                      ),
                      SteelButton(
                        label: '关掉',
                        kind: SteelButtonKind.ghost,
                        dense: true,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      SteelButton(
                        label: '看菜谱',
                        dense: true,
                        onTap: () {
                          final navigator = Navigator.of(context);
                          final id = _pick.id;
                          navigator.pop();
                          navigator.push(
                            MaterialPageRoute<void>(
                              builder: (_) => RecipeDetailPage(recipeId: id),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
