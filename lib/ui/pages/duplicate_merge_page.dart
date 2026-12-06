import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../layout.dart';
import '../widgets/steel_widgets.dart';

/// 找出名字相近的菜谱 / 品牌 / 店铺，人工确认后合并。
class DuplicateMergePage extends StatelessWidget {
  const DuplicateMergePage({super.key});

  String _kindLabel(String kind) => switch (kind) {
    'shop' => '店铺',
    'recipe' => '菜谱',
    'brand' => '品牌',
    _ => kind,
  };

  IconData _kindIcon(String kind) => switch (kind) {
    'shop' => Icons.storefront_rounded,
    'recipe' => Icons.menu_book_rounded,
    'brand' => Icons.business_rounded,
    _ => Icons.merge_type_rounded,
  };

  String _name(AppState app, String kind, String id) => switch (kind) {
    'shop' => app.shop(id)?.name ?? id,
    'recipe' => app.recipe(id)?.title ?? id,
    'brand' => app.brand(id)?.name ?? id,
    _ => id,
  };

  Future<int> _runMerge(AppState app, DuplicateGroup group) async => switch (
    group.kind
  ) {
    'shop' => await app.mergeShops(group.ids.first, group.ids.skip(1)),
    'recipe' => await app.mergeRecipes(group.ids.first, group.ids.skip(1)),
    'brand' => await app.mergeBrands(group.ids.first, group.ids.skip(1)),
    _ => 0,
  };

  Future<void> _merge(BuildContext context, DuplicateGroup group) async {
    final app = context.read<AppState>();
    final ok = await confirmAction(
      context,
      title: '合并重复${_kindLabel(group.kind)}？',
      message: '保留「${_name(app, group.kind, group.ids.first)}」，'
          '其余记录会被移除；合并前的快照会放进回收站。',
      confirmLabel: '合并',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    final count = await _runMerge(app, group);
    if (context.mounted) toast(context, '已合并 $count 条重复记录');
  }

  Future<void> _mergeAll(BuildContext context, List<DuplicateGroup> groups) async {
    final app = context.read<AppState>();
    final ok = await confirmAction(
      context,
      title: '合并全部重复组？',
      message: '共 ${groups.length} 组。每组都会先留一份快照到回收站。',
      confirmLabel: '全部合并',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    var total = 0;
    for (final group in groups) {
      total += await _runMerge(app, group);
    }
    if (context.mounted) toast(context, '已合并 $total 条重复记录');
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final groups = app.duplicateGroups();

    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: 'MERGE / 重复合并',
            title: '重复数据',
            onBack: () => Navigator.of(context).maybePop(),
            actions: [
              SteelButton(
                label: '合并全部',
                icon: Icons.merge_type_rounded,
                kind: SteelButtonKind.ghost,
                dense: true,
                onTap: groups.isEmpty ? null : () => _mergeAll(context, groups),
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 820),
                child: ListView(
                  padding: pagePadding(context, top: 24, bottom: 56),
                  children: [
                    SteelPanel(
                      padding: EdgeInsets.all(16),
                      child: AppText(
                        '按名称检测相似的菜谱、品牌和店铺。合并时保留第一项，'
                        '把菜品、标签、图片、价格覆盖与历史用餐合并过去。',
                        style: T.small,
                      ),
                    ),
                    SizedBox(height: 24),
                    if (groups.isEmpty)
                      EmptyState(
                        icon: Icons.merge_type_rounded,
                        title: '没发现重复记录',
                        hint: '名字相同或很接近的菜谱、品牌、店铺会出现在这里。',
                      )
                    else
                      for (final group in groups)
                        Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: SteelPanel(
                            padding: EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      _kindIcon(group.kind),
                                      size: 17,
                                      color: Steel.ember,
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: AppText(
                                        '${_kindLabel(group.kind)} · ${group.label}',
                                        style: T.bodyStrong,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    SteelButton(
                                      label: '合并到第一项',
                                      icon: Icons.merge_type_rounded,
                                      dense: true,
                                      onTap: () => _merge(context, group),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 10),
                                for (var i = 0; i < group.ids.length; i++)
                                  Padding(
                                    padding: EdgeInsets.only(bottom: 4),
                                    child: AppText(
                                      '${i == 0 ? '保留' : '合并'}：'
                                      '${_name(app, group.kind, group.ids[i])} · '
                                      '相似度 ${(group.scores[i] * 100).round()}%',
                                      style: T.small.copyWith(
                                        color: i == 0 ? Steel.ember : Steel.dim,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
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
