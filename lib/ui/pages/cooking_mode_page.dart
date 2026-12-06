import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../data/image_store.dart';
import '../../state/app_state.dart';
import '../../state/timer_service.dart';
import '../../theme/steel_theme.dart';
import '../layout.dart';
import '../widgets/steel_widgets.dart';

/// 全屏跟着步骤做菜，步骤可勾选，分钟数直接开计时器。
class CookingModePage extends StatefulWidget {
  const CookingModePage({super.key, required this.recipeId});

  final String recipeId;

  @override
  State<CookingModePage> createState() => _CookingModePageState();
}

class _CookingModePageState extends State<CookingModePage> {
  int _index = 0;
  final Set<String> _done = <String>{};
  bool _showIngredients = false;

  void _keepAwake(bool enabled) {
    try {
      final future = enabled ? WakelockPlus.enable() : WakelockPlus.disable();
      future.catchError((_) {});
    } catch (_) {
      // 测试环境没有平台实现时忽略。
    }
  }

  @override
  void initState() {
    super.initState();
    _keepAwake(true);
  }

  @override
  void dispose() {
    _keepAwake(false);
    super.dispose();
  }

  void _move(AppState app, int delta) {
    final recipe = app.recipe(widget.recipeId);
    if (recipe == null || recipe.steps.isEmpty) return;
    final next = (_index + delta).clamp(0, recipe.steps.length - 1);
    setState(() => _index = next);
  }

  void _toggleDone(String id) {
    setState(() {
      if (!_done.add(id)) _done.remove(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final recipe = app.recipe(widget.recipeId);
    if (recipe == null) {
      return Scaffold(
        backgroundColor: Steel.bg,
        body: Center(
          child: AppText('这道菜谱已经不在了。', style: T.small),
        ),
      );
    }

    final steps = recipe.steps;
    if (steps.isEmpty) {
      return Scaffold(
        backgroundColor: Steel.bg,
        body: Column(
          children: [
            SteelTopBar(
              kicker: 'COOK / 做菜',
              title: recipe.title,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: Center(
                child: AppText('这道菜还没有步骤。', style: T.small),
              ),
            ),
          ],
        ),
      );
    }

    final step = steps[_index.clamp(0, steps.length - 1)];
    final progress = steps.isEmpty ? 0.0 : (_index + 1) / steps.length;
    final image = ImageStore.resolve(step.image);

    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: 'COOK / 做菜',
            title: recipe.title,
            onBack: () => Navigator.of(context).maybePop(),
            actions: [
              SteelButton(
                label: '材料',
                icon: Icons.list_alt_rounded,
                kind: SteelButtonKind.ghost,
                dense: true,
                onTap: () =>
                    setState(() => _showIngredients = !_showIngredients),
              ),
            ],
          ),
          Padding(
            padding: pagePadding(context, top: 14, bottom: 0),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 860),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  height: 6,
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: Steel.bgDeep,
                    color: Steel.ember,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 860),
                child: ListView(
                  padding: pagePadding(context, top: 24, bottom: 48),
                  children: [
                    SteelPanel(
                      padding: EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AppText(
                                '步骤 ${_index + 1} / ${steps.length}',
                                style: T.kickerEmber,
                              ),
                              Spacer(),
                              SteelChip(
                                label: _done.contains(step.id) ? '已完成' : '标记完成',
                                icon: _done.contains(step.id)
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                dense: true,
                                selected: _done.contains(step.id),
                                onTap: () => _toggleDone(step.id),
                              ),
                            ],
                          ),
                          SizedBox(height: 16),
                          AppText(
                            step.title.isEmpty ? '这一步' : step.title,
                            style: T.h2,
                          ),
                          if (step.description.isNotEmpty) ...[
                            SizedBox(height: 12),
                            AppText(step.description, style: T.body),
                          ],
                          if (image != null) ...[
                            SizedBox(height: 16),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: Image.file(
                                image,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ],
                          if (step.minutes > 0) ...[
                            SizedBox(height: 18),
                            SteelButton(
                              label: '${step.minutes} 分钟 · 开计时',
                              icon: Icons.timer_outlined,
                              dense: true,
                              onTap: () {
                                final title = step.title.isEmpty
                                    ? '${recipe.title} · 步骤 ${_index + 1}'
                                    : step.title;
                                TimerService.instance.start(
                                  id: '${recipe.id}:${step.id}',
                                  title: title,
                                  minutes: step.minutes,
                                );
                                toast(context, '已加入计时面板');
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    SizedBox(height: 18),
                    Row(
                      children: [
                        SteelButton(
                          label: '上一步',
                          icon: Icons.chevron_left_rounded,
                          kind: SteelButtonKind.ghost,
                          dense: true,
                          onTap: _index == 0 ? null : () => _move(app, -1),
                        ),
                        Spacer(),
                        AppText('${_done.length} / ${steps.length} 完成', style: T.tiny),
                        Spacer(),
                        SteelButton(
                          label: _index == steps.length - 1 ? '做完' : '下一步',
                          icon: _index == steps.length - 1
                              ? Icons.check_rounded
                              : Icons.chevron_right_rounded,
                          dense: true,
                          onTap: () {
                            setState(() => _done.add(step.id));
                            if (_index == steps.length - 1) {
                              Navigator.of(context).maybePop();
                            } else {
                              _move(app, 1);
                            }
                          },
                        ),
                      ],
                    ),
                    if (_showIngredients && recipe.ingredients.isNotEmpty) ...[
                      SizedBox(height: 24),
                      SectionLabel(text: '材料 · INGREDIENTS'),
                      SizedBox(height: 10),
                      SteelPanel(
                        padding: EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final ingredient in recipe.ingredients)
                              Padding(
                                padding: EdgeInsets.symmetric(vertical: 5),
                                child: AppText(
                                  [
                                    ingredient.name,
                                    ingredient.amount,
                                    ingredient.note,
                                  ].where((e) => e.trim().isNotEmpty).join(' · '),
                                  style: T.small,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    SizedBox(height: 20),
                    SectionLabel(text: '全部步骤 · STEPS'),
                    SizedBox(height: 10),
                    SteelPanel(
                      padding: EdgeInsets.all(12),
                      child: Column(
                        children: [
                          for (var i = 0; i < steps.length; i++)
                            Padding(
                              padding: EdgeInsets.only(bottom: 6),
                              child: HoverPanel(
                                selected: i == _index,
                                onTap: () => setState(() => _index = i),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _done.contains(steps[i].id)
                                          ? Icons.check_circle_rounded
                                          : Icons.radio_button_unchecked_rounded,
                                      size: 16,
                                      color: _done.contains(steps[i].id)
                                          ? Steel.green
                                          : Steel.faint,
                                    ),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: AppText(
                                        steps[i].title.isEmpty
                                            ? '步骤 ${i + 1}'
                                            : steps[i].title,
                                        style: T.small,
                                      ),
                                    ),
                                    if (steps[i].minutes > 0)
                                      AppText(
                                        '${steps[i].minutes}m',
                                        style: T.tiny,
                                      ),
                                  ],
                                ),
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
