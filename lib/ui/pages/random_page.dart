import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../state/dice.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../widgets/steel_image.dart';
import '../widgets/steel_widgets.dart';
import 'meal_edit_page.dart';
import 'recipe_detail_page.dart';
import 'shop_detail_page.dart';

/// 今天吃什么：先摇模式，再摇店铺 / 菜品 / 菜谱。
class RandomPage extends StatefulWidget {
  const RandomPage({super.key});

  @override
  State<RandomPage> createState() => _RandomPageState();
}

class _RandomPageState extends State<RandomPage> {
  static const List<double> _presetBudgets = [15, 25, 35, 50, 80];

  DiceMode _mode = DiceMode.surprise;
  final TextEditingController _budget = TextEditingController();
  final Set<String> _tags = <String>{};

  DicePick? _pick;
  bool _rolling = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _started) return;
      _started = true;
      final app = context.read<AppState>();
      if (DiceEngine(app).candidateCount(_mode, _tags) > 0) _roll();
    });
  }

  @override
  void dispose() {
    _budget.dispose();
    super.dispose();
  }

  double get _budgetValue {
    final value = double.tryParse(_budget.text.trim()) ?? 0;
    return value < 0 ? 0 : value;
  }

  DiceRequest get _request => DiceRequest(
    mode: _mode,
    budget: _mode == DiceMode.cook ? 0 : _budgetValue,
    tags: _tags,
  );

  Future<void> _roll() async {
    if (_rolling) return;
    final engine = DiceEngine(context.read<AppState>());
    final request = _request;
    final first = engine.roll(request, avoid: _pick?.fingerprint);
    if (first == null) {
      toast(context, _emptyHint());
      return;
    }

    setState(() => _rolling = true);
    var preview = first;
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 65));
      if (!mounted) return;
      final next = engine.roll(request, avoid: preview.fingerprint);
      if (next != null) preview = next;
      setState(() => _pick = preview);
    }
    if (!mounted) return;
    setState(() {
      _pick = preview;
      _rolling = false;
    });
  }

  String _emptyHint() {
    final tags = _tags.isEmpty ? '' : '标签 ${_tags.map((t) => '#$t').join(' ')}';
    final budget = _budgetValue > 0 ? '预算 ¥${fmtMoneyShort(_budgetValue)}' : '';
    final filters = [tags, budget].where((e) => e.isNotEmpty).join('、');
    switch (_mode) {
      case DiceMode.cook:
        return filters.isEmpty
            ? '菜谱库还是空的，先记一道拿手菜'
            : '没有符合 $filters 的菜谱，换个标签试试';
      case DiceMode.delivery:
        return filters.isEmpty
            ? '没有可点外卖的店，先去添加一家'
            : '没有符合 $filters 的外卖店，放宽一点试试';
      case DiceMode.dineIn:
        return filters.isEmpty
            ? '没有可以下馆子的店，先去添加一家'
            : '没有符合 $filters 的堂食店，放宽一点试试';
      case DiceMode.surprise:
        return filters.isEmpty ? '菜谱和店铺都还是空的' : '没有符合 $filters 的候选，放宽一点试试';
    }
  }

  void _pickTag(String tag) {
    setState(() {
      if (_tags.contains(tag)) {
        _tags.remove(tag);
      } else {
        _tags.add(tag);
      }
    });
  }

  void _applyBudget(double value) {
    setState(() {
      _budget.text = value <= 0 ? '' : fmtMoneyShort(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final pick = _pick;

    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: 'DICE / 随机决定',
            title: '今天吃什么',
            onBack: () => Navigator.of(context).maybePop(),
            actions: [
              SteelButton(
                label: _rolling ? '正在摇…' : '摇一次',
                icon: Icons.casino_rounded,
                dense: true,
                onTap: _rolling ? null : _roll,
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 64),
                  children: [
                    _controls(app),
                    const SizedBox(height: 24),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 140),
                      child: pick == null
                          ? _placeholder()
                          : (pick.isCook
                                ? _cookCard(pick, key: ValueKey(pick.fingerprint))
                                : _shopCard(
                                    pick,
                                    key: ValueKey(pick.fingerprint),
                                  )),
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

  Widget _controls(AppState app) {
    return SteelPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('模式', style: T.kicker),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final mode in DiceMode.values)
                SteelChip(
                  label: mode.label,
                  icon: switch (mode) {
                    DiceMode.surprise => Icons.casino_rounded,
                    DiceMode.delivery => Icons.delivery_dining_rounded,
                    DiceMode.dineIn => Icons.storefront_rounded,
                    DiceMode.cook => Icons.soup_kitchen_rounded,
                  },
                  selected: _mode == mode,
                  onTap: () => setState(() => _mode = mode),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Text('价格目标', style: T.kicker),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 132,
                child: SteelField(
                  controller: _budget,
                  hint: '不限',
                  prefixText: '¥ ',
                  dense: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              SteelChip(
                label: '不限',
                dense: true,
                selected: _budgetValue <= 0,
                onTap: () => _applyBudget(0),
              ),
              for (final value in _presetBudgets)
                SteelChip(
                  label: '¥${fmtMoneyShort(value)}',
                  dense: true,
                  selected: _budgetValue == value,
                  onTap: () => _applyBudget(value),
                ),
            ],
          ),
          if (_mode == DiceMode.cook) ...[
            const SizedBox(height: 6),
            Text('做饭模式不计价格，预算只在摇外卖或下馆子时生效。', style: T.tiny),
          ],
          const SizedBox(height: 18),
          Text('标签', style: T.kicker),
          const SizedBox(height: 8),
          if (app.allTags.isEmpty)
            Text('还没有标签。给菜谱、店铺或品牌加上标签，就能按标签随机。', style: T.tiny)
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in app.allTags)
                  SteelChip(
                    label: '#$tag',
                    dense: true,
                    selected: _tags.contains(tag),
                    onTap: () => _pickTag(tag),
                  ),
              ],
            ),
          if (_tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '命中任一标签即可 · 已选 ${_tags.map((t) => '#$t').join(' ')}',
              style: T.tiny,
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              SteelButton(
                label: _rolling ? '正在摇…' : '摇一次',
                icon: Icons.casino_rounded,
                onTap: _rolling ? null : _roll,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '随缘会先随机挑模式（外卖 / 下馆子 / 做饭）。设了预算时，只摇外卖和下馆子。',
                  style: T.tiny,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _placeholder() {
    return EmptyState(
      key: const ValueKey('empty'),
      icon: Icons.casino_rounded,
      title: '还没摇',
      hint: '选好模式、价格目标和标签，点一下「摇一次」。',
    );
  }

  Widget _cookCard(DicePick pick, {Key? key}) {
    final recipe = pick.recipe!;
    return SteelPanel(
      key: key,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 200,
              width: double.infinity,
              child: SteelImage(
                name: recipe.cover,
                icon: Icons.local_dining_rounded,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('今天开火', style: T.kickerEmber),
          const SizedBox(height: 6),
          Text(recipe.title, style: T.h2),
          const SizedBox(height: 6),
          Text(
            recipe.summary.isEmpty
                ? '${recipe.ingredients.length} 种材料 · ${recipe.steps.length} 个步骤'
                : recipe.summary,
            style: T.small,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (recipe.tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final tag in recipe.tags) TagBadge(text: tag)],
            ),
          ],
          if (pick.tagsHit.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('命中 ${pick.tagsHit.map((t) => '#$t').join(' ')}', style: T.tiny),
          ],
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SteelButton(
                label: '看菜谱',
                icon: Icons.menu_book_rounded,
                dense: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => RecipeDetailPage(recipeId: recipe.id),
                  ),
                ),
              ),
              SteelButton(
                label: '换一个',
                icon: Icons.casino_rounded,
                kind: SteelButtonKind.ghost,
                dense: true,
                onTap: _rolling ? null : _roll,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _shopCard(DicePick pick, {Key? key}) {
    final shop = pick.shop!;
    final brand = context.read<AppState>().brand(shop.brandId);
    final channelLabel = pick.mode == DiceMode.delivery ? '外卖' : '下馆子';

    return SteelPanel(
      key: key,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('今天就吃这家 · $channelLabel', style: T.kickerEmber),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(shop.name, style: T.h2)),
              if (pick.tagsHit.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  pick.tagsHit.map((t) => '#$t').join(' '),
                  style: T.tiny,
                ),
              ],
            ],
          ),
          if (brand != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(brand.name, style: T.tiny),
            ),
          if (shop.address.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(shop.address, style: T.small),
            ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Steel.bgDeep,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Steel.line),
            ),
            child: Column(
              children: [
                for (final dish in pick.dishes)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            dish.qty > 1
                                ? '${dish.name} ×${dish.qty}'
                                : dish.name,
                            style: T.small.copyWith(color: Steel.text),
                          ),
                        ),
                        Text(
                          '¥${fmtMoneyShort(dish.subtotal)}',
                          style: T.mono,
                        ),
                      ],
                    ),
                  ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Divider(height: 1, color: Steel.line),
                ),
                Row(
                  children: [
                    Text('合计', style: T.kicker),
                    const Spacer(),
                    Text(
                      '¥${fmtMoneyShort(pick.total)}',
                      style: T.bodyStrong.copyWith(fontSize: 16),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (pick.budget > 0) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  pick.overBudget
                      ? Icons.trending_up_rounded
                      : Icons.adjust_rounded,
                  size: 13,
                  color: pick.overBudget ? Steel.red : Steel.faint,
                ),
                const SizedBox(width: 6),
                Text(
                  pick.overBudget
                      ? '目标 ¥${fmtMoneyShort(pick.budget)} · 这份最低也要 ¥${fmtMoneyShort(pick.total)}，超了 ¥${fmtMoneyShort(pick.total - pick.budget)}'
                      : '目标 ¥${fmtMoneyShort(pick.budget)} · 还差 ¥${fmtMoneyShort(pick.budget - pick.total)}',
                  style: T.tiny.copyWith(
                    color: pick.overBudget ? Steel.red : Steel.faint,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SteelButton(
                label: '记一顿',
                icon: Icons.receipt_long_rounded,
                dense: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MealEditPage(
                      shop: shop,
                      initialChannel: pick.mode == DiceMode.delivery
                          ? MealChannel.delivery
                          : MealChannel.dineIn,
                      initialItems: [
                        for (final dish in pick.dishes)
                          MealItem(
                            dishId: dish.dishId,
                            name: dish.name,
                            price: dish.price,
                            qty: dish.qty,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              SteelButton(
                label: '看店铺',
                icon: Icons.storefront_rounded,
                kind: SteelButtonKind.ghost,
                dense: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ShopDetailPage(shopId: shop.id),
                  ),
                ),
              ),
              SteelButton(
                label: '换一个',
                icon: Icons.casino_rounded,
                kind: SteelButtonKind.ghost,
                dense: true,
                onTap: _rolling ? null : _roll,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
