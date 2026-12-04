import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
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

  Future<void> _merge(BuildContext context, DuplicateGroup group) async {
    final app = context.read<AppState>();
    final ok = await confirmAction(
      context,
      title: '合并重复${_kindLabel(group.kind)}？',
      message: '保留「${_name(app, group.kind, group.ids.first)}」，'
          '其余记录会被移除，菜单与历史用餐会尽量保留到这条记录上。',
      confirmLabel: '合并',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    final count = switch (group.kind) {
      'shop' => await app.mergeShops(group.ids.first, group.ids.skip(1)),
      'recipe' => await app.mergeRecipes(group.ids.first, group.ids.skip(1)),
      'brand' => await app.mergeBrands(group.ids.first, group.ids.skip(1)),
      _ => 0,
    };
    if (context.mounted) toast(context, '已合并 $count 条重复记录');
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
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 820),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(24, 24, 24, 56),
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
                                    AppText(
                                      '${_kindLabel(group.kind)} · ${group.label}',
                                      style: T.bodyStrong,
                                    ),
                                    Spacer(),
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
                                      '${_name(app, group.kind, group.ids[i])}',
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
