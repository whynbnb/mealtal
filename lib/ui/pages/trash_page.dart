import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../layout.dart';
import '../widgets/steel_widgets.dart';

/// 删除先落到这里；确认恢复或彻底清除。
class TrashPage extends StatelessWidget {
  const TrashPage({super.key});

  String _kindLabel(String kind) => switch (kind) {
    'recipe' => '菜谱',
    'brand' => '品牌',
    'shop' => '店铺',
    'meal' => '用餐',
    'merge' => '合并快照',
    _ => kind,
  };

  IconData _kindIcon(String kind) => switch (kind) {
    'recipe' => Icons.menu_book_rounded,
    'brand' => Icons.business_rounded,
    'shop' => Icons.storefront_rounded,
    'meal' => Icons.restaurant_menu_rounded,
    'merge' => Icons.merge_type_rounded,
    _ => Icons.delete_outline_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final entries = app.trash;

    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: 'TRASH / 回收站',
            title: '回收站',
            onBack: () => Navigator.of(context).maybePop(),
            actions: [
              SteelButton(
                label: '清空回收站',
                icon: Icons.delete_sweep_outlined,
                kind: SteelButtonKind.ghost,
                dense: true,
                onTap: entries.isEmpty
                    ? null
                    : () async {
                        final ok = await confirmAction(
                          context,
                          title: '清空回收站？',
                          message: '这些记录会彻底移除。',
                          confirmLabel: '彻底清空',
                          danger: true,
                        );
                        if (ok && context.mounted) await app.clearTrash();
                      },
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
                        '删除菜谱、品牌、店铺、用餐或合并重复记录时会先放进这里。'
                        '恢复店铺时会连同当时一起删掉的用餐记录恢复。',
                        style: T.small,
                      ),
                    ),
                    SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppText(
                          '当前 ${entries.length} 条 · 保留上限 ${app.trashLimit == 0 ? '不限' : '${app.trashLimit} 条'}',
                          style: T.tiny,
                        ),
                        for (final limit in [50, 100, 200, 500, 0])
                          SteelChip(
                            label: limit == 0 ? '不限' : '$limit 条',
                            dense: true,
                            selected: app.trashLimit == limit,
                            onTap: () => app.setTrashLimit(limit),
                          ),
                      ],
                    ),
                    SizedBox(height: 24),
                    if (entries.isEmpty)
                      EmptyState(
                        icon: Icons.restore_from_trash_rounded,
                        title: '回收站是空的',
                        hint: '删除记录后可以从这里恢复。',
                      )
                    else
                      for (final entry in entries)
                        Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: SteelPanel(
                            padding: EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Icon(
                                  _kindIcon(entry.kind),
                                  size: 18,
                                  color: Steel.ember,
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AppText(
                                        entry.label,
                                        style: T.bodyStrong,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      SizedBox(height: 3),
                                      AppText(
                                        '${_kindLabel(entry.kind)} · 删除于 ${fmtDateTime(entry.deletedAt)}',
                                        style: T.tiny,
                                      ),
                                    ],
                                  ),
                                ),
                                SteelButton(
                                  label: '恢复',
                                  icon: Icons.restore_rounded,
                                  kind: SteelButtonKind.ghost,
                                  dense: true,
                                  onTap: () => app.restoreTrash(entry.id),
                                ),
                                SizedBox(width: 6),
                                SteelIconButton(
                                  icon: Icons.delete_forever_outlined,
                                  color: Steel.red,
                                  onTap: () async {
                                    final ok = await confirmAction(
                                      context,
                                      title: '彻底删除？',
                                      message: '「${entry.label}」会从回收站移除。',
                                      confirmLabel: '彻底删除',
                                      danger: true,
                                    );
                                    if (ok && context.mounted) {
                                      await app.deleteTrashEntry(entry.id);
                                    }
                                  },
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
