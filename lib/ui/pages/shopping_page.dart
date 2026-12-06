import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../layout.dart';
import '../widgets/steel_widgets.dart';

/// 添加购物项的弹窗自己管理输入框生命周期，避免退场动画期间控制器已被释放。
class _ShoppingItemDialog extends StatefulWidget {
  const _ShoppingItemDialog();

  @override
  State<_ShoppingItemDialog> createState() => _ShoppingItemDialogState();
}

class _ShoppingItemDialogState extends State<_ShoppingItemDialog> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _unit = TextEditingController();
  final TextEditingController _quantity = TextEditingController();
  final TextEditingController _category = TextEditingController();
  final TextEditingController _store = TextEditingController();
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _unit.dispose();
    _quantity.dispose();
    _category.dispose();
    _store.dispose();
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _name.text.trim();
    if (text.isEmpty) return;
    Navigator.of(context).pop(
      ShoppingItem(
        name: text,
        amount: _amount.text.trim(),
        unit: _unit.text.trim(),
        quantity: double.tryParse(_quantity.text.trim()) ?? 0,
        category: _category.text.trim().isEmpty ? '其他' : _category.text.trim(),
        store: _store.text.trim(),
        note: _note.text.trim(),
        recipe: '手动添加',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Steel.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Steel.lineHi),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 420, maxHeight: 700),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppText('添加一项', style: T.h2),
              SizedBox(height: 16),
              SteelField(
                label: '名称',
                controller: _name,
                hint: '例如：牛腩',
                autofocus: true,
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: SteelField(
                      label: '数量',
                      controller: _quantity,
                      hint: '例如：2',
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: SteelField(
                      label: '单位',
                      controller: _unit,
                      hint: '个 / g',
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              SteelField(label: '用量说明', controller: _amount, hint: '例如：800g'),
              SizedBox(height: 12),
              SteelField(
                label: '分类',
                controller: _category,
                hint: '蔬菜 / 肉类 / 调料',
              ),
              SizedBox(height: 12),
              SteelField(label: '购买地点', controller: _store, hint: '选填'),
              SizedBox(height: 12),
              SteelField(label: '备注', controller: _note, hint: '选填'),
              SizedBox(height: 20),
              Row(
                children: [
                  SteelButton(
                    label: '取消',
                    kind: SteelButtonKind.ghost,
                    dense: true,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  Spacer(),
                  SteelButton(label: '添加', dense: true, onTap: _submit),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShoppingPage extends StatelessWidget {
  ShoppingPage({super.key});

  Future<void> _add(BuildContext context) async {
    final item = await showDialog<ShoppingItem>(
      context: context,
      barrierColor: Steel.a(Colors.black, 0.66),
      builder: (_) => const _ShoppingItemDialog(),
    );
    if (!context.mounted || item == null) return;
    await context.read<AppState>().addShoppingItem(item);
  }

  Map<String, List<ShoppingItem>> _group(List<ShoppingItem> items) {
    final groups = <String, List<ShoppingItem>>{};
    for (final item in items) {
      groups.putIfAbsent(item.group, () => <ShoppingItem>[]).add(item);
    }
    final keys = groups.keys.toList()..sort();
    return {for (final key in keys) key: groups[key]!};
  }

  Widget _groupRows(BuildContext context, List<ShoppingItem> items) {
    final groups = _group(items);
    if (groups.isEmpty) return AppText('这里空着。', style: T.small);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in groups.entries) ...[
          AppText(entry.key, style: T.kicker.copyWith(color: Steel.ember)),
          SizedBox(height: 6),
          for (final item in entry.value) _row(context, item),
          SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _row(BuildContext context, ShoppingItem item) {
    final app = context.read<AppState>();
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 5),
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
                padding: EdgeInsets.only(top: 1, right: 10),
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
                AppText(
                  item.name,
                  style: T.bodyStrong.copyWith(
                    fontSize: 13,
                    color: item.checked ? Steel.faint : Steel.text,
                    decoration: item.checked
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                SizedBox(height: 3),
                AppText(
                  [
                    if (item.amountLabel.isNotEmpty) item.amountLabel,
                    if (item.store.isNotEmpty) item.store,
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
              child: Padding(
                padding: EdgeInsets.only(left: 8, top: 1),
                child: Icon(Icons.close_rounded, size: 16, color: Steel.faint),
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
                constraints: BoxConstraints(maxWidth: 820),
                child: ListView(
                  padding: pagePadding(context, top: 22, bottom: 64),
                  children: [
                    SteelPanel(
                      padding: EdgeInsets.all(16),
                      child: AppText(
                        '在菜谱详情点「加入购物清单」就能把材料带进来；同名材料不会重复添加。'
                        '还剩 ${app.shoppingList.remaining} 项没买。',
                        style: T.small,
                      ),
                    ),
                    SizedBox(height: 24),
                    if (items.isEmpty)
                      EmptyState(
                        icon: Icons.shopping_basket_outlined,
                        title: '清单还是空的',
                        hint: '从菜谱里加材料，或者点右上角「添加」自己写一项。',
                      )
                    else ...[
                      SectionLabel(
                        text: '待买 · TO BUY',
                        trailing: AppText('${pending.length} 项', style: T.tiny),
                      ),
                      SizedBox(height: 8),
                      SteelPanel(
                        padding: EdgeInsets.all(14),
                        child: pending.isEmpty
                            ? AppText('都买齐了。', style: T.small)
                            : _groupRows(context, pending),
                      ),
                      if (bought.isNotEmpty) ...[
                        SizedBox(height: 24),
                        SectionLabel(
                          text: '已买 · BOUGHT',
                          trailing: AppText(
                            '${bought.length} 项',
                            style: T.tiny,
                          ),
                        ),
                        SizedBox(height: 8),
                        SteelPanel(
                          padding: EdgeInsets.all(14),
                          child: _groupRows(context, bought),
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
