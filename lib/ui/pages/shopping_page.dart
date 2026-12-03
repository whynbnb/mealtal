import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../widgets/steel_widgets.dart';

class ShoppingPage extends StatelessWidget {
  const ShoppingPage({super.key});

  Future<void> _add(BuildContext context) async {
    final name = TextEditingController();
    final amount = TextEditingController();
    final note = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      barrierColor: Steel.a(Colors.black, 0.66),
      builder: (_) => Dialog(
        backgroundColor: Steel.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: Steel.lineHi),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('添加一项', style: T.h2),
                const SizedBox(height: 16),
                SteelField(
                  label: '名称',
                  controller: name,
                  hint: '例如：牛腩',
                  autofocus: true,
                ),
                const SizedBox(height: 12),
                SteelField(
                  label: '用量',
                  controller: amount,
                  hint: '例如：800g',
                ),
                const SizedBox(height: 12),
                SteelField(
                  label: '备注',
                  controller: note,
                  hint: '选填',
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    SteelButton(
                      label: '取消',
                      kind: SteelButtonKind.ghost,
                      dense: true,
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                    const Spacer(),
                    SteelButton(
                      label: '添加',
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
    final text = name.text.trim();
    if (!context.mounted || result != true || text.isEmpty) {
      name.dispose();
      amount.dispose();
      note.dispose();
      return;
    }
    final app = context.read<AppState>();
    await app.saveShoppingList(
      app.shoppingList.withItems([
        ...app.shoppingList.items,
        ShoppingItem(
          name: text,
          amount: amount.text.trim(),
          note: note.text.trim(),
          recipe: '手动添加',
        ),
      ]),
    );
    name.dispose();
    amount.dispose();
    note.dispose();
  }

  Widget _row(BuildContext context, ShoppingItem item) {
    final app = context.read<AppState>();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => app.saveShoppingList(
                app.shoppingList.withItems([
                  for (final current in app.shoppingList.items)
                    current.id == item.id
                        ? current.withChecked(!current.checked)
                        : current,
                ]),
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 1, right: 10),
                child: Icon(
                  item.checked
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 19,
                  color: item.checked ? Steel.faint : Steel.ember,
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: T.bodyStrong.copyWith(
                    fontSize: 13,
                    color: item.checked ? Steel.faint : Steel.text,
                    decoration: item.checked
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    if (item.amount.isNotEmpty) item.amount,
                    if (item.note.isNotEmpty) item.note,
                    if (item.recipe.isNotEmpty) '#${item.recipe}',
                  ].join(' · '),
                  style: T.tiny,
                ),
              ],
            ),
          ),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => app.saveShoppingList(
                app.shoppingList.withItems([
                  for (final current in app.shoppingList.items)
                    if (current.id != item.id) current,
                ]),
              ),
              child: const Padding(
                padding: EdgeInsets.only(left: 8, top: 1),
                child: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: Steel.faint,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final items = app.shoppingList.items;
    final pending = items.where((item) => !item.checked).toList();
    final bought = items.where((item) => item.checked).toList();

    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: 'SHOPPING / 购物清单',
            title: '买点什么',
            onBack: () => Navigator.of(context).maybePop(),
            actions: [
              SteelButton(
                label: '清空已买',
                icon: Icons.delete_sweep_outlined,
                kind: SteelButtonKind.ghost,
                dense: true,
                onTap: bought.isEmpty
                    ? null
                    : () => app.saveShoppingList(
                        app.shoppingList.withItems(pending),
                      ),
              ),
              SteelButton(
                label: '添加',
                icon: Icons.add_rounded,
                dense: true,
                onTap: () => _add(context),
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 64),
                  children: [
                    SteelPanel(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        '在菜谱详情点「加入购物清单」就能把材料带进来；同名材料不会重复添加。'
                        '还剩 ${app.shoppingList.remaining} 项没买。',
                        style: T.small,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (items.isEmpty)
                      EmptyState(
                        icon: Icons.shopping_basket_outlined,
                        title: '清单还是空的',
                        hint: '从菜谱里加材料，或者点右上角「添加」自己写一项。',
                      )
                    else ...[
                      SectionLabel(
                        text: '待买 · TO BUY',
                        trailing: Text('${pending.length} 项', style: T.tiny),
                      ),
                      const SizedBox(height: 8),
                      SteelPanel(
                        padding: const EdgeInsets.all(14),
                        child: pending.isEmpty
                            ? Text('都买齐了。', style: T.small)
                            : Column(
                                children: [
                                  for (final item in pending)
                                    _row(context, item),
                                ],
                              ),
                      ),
                      if (bought.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        SectionLabel(
                          text: '已买 · BOUGHT',
                          trailing: Text('${bought.length} 项', style: T.tiny),
                        ),
                        const SizedBox(height: 8),
                        SteelPanel(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              for (final item in bought) _row(context, item),
                            ],
                          ),
                        ),
                      ],
                    ],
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
