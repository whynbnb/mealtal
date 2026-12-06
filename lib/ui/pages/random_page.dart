import 'package:mealtal/l10n/app_text.dart';

import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../state/dice.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../layout.dart';
import '../widgets/steel_image.dart';
import '../widgets/steel_widgets.dart';
import 'meal_edit_page.dart';
import 'recipe_detail_page.dart';
import 'shop_detail_page.dart';

/// 今天吃什么：先摇模式，再摇店铺 / 菜品 / 菜谱。
class RandomPage extends StatefulWidget {
  RandomPage({super.key});

  @override
  State<RandomPage> createState() => _RandomPageState();
}

class _RandomPageState extends State<RandomPage> {
  static List<double> _presetBudgets = [15, 25, 35, 50, 80];

  final Set<DiceMode> _modes = {...DiceMode.values};
  final TextEditingController _budget = TextEditingController();
  DiceMode? _locked;
  bool _rollingMode = false;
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
      if (DiceEngine(app).candidateCount(_modes, _tags) > 0) _roll();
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
    modes: _locked == null ? Set<DiceMode>.unmodifiable(_modes) : {_locked!},
    budget: _budgetValue,
    tags: _tags,
    blocked: context.read<AppState>().blockedPicks,
  );

  /// 先帮我决定方式：从勾选的模式里随机一个，不立刻摇内容。
  Future<void> _decideMode() async {
    if (_rolling || _rollingMode) return;
    final modes = _modes.toList();
    if (modes.isEmpty) return;
    final target = modes[Random().nextInt(modes.length)];
    setState(() => _rollingMode = true);
    for (var step = 0; step < 7; step++) {
      await Future<void>.delayed(Duration(milliseconds: 60));
      if (!mounted) return;
      setState(() => _locked = modes[step % modes.length]);
    }
    if (!mounted) return;
    setState(() {
      _locked = target;
      _rollingMode = false;
    });
  }

  Future<void> _roll() async {
    if (_rolling || _rollingMode) return;
    final app = context.read<AppState>();
    final engine = DiceEngine(app);
    final request = _request;
    final pick = engine.roll(request, avoid: _pick?.fingerprint);
    if (pick == null) {
      toast(context, _emptyHint());
      return;
    }

    // 摇的时候只转进度，不预先切换结果卡：不同结果图片高度不同，预切换会闪。
    setState(() => _rolling = true);
    await Future<void>.delayed(Duration(milliseconds: 460));
    if (!mounted) return;
    setState(() {
      _pick = pick;
      _rolling = false;
    });
    await app.addDiceHistory(pick.toHistory());
  }

  Future<void> _dislikeCurrent() async {
    final pick = _pick;
    if (pick == null) return;
    final app = context.read<AppState>();
    final nextBlocked = {...app.blockedPicks, pick.fingerprint};
    if (DiceEngine(app).candidateCount(_modes, _tags, blocked: nextBlocked) ==
        0) {
      toast(context, '没有其他候选了，先清除「不想吃」再摇');
      return;
    }
    await app.addBlockedPick(pick.fingerprint);
    await _roll();
  }

  String _emptyHint() {
    final tags = _tags.isEmpty ? '' : '标签 ${_tags.map((t) => '#$t').join(' ')}';
    final budget = _budgetValue > 0 ? '预算 ¥${fmtMoneyShort(_budgetValue)}' : '';
    final filters = [tags, budget].where((e) => e.isNotEmpty).join('、');
    final modes = _modes.map((mode) => mode.label).join(' / ');
    return filters.isEmpty
        ? '$modes 里还没有可摇的内容，先去添加菜谱或店铺'
        : '$modes 里没有符合 $filters 的候选，放宽一点试试';
  }

  void _selectAllModes() => setState(() {
    _modes
      ..clear()
      ..addAll(DiceMode.values);
    _locked = null;
  });

  void _toggleMode(DiceMode mode) {
    if (_modes.contains(mode) && _modes.length == 1) {
      toast(context, '至少保留一个模式');
      return;
    }
    setState(() {
      if (_modes.contains(mode)) {
        _modes.remove(mode);
      } else {
        _modes.add(mode);
      }
      // 候选变了，之前定的方式作废，下次重新随机。
      _locked = null;
    });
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
    final shownMode = _locked ?? pick?.mode;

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
                constraints: BoxConstraints(maxWidth: 920),
                child: ListView(
                  padding: pagePadding(context, top: 22, bottom: 64),
                  children: [
                    _controls(app, shownMode),
                    SizedBox(height: 24),
                    AnimatedSize(
                      duration: Duration(milliseconds: 200),
                      alignment: Alignment.topCenter,
                      child: AnimatedSwitcher(
                        duration: Duration(milliseconds: 160),
                        child: _rolling
                            ? _rollingCard()
                            : pick == null
                            ? _placeholder()
                            : (pick.isCook
                                  ? _cookCard(
                                      pick,
                                      key: ValueKey(pick.fingerprint),
                                    )
                                  : _shopCard(
                                      pick,
                                      key: ValueKey(pick.fingerprint),
                                    )),
                      ),
                    ),
                    SizedBox(height: 24),
                    _history(app),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _history(AppState app) {
    final entries = app.diceHistory;
    if (entries.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(
          text: '最近摇到 · HISTORY',
          trailing: Wrap(
            spacing: 6,
            children: [
              if (app.blockedPicks.isNotEmpty)
                SteelButton(
                  label: '清除不想吃',
                  kind: SteelButtonKind.ghost,
                  dense: true,
                  onTap: () => app.clearBlockedPicks(),
                ),
              SteelButton(
                label: '清空',
                kind: SteelButtonKind.ghost,
                dense: true,
                onTap: () => app.clearDiceHistory(),
              ),
            ],
          ),
        ),
        SizedBox(height: 10),
        SteelPanel(
          padding: EdgeInsets.all(12),
          child: Column(
            children: [
              for (final entry in entries.take(8))
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.history_rounded, size: 15, color: Steel.faint),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              '${entry.mode} · ${entry.title}',
                              style: T.small,
                            ),
                            if (entry.detail.isNotEmpty)
                              AppText(
                                entry.detail,
                                style: T.tiny,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            if (entry.tagsHit.isNotEmpty)
                              AppText(
                                entry.tagsHit.map((tag) => '#$tag').join(' '),
                                style: T.tiny.copyWith(color: Steel.ember),
                              ),
                          ],
                        ),
                      ),
                      AppText(
                        entry.total > 0
                            ? fmtMoney(entry.total)
                            : fmtDate(entry.createdAt),
                        style: T.tiny,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _controls(AppState app, DiceMode? shownMode) {
    final phone = isPhoneWidth(context);
    final modeLabel = shownMode?.label ?? '';
    final decideLabel = _rollingMode
        ? '正在换一个方式…'
        : _locked != null
        ? '方式定了，点「摇一次」摇具体吃什么'
        : '上次摇到了 $modeLabel，再摇一次会重新随机方式';
    final decideButton = SteelButton(
      label: '换方式',
      icon: Icons.casino_rounded,
      kind: SteelButtonKind.ghost,
      dense: true,
      expand: phone,
      onTap: _rolling || _rollingMode ? null : _decideMode,
    );
    return SteelPanel(
      padding: EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppText('模式 · 可多选', style: T.kicker),
              Spacer(),
              SteelChip(
                label: '全选',
                icon: Icons.done_all_rounded,
                dense: true,
                selected: false,
                onTap: _selectAllModes,
              ),
            ],
          ),
          SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final mode in DiceMode.values)
                SteelChip(
                  label: mode.label,
                  icon: switch (mode) {
                    DiceMode.delivery => Icons.delivery_dining_rounded,
                    DiceMode.dineIn => Icons.storefront_rounded,
                    DiceMode.cook => Icons.soup_kitchen_rounded,
                  },
                  selected: _modes.contains(mode),
                  animate: false,
                  onTap: () => _toggleMode(mode),
                ),
            ],
          ),
          SizedBox(height: 8),
          InfoHint(message: '勾选几个模式，就只在这些模式里决定方式。'),
          if (shownMode != null) ...[
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Steel.a(Steel.gold, 0.06),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Steel.a(Steel.gold, 0.3)),
              ),
              child: phone
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AppText('这次方式', style: T.kicker),
                            SizedBox(width: 8),
                            AnimatedSwitcher(
                              duration: Duration(milliseconds: 90),
                              child: TagBadge(
                                key: ValueKey(shownMode.name),
                                text: shownMode.label,
                                color: Steel.gold,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 7),
                        AppText(decideLabel, style: T.tiny),
                        SizedBox(height: 10),
                        decideButton,
                      ],
                    )
                  : Row(
                      children: [
                        AppText('这次方式', style: T.kicker),
                        SizedBox(width: 8),
                        AnimatedSwitcher(
                          duration: Duration(milliseconds: 90),
                          child: TagBadge(
                            key: ValueKey(shownMode.name),
                            text: shownMode.label,
                            color: Steel.gold,
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(child: AppText(decideLabel, style: T.tiny)),
                        decideButton,
                      ],
                    ),
            ),
          ],
          SizedBox(height: 18),
          AppText('价格目标', style: T.kicker),
          SizedBox(height: 8),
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
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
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
          if (_budgetValue > 0 && _modes.contains(DiceMode.cook)) ...[
            SizedBox(height: 6),
            InfoHint(message: '设了价格目标时，做饭会优先摇有价格的菜谱；没设价的菜谱不影响预算。'),
          ],
          SizedBox(height: 18),
          AppText('标签', style: T.kicker),
          SizedBox(height: 8),
          if (app.allTags.isEmpty)
            InfoHint(message: '还没有标签。给菜谱、店铺或品牌加上标签，就能按标签随机。')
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
            SizedBox(height: 8),
            AppText(
              '命中任一标签即可 · 已选 ${_tags.map((t) => '#$t').join(' ')}',
              style: T.tiny,
            ),
          ],
          SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SteelButton(
                label: _rollingMode ? '正在选…' : '随缘 · 帮我决定方式',
                icon: Icons.casino_rounded,
                kind: SteelButtonKind.ghost,
                onTap: _rolling || _rollingMode ? null : _decideMode,
              ),
              SteelButton(
                label: _rolling
                    ? '正在摇…'
                    : _locked == null
                    ? '摇一次'
                    : '摇一次 · ${_locked!.label}',
                icon: Icons.dinner_dining_rounded,
                onTap: _rolling || _rollingMode ? null : _roll,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _rollingCard() {
    final labels = _modes.map((mode) => mode.label).join(' / ');
    return SteelPanel(
      key: ValueKey('rolling'),
      padding: EdgeInsets.all(16),
      child: SizedBox(
        height: 180,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Steel.ember,
                ),
              ),
              SizedBox(height: 14),
              AppText('正在摇 · $labels', style: T.small),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder() {
    return EmptyState(
      key: ValueKey('empty'),
      icon: Icons.casino_rounded,
      title: '还没摇',
      hint: '选好模式、价格目标和标签，点一下「摇一次」。',
    );
  }

  Widget _cookCard(DicePick pick, {Key? key}) {
    final recipe = pick.recipe!;
    return SteelPanel(
      key: key,
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: isPhoneWidth(context) ? 160 : 200,
              width: double.infinity,
              child: SteelImage(
                name: recipe.cover,
                icon: Icons.local_dining_rounded,
              ),
            ),
          ),
          SizedBox(height: 16),
          AppText('今天开火', style: T.kickerEmber),
          SizedBox(height: 6),
          AppText(recipe.title, style: T.h2),
          SizedBox(height: 6),
          AppText(
            recipe.summary.isEmpty
                ? '${recipe.ingredients.length} 种材料 · ${recipe.steps.length} 个步骤'
                : recipe.summary,
            style: T.small,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (recipe.tags.isNotEmpty) ...[
            SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final tag in recipe.tags) TagBadge(text: tag)],
            ),
          ],
          if (pick.total > 0) ...[
            SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  pick.priceInfo.mode == PriceMode.ranged
                      ? Icons.trending_up_rounded
                      : Icons.attach_money_rounded,
                  size: 13,
                  color: Steel.faint,
                ),
                SizedBox(width: 6),
                AppText(
                  '预计花费 ¥${fmtMoneyShort(pick.total)}'
                  '${pick.priceInfo.mode == PriceMode.ranged ? ' · ${fmtPriceInfo(pick.priceInfo)}' : ''}',
                  style: T.tiny,
                ),
              ],
            ),
          ],
          if (pick.tagsHit.isNotEmpty) ...[
            SizedBox(height: 8),
            AppText(
              '命中 ${pick.tagsHit.map((t) => '#$t').join(' ')}',
              style: T.tiny,
            ),
          ],
          SizedBox(height: 18),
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
              SteelButton(
                label: '不想吃',
                icon: Icons.block_rounded,
                kind: SteelButtonKind.ghost,
                dense: true,
                onTap: _rolling ? null : _dislikeCurrent,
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
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText('今天就吃这家 · $channelLabel', style: T.kickerEmber),
          SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: AppText(shop.name, style: T.h2)),
              if (pick.tagsHit.isNotEmpty) ...[
                SizedBox(width: 8),
                AppText(
                  pick.tagsHit.map((t) => '#$t').join(' '),
                  style: T.tiny,
                ),
              ],
            ],
          ),
          if (brand != null)
            Padding(
              padding: EdgeInsets.only(top: 4),
              child: AppText(brand.name, style: T.tiny),
            ),
          if (shop.address.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: 4),
              child: AppText(shop.address, style: T.small),
            ),
          SizedBox(height: 14),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Steel.bgDeep,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Steel.line),
            ),
            child: Column(
              children: [
                for (final dish in pick.dishes)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: AppText(
                            dish.qty > 1
                                ? '${dish.name} ×${dish.qty}'
                                : dish.name,
                            style: T.small.copyWith(color: Steel.text),
                          ),
                        ),
                        AppText(
                          '¥${fmtMoneyShort(dish.subtotal)}',
                          style: T.mono,
                        ),
                      ],
                    ),
                  ),
                if (pick.priceInfo.configured) ...[
                  SizedBox(height: 4),
                  InfoHint(
                    message: '按店铺价格设定估算 · ${fmtPriceInfo(pick.priceInfo)}',
                  ),
                ],
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Divider(height: 1, color: Steel.line),
                ),
                Row(
                  children: [
                    AppText(
                      pick.priceInfo.configured ? '预计花费' : '合计',
                      style: T.kicker,
                    ),
                    Spacer(),
                    AppText(
                      '¥${fmtMoneyShort(pick.total)}',
                      style: T.bodyStrong.copyWith(fontSize: 16),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (pick.budget > 0) ...[
            SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  pick.overBudget
                      ? Icons.trending_up_rounded
                      : Icons.adjust_rounded,
                  size: 13,
                  color: pick.overBudget ? Steel.red : Steel.faint,
                ),
                SizedBox(width: 6),
                AppText(
                  pick.total <= 0
                      ? '目标 ¥${fmtMoneyShort(pick.budget)} · 这道菜没设价格，不计入预算'
                      : pick.overBudget
                      ? '目标 ¥${fmtMoneyShort(pick.budget)} · 这份要 ¥${fmtMoneyShort(pick.total)}，超了 ¥${fmtMoneyShort(pick.total - pick.budget)}'
                      : '目标 ¥${fmtMoneyShort(pick.budget)} · 还差 ¥${fmtMoneyShort(pick.budget - pick.total)}',
                  style: T.tiny.copyWith(
                    color: pick.overBudget ? Steel.red : Steel.faint,
                  ),
                ),
              ],
            ),
          ],
          SizedBox(height: 18),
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
              SteelButton(
                label: '不想吃',
                icon: Icons.block_rounded,
                kind: SteelButtonKind.ghost,
                dense: true,
                onTap: _rolling ? null : _dislikeCurrent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
