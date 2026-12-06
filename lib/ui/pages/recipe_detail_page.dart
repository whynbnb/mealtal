import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../widgets/steel_image.dart';
import '../widgets/steel_widgets.dart';
import 'cooking_mode_page.dart';
import 'recipe_edit_page.dart';
import 'shopping_page.dart';
import 'timer_page.dart';
import '../../util/snapshot.dart';
import '../layout.dart';

class RecipeDetailPage extends StatelessWidget {
  static final GlobalKey _shotKey = GlobalKey();

  RecipeDetailPage({super.key, required this.recipeId});

  final String recipeId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final recipe = app.recipe(recipeId);

    if (recipe == null) {
      return Scaffold(
        backgroundColor: Steel.bg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppText('这道菜谱已经不在了', style: T.h2),
              SizedBox(height: 16),
              SteelButton(
                label: '返回',
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
      );
    }

    return RepaintBoundary(
      key: _shotKey,
      child: Scaffold(
        backgroundColor: Steel.bg,
        body: Column(
          children: [
            SteelTopBar(
              kicker: 'RECIPE / 菜谱',
              title: recipe.title,
              onBack: () => Navigator.of(context).maybePop(),
              actions: [
                SteelButton(
                  label: '存图',
                  icon: Icons.image_outlined,
                  kind: SteelButtonKind.ghost,
                  dense: true,
                  onTap: () async {
                    try {
                      final path = await saveSnapshot(_shotKey, recipe.title);
                      if (context.mounted) toast(context, '已保存到 $path');
                    } catch (e) {
                      if (context.mounted) toast(context, '保存失败：$e');
                    }
                  },
                ),
                SteelButton(
                  label: '做菜',
                  icon: Icons.play_arrow_rounded,
                  kind: SteelButtonKind.ghost,
                  dense: true,
                  onTap: recipe.steps.isEmpty
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                CookingModePage(recipeId: recipe.id),
                          ),
                        ),
                ),
                SteelButton(
                  label: '清单',
                  icon: Icons.shopping_basket_outlined,
                  kind: SteelButtonKind.ghost,
                  dense: true,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => ShoppingPage()),
                  ),
                ),
                SteelButton(
                  label: '编辑',
                  icon: Icons.edit_rounded,
                  kind: SteelButtonKind.ghost,
                  dense: true,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => RecipeEditPage(recipe: recipe),
                    ),
                  ),
                ),
                SteelButton(
                  label: '删除',
                  icon: Icons.delete_outline_rounded,
                  kind: SteelButtonKind.danger,
                  dense: true,
                  onTap: () async {
                    final ok = await confirmAction(
                      context,
                      title: '删除这道菜谱？',
                      message:
                          '「${recipe.title}」的材料、步骤和图片记录都会被移除，会先放进回收站，可从设置里的回收站恢复。',
                      confirmLabel: '删除',
                      danger: true,
                    );
                    if (!ok || !context.mounted) return;
                    await app.deleteRecipe(recipe.id);
                    if (context.mounted) Navigator.of(context).maybePop();
                  },
                ),
              ],
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 900),
                  child: ListView(
                    padding: pagePadding(context, top: 22, bottom: 64),
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          height: isPhoneWidth(context) ? 200 : 320,
                          width: double.infinity,
                          child: SteelImage(
                            name: recipe.cover,
                            icon: Icons.local_dining_rounded,
                          ),
                        ),
                      ),
                      SizedBox(height: 22),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: AppText(recipe.title, style: T.h1)),
                          if (recipe.rating > 0) ...[
                            SizedBox(width: 12),
                            Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: RatingStars(
                                value: recipe.rating,
                                size: 17,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (recipe.summary.isNotEmpty) ...[
                        SizedBox(height: 8),
                        AppText(recipe.summary, style: T.body),
                      ],
                      SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (recipe.minutes > 0)
                            _Meta(
                              icon: Icons.timer_outlined,
                              text: '${recipe.minutes} 分钟',
                            ),
                          if (recipe.servings > 0)
                            _Meta(
                              icon: Icons.people_outline_rounded,
                              text: '${recipe.servings} 人份',
                            ),
                          _Meta(
                            icon: Icons.format_list_numbered_rounded,
                            text: '${recipe.steps.length} 个步骤',
                          ),
                          _Meta(
                            icon: Icons.egg_alt_outlined,
                            text: '${recipe.ingredients.length} 种材料',
                          ),
                          _Meta(
                            icon: Icons.attach_money_rounded,
                            text: fmtPriceInfo(recipe.price),
                          ),
                          for (final tag in recipe.tags) TagBadge(text: tag),
                        ],
                      ),
                      SizedBox(height: 30),
                      SectionLabel(
                        text: '材料 · INGREDIENTS',
                        trailing: recipe.ingredients.isEmpty
                            ? null
                            : SteelButton(
                                label: '加入购物清单',
                                icon: Icons.add_shopping_cart_rounded,
                                kind: SteelButtonKind.ghost,
                                dense: true,
                                onTap: () async {
                                  final count = await app.addRecipeToShopping(
                                    recipe,
                                  );
                                  if (context.mounted) {
                                    toast(
                                      context,
                                      count == 0
                                          ? '这些材料已经在清单里了'
                                          : '已加入 $count 项材料',
                                    );
                                  }
                                },
                              ),
                      ),
                      SizedBox(height: 12),
                      if (recipe.ingredients.isEmpty)
                        AppText('还没有记录材料。', style: T.small)
                      else
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final tileWidth =
                                constraints.maxWidth < phoneBreakpoint
                                ? constraints.maxWidth
                                : 252.0;
                            return Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final item in recipe.ingredients)
                                  SizedBox(
                                    width: tileWidth,
                                    child: _IngredientTile(item: item),
                                  ),
                              ],
                            );
                          },
                        ),
                      SizedBox(height: 30),
                      SectionLabel(text: '步骤 · STEPS'),
                      SizedBox(height: 12),
                      if (recipe.steps.isEmpty)
                        AppText('还没有记录步骤。', style: T.small)
                      else
                        for (var i = 0; i < recipe.steps.length; i++)
                          Padding(
                            padding: EdgeInsets.only(bottom: 10),
                            child: _StepTile(
                              recipeId: recipe.id,
                              index: i + 1,
                              step: recipe.steps[i],
                            ),
                          ),
                      SizedBox(height: 26),
                      AppText(
                        '创建于 ${fmtDate(recipe.createdAt)} · 更新于 ${fmtRelative(recipe.updatedAt)}',
                        style: T.tiny,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Steel.panel,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: Steel.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Steel.faint),
          SizedBox(width: 5),
          AppText(
            text,
            style: T.tiny.copyWith(color: Steel.dim, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

class _IngredientTile extends StatelessWidget {
  _IngredientTile({required this.item});

  final Ingredient item;

  @override
  Widget build(BuildContext context) {
    return SteelPanel(
      padding: EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.image != null) ...[
            SizedBox(
              width: 44,
              height: 44,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SteelImage(
                  name: item.image,
                  icon: Icons.egg_alt_outlined,
                ),
              ),
            ),
            SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppText(
                        item.name.isEmpty ? '未命名材料' : item.name,
                        style: T.bodyStrong,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (item.amount.isNotEmpty) ...[
                      SizedBox(width: 8),
                      AppText(
                        item.amount,
                        style: T.small.copyWith(
                          color: Steel.steel,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
                if (item.note.isNotEmpty) ...[
                  SizedBox(height: 3),
                  AppText(item.note, style: T.tiny),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  _StepTile({required this.recipeId, required this.index, required this.step});

  final String recipeId;
  final int index;
  final RecipeStep step;

  @override
  Widget build(BuildContext context) {
    return SteelPanel(
      padding: EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Steel.a(Steel.ember, 0.08),
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: Steel.a(Steel.ember, 0.5)),
                ),
                child: AppText(
                  '$index',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Steel.ember,
                  ),
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: AppText(
                  step.title.isEmpty ? '步骤 $index' : step.title,
                  style: T.h3,
                ),
              ),
              if (step.minutes > 0)
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TimerPage(
                          timerId: '$recipeId:${step.id}',
                          title: step.title.isEmpty ? '步骤 $index' : step.title,
                          minutes: step.minutes,
                        ),
                      ),
                    ),
                    child: TagBadge(
                      text: '${step.minutes} 分钟 · 计时',
                      color: Steel.ember,
                    ),
                  ),
                ),
            ],
          ),
          if (step.description.isNotEmpty) ...[
            SizedBox(height: 10),
            AppText(step.description, style: T.bodyStrong),
          ],
          if (step.image != null) ...[
            SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: SteelImage(name: step.image),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
