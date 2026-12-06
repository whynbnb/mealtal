import 'package:mealtal/l10n/app_text.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/image_store.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../../util/snapshot.dart';
import '../layout.dart';
import '../widgets/steel_image.dart';
import '../widgets/steel_widgets.dart';
import 'shop_edit_page.dart';

/// 一顿 = 一家店 + 若干道菜的组合。
class MealEditPage extends StatefulWidget {
  const MealEditPage({
    super.key,
    this.meal,
    this.shop,
    this.initialItems,
    this.initialChannel,
    this.initialDate,
  });

  final Meal? meal;

  /// 从店铺详情或随机结果进来时预选的店。
  final Shop? shop;

  /// 随机决定的菜品，进来时先勾上。
  final List<MealItem>? initialItems;

  /// 随机决定的是外卖还是堂食。
  final MealChannel? initialChannel;

  /// 从日历点某天新增时，默认日期。
  final DateTime? initialDate;

  @override
  State<MealEditPage> createState() => _MealEditPageState();
}

class _MealEditPageState extends State<MealEditPage> {
  static final GlobalKey _shotKey = GlobalKey();
  static List<String> _platforms = ['美团', '饿了么', '其他'];

  final Map<String, int> _qty = <String, int>{};
  final List<_CustomLine> _custom = <_CustomLine>[];
  /// 编辑旧记录时锁定当时的菜价，改备注或数量不会按新菜单价重算历史金额。
  final Map<String, double> _lockedPrices = <String, double>{};

  Shop? _shop;
  MealChannel _channel = MealChannel.delivery;
  String _platform = '';
  double _rating = 0;
  late DateTime _date;
  late final TextEditingController _note;
  late final TextEditingController _tags;
  late final TextEditingController _total;
  late final TextEditingController _actualTotal;
  late final TextEditingController _discount;
  late final TextEditingController _people;
  MealSlot _slot = MealSlot.lunch;
  String? _image;
  bool _favorite = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final meal = widget.meal;
    final app = context.read<AppState>();
    _shop = widget.shop ?? (meal == null ? null : app.shop(meal.shopId));
    _date = meal?.eatenAt ?? widget.initialDate ?? DateTime.now();
    _note = TextEditingController(text: meal?.note ?? '');
    _tags = TextEditingController(text: meal?.tags.join(' ') ?? '');
    _total = TextEditingController(
      text: meal == null ? '' : fmtMoneyShort(meal.total),
    );
    _actualTotal = TextEditingController(
      text: meal == null || meal.actualTotal <= 0
          ? ''
          : fmtMoneyShort(meal.actualTotal),
    );
    _discount = TextEditingController(
      text: meal == null || meal.discount <= 0
          ? ''
          : fmtMoneyShort(meal.discount),
    );
    _people = TextEditingController(text: '${meal?.people ?? 1}');
    _slot = meal?.slot ?? MealSlot.guess(_date);
    _rating = meal?.rating ?? 0;
    _favorite = meal?.favorite ?? false;
    _image = meal?.image;
    _channel = meal?.channel ?? widget.initialChannel ?? MealChannel.delivery;
    _platform = meal?.platform ?? '';

    final shop = _shop;
    if (shop != null) {
      final menu = app.menuForShop(shop);
      for (final entry in menu) {
        _qty[entry.dishId] = 0;
      }
      final preset = meal?.items ?? widget.initialItems;
      if (preset != null) {
        for (final item in preset) {
          MenuEntry? matched;
          for (final entry in menu) {
            if (entry.dishId == item.dishId) {
              matched = entry;
              break;
            }
          }
          if (matched != null) {
            _qty[matched.dishId] = item.qty;
            if (meal != null) _lockedPrices[matched.dishId] = item.price;
          } else {
            _custom.add(_CustomLine.fromItem(item));
          }
        }
      }
      _fitChannelToShop();
    } else if (meal != null) {
      for (final item in meal.items) {
        _custom.add(_CustomLine.fromItem(item));
      }
    }
  }

  @override
  void dispose() {
    _note.dispose();
    _tags.dispose();
    _total.dispose();
    _actualTotal.dispose();
    _discount.dispose();
    _people.dispose();
    for (final line in _custom) {
      line.dispose();
    }
    super.dispose();
  }

  void _fitChannelToShop() {
    final shop = _shop;
    if (shop == null) return;
    if (!shop.supports(_channel)) {
      _channel = shop.delivery ? MealChannel.delivery : MealChannel.dineIn;
    }
  }

  double get _computedTotal {
    var sum = 0.0;
    final shop = _shop;
    if (shop != null) {
      for (final entry in context.read<AppState>().menuForShop(shop)) {
        sum += (_lockedPrices[entry.dishId] ?? entry.price) *
            (_qty[entry.dishId] ?? 0);
      }
    }
    for (final line in _custom) {
      sum += _parsePrice(line.price.text) * line.qty;
    }
    return sum;
  }

  static double _parsePrice(String text) {
    final value = double.tryParse(text.trim());
    return value == null || value < 0 ? 0 : value;
  }

  void _refreshTotal() {
    _total.text = fmtMoneyShort(_computedTotal);
  }

  int get _selectedDishes =>
      _qty.values.where((value) => value > 0).length +
      _custom.where((line) => line.name.text.trim().isNotEmpty).length;

  Future<void> _pickShop() async {
    final app = context.read<AppState>();
    final openShops = app.shops.where((shop) => !shop.closed).toList();
    if (openShops.isEmpty) {
      toast(
        context,
        app.shops.isEmpty ? '还没有店铺，先去添加一家' : '没有营业中的店铺',
      );
      return;
    }
    final picked = await showDialog<Shop>(
      context: context,
      barrierColor: Steel.a(Colors.black, 0.66),
      builder: (_) => _ShopPickerDialog(shops: openShops),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _shop = picked;
      _qty
        ..clear()
        ..addEntries(
          app.menuForShop(picked).map((entry) => MapEntry(entry.dishId, 0)),
        );
      for (final line in _custom) {
        line.dispose();
      }
      _custom.clear();
      _fitChannelToShop();
      _refreshTotal();
    });
  }

  Future<void> _pickImage() async {
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.image,
        dialogTitle: '选择图片',
      );
      if (picked == null) return;
      final name = await ImageStore.save(picked);
      if (!mounted) return;
      setState(() => _image = name);
    } catch (e) {
      if (mounted) toast(context, '选图失败：$e');
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: '选择日期',
    );
    if (picked == null || !mounted) return;
    setState(
      () => _date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _date.hour,
        _date.minute,
      ),
    );
  }

  Future<void> _save() async {
    final shop = _shop;
    if (shop == null) {
      toast(context, '先选一家店');
      return;
    }

    final menu = context.read<AppState>().menuForShop(shop);
    final items = <MealItem>[
      for (final entry in menu)
        if ((_qty[entry.dishId] ?? 0) > 0)
          MealItem(
            dishId: entry.dishId,
            name: entry.name,
            price: _lockedPrices[entry.dishId] ?? entry.price,
            qty: _qty[entry.dishId]!,
          ),
      for (final line in _custom)
        if (line.name.text.trim().isNotEmpty) line.toItem(),
    ];

    final typedTotal = double.tryParse(_total.text.trim());
    final total = typedTotal == null || typedTotal <= 0
        ? _computedTotal
        : typedTotal;

    if (items.isEmpty && total <= 0) {
      toast(context, '至少选一道菜，或者填个金额');
      return;
    }

    setState(() => _saving = true);
    final meal = Meal(
      id: widget.meal?.id,
      shopId: shop.id,
      shopName: shop.name,
      items: items,
      total: total,
      rating: _rating,
      channel: _channel,
      platform: _channel == MealChannel.delivery ? _platform : '',
      eatenAt: _date,
      note: _note.text.trim(),
      tags: splitTags(_tags.text),
      image: _image,
      favorite: _favorite,
      slot: _slot,
      actualTotal: _parsePrice(_actualTotal.text),
      discount: _parsePrice(_discount.text),
      people: int.tryParse(_people.text.trim()) ?? 1,
    );

    await context.read<AppState>().saveMeal(meal);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final meal = widget.meal;
    if (meal == null) return;
    final ok = await confirmAction(
      context,
      title: '删除这顿记录？',
      message: '「${meal.shopName}」的这顿饭会被移除，会先放进回收站，可从设置里的回收站恢复。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    await context.read<AppState>().deleteMeal(meal.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final editing = widget.meal != null;
    final shop = _shop;
    final brand = shop == null ? null : app.brand(shop.brandId);
    final menu = shop == null ? <MenuEntry>[] : app.menuForShop(shop);

    return RepaintBoundary(
      key: _shotKey,
      child: Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: editing ? 'EDIT / 编辑用餐' : 'NEW / 记录用餐',
            title: editing ? '编辑这顿饭' : '记一顿',
            onBack: () => Navigator.of(context).maybePop(),
            actions: [
              SteelButton(
                label: '存图',
                icon: Icons.image_outlined,
                kind: SteelButtonKind.ghost,
                dense: true,
                onTap: () async {
                  try {
                    final path = await saveSnapshot(
                      _shotKey,
                      widget.meal?.shopName ?? '用餐',
                    );
                    if (context.mounted) toast(context, '已保存到 $path');
                  } catch (e) {
                    if (context.mounted) toast(context, '保存失败：$e');
                  }
                },
              ),
              if (editing)
                SteelButton(
                  label: '删除',
                  icon: Icons.delete_outline_rounded,
                  kind: SteelButtonKind.danger,
                  dense: true,
                  onTap: _delete,
                ),
              SteelButton(
                label: _saving ? '保存中…' : '保存',
                icon: Icons.check_rounded,
                dense: true,
                onTap: _saving ? null : _save,
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 760),
                child: ListView(
                  padding: pagePadding(context, top: 22, bottom: 72),
                  children: [
                    _shopBlock(app, shop, brand),
                    if (shop != null) ...[
                      SizedBox(height: 18),
                      AppText('这顿是', style: T.kicker),
                      SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final channel in shop.channels)
                            SteelChip(
                              label: channel.label,
                              icon: channel == MealChannel.delivery
                                  ? Icons.delivery_dining_rounded
                                  : Icons.table_restaurant_rounded,
                              dense: true,
                              selected: _channel == channel,
                              onTap: () =>
                                  setState(() => _channel = channel),
                            ),
                        ],
                      ),
                      if (_channel == MealChannel.delivery) ...[
                        SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            AppText('平台', style: T.tiny),
                            for (final platform in _platforms)
                              SteelChip(
                                label: platform,
                                dense: true,
                                selected: _platform == platform,
                                onTap: () => setState(
                                  () => _platform = _platform == platform
                                      ? ''
                                      : platform,
                                ),
                              ),
                          ],
                        ),
                      ],
                      SizedBox(height: 26),
                      SectionLabel(
                        text: '这顿吃了什么 · DISHES',
                        trailing: AppText('已选 $_selectedDishes 道', style: T.tiny),
                      ),
                      SizedBox(height: 12),
                      if (menu.isEmpty)
                        SteelPanel(
                          child: Row(
                            children: [
                              Icon(
                                Icons.menu_book_rounded,
                                size: 18,
                                color: Steel.faint,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: AppText(
                                  '这家店还没有菜单，先加几道菜，下次点单更快。',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Steel.dim,
                                  ),
                                ),
                              ),
                              SteelButton(
                                label: '去添加菜品',
                                kind: SteelButtonKind.ghost,
                                dense: true,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => ShopEditPage(shop: shop),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        for (final entry in menu) _menuRow(entry),
                      for (var i = 0; i < _custom.length; i++)
                        Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: _customRow(i),
                        ),
                      SizedBox(height: 10),
                      SteelButton(
                        label: '加一道菜单外的菜',
                        icon: Icons.add_rounded,
                        kind: SteelButtonKind.ghost,
                        expand: true,
                        onTap: () => setState(() {
                          _custom.add(_CustomLine());
                          _refreshTotal();
                        }),
                      ),
                      SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: SteelField(
                              label: '合计',
                              controller: _total,
                              hint: '0',
                              prefixText: '¥ ',
                              keyboardType:
                                  TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              helper: '按所选菜品自动合计，也可以手动改（含配送费等）',
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText('日期', style: T.kicker),
                                SizedBox(height: 7),
                                Row(
                                  children: [
                                    Expanded(
                                      child: SteelButton(
                                        label: fmtDate(_date),
                                        icon: Icons.calendar_today_rounded,
                                        kind: SteelButtonKind.ghost,
                                        expand: true,
                                        onTap: _pickDate,
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    SteelChip(
                                      label: '今天',
                                      dense: true,
                                      onTap: () => setState(
                                        () => _date = DateTime.now(),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          AppText('餐次', style: T.kicker),
                          for (final item in MealSlot.values)
                            SteelChip(
                              label: item.label,
                              dense: true,
                              selected: _slot == item,
                              onTap: () => setState(() => _slot = item),
                            ),
                        ],
                      ),
                      SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: SteelField(
                              label: '实付',
                              controller: _actualTotal,
                              hint: '0 = 同合计',
                              prefixText: '¥ ',
                              keyboardType:
                                  TextInputType.numberWithOptions(decimal: true),
                            ),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: SteelField(
                              label: '优惠',
                              controller: _discount,
                              hint: '选填',
                              prefixText: '¥ ',
                              keyboardType:
                                  TextInputType.numberWithOptions(decimal: true),
                            ),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: SteelField(
                              label: '人数',
                              controller: _people,
                              hint: '1',
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      Row(
                        children: [
                          AppText('评分', style: T.kicker),
                          SizedBox(width: 12),
                          RatingStars(
                            value: _rating,
                            size: 20,
                            onChanged: (value) =>
                                setState(() => _rating = value),
                          ),
                          SizedBox(width: 8),
                          AppText(
                            _rating == 0
                                ? '未评分'
                                : _rating.toStringAsFixed(1),
                            style: T.tiny,
                          ),
                          Spacer(),
                          SteelChip(
                            label: '收藏这顿',
                            icon: Icons.favorite_rounded,
                            dense: true,
                            selected: _favorite,
                            onTap: () =>
                                setState(() => _favorite = !_favorite),
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      SteelField(
                        label: '备注',
                        controller: _note,
                        hint: '好吃 / 踩雷 / 下次换什么',
                        maxLines: 3,
                      ),
                      SizedBox(height: 12),
                      SteelField(
                        label: '标签',
                        controller: _tags,
                        hint: '加班餐 聚餐 一个人也要好好吃',
                        helper: '空格分隔；用餐页可以按标签筛选，统计页会按标签汇总花销。',
                      ),
                      SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ImageSlot(
                            name: _image,
                            size: 72,
                            onTap: _pickImage,
                            onClear: () => setState(() => _image = null),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText('小票 / 餐品照片', style: T.kicker),
                                SizedBox(height: 6),
                                InfoHint(
                                  message: _image == null
                                      ? '拍张小票或菜品，方便以后回忆价格和分量。'
                                      : '已添加图片，点击图片可替换。',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 28),
                      SteelButton(
                        label: _saving ? '保存中…' : '保存这顿',
                        icon: Icons.check_rounded,
                        expand: true,
                        onTap: _saving ? null : _save,
                      ),
                    ] else ...[
                      SizedBox(height: 26),
                      SteelPanel(
                        padding: EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText('先选一家店', style: T.h3),
                            SizedBox(height: 6),
                            AppText(
                              app.shops.isEmpty
                                  ? '用餐记录要挂在店铺下面。先建一家店，菜单也会一起保存。'
                                  : '选好店之后，直接在它的菜单里点菜，金额自动合计。',
                              style: T.small,
                            ),
                            SizedBox(height: 14),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                SteelButton(
                                  label: '选择店铺',
                                  icon: Icons.storefront_rounded,
                                  onTap: _pickShop,
                                ),
                                if (app.shops.isEmpty)
                                  SteelButton(
                                    label: '添加店铺',
                                    icon: Icons.add_rounded,
                                    kind: SteelButtonKind.ghost,
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => ShopEditPage(),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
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

  Widget _shopBlock(AppState app, Shop? shop, Brand? brand) {
    if (shop == null) {
      return SteelPanel(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Steel.bgDeep,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Steel.line),
              ),
              child: Icon(
                Icons.storefront_rounded,
                size: 18,
                color: Steel.faint,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText('还没有选店', style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Steel.text,
                  )),
                  SizedBox(height: 3),
                  InfoHint(message: '先选一家店铺，再从它的菜单里点菜'),
                ],
              ),
            ),
            SteelButton(
              label: '选择店铺',
              icon: Icons.search_rounded,
              kind: SteelButtonKind.ghost,
              dense: true,
              onTap: _pickShop,
            ),
          ],
        ),
      );
    }

    return SteelPanel(
      padding: EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 54,
            height: 54,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SteelImage(
                name: shop.cover,
                icon: Icons.storefront_rounded,
              ),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(shop.name, style: T.h3),
                SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final channel in shop.channels)
                      TagBadge(
                        text: channel.label,
                        color: channel == MealChannel.delivery
                            ? Steel.steel
                            : Steel.gold,
                      ),
                    if (brand != null)
                      TagBadge(text: brand.name, color: Steel.ember),
                    if (shop.category.isNotEmpty)
                      TagBadge(text: shop.category, color: Steel.dim),
                    AppText('${shop.dishes.length} 道菜', style: T.tiny),
                  ],
                ),
                if (shop.address.isNotEmpty) ...[
                  SizedBox(height: 5),
                  AppText(
                    shop.address,
                    style: T.tiny,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 10),
          SteelButton(
            label: '更换',
            kind: SteelButtonKind.ghost,
            dense: true,
            onTap: _pickShop,
          ),
        ],
      ),
    );
  }

  Widget _menuRow(MenuEntry entry) {
    final qty = _qty[entry.dishId] ?? 0;
    final selected = qty > 0;
    return Container(
      margin: EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: selected ? Steel.a(Steel.ember, 0.06) : Steel.panel,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: selected ? Steel.a(Steel.ember, 0.5) : Steel.line,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  entry.name.isEmpty ? '未命名菜品' : entry.name,
                  style: T.bodyStrong.copyWith(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (entry.price > 0)
                  Row(
                    children: [
                      AppText(fmtMoney(entry.price), style: T.tiny),
                      if (entry.overridden) ...[
                        SizedBox(width: 5),
                        AppText(
                          '本店价',
                          style: T.tiny.copyWith(color: Steel.ember),
                        ),
                      ],
                    ],
                  )
                else
                  AppText('价格未填', style: T.tiny),
              ],
            ),
          ),
          _Stepper(
            qty: qty,
            onChanged: (value) => setState(() {
              _qty[entry.dishId] = value;
              _refreshTotal();
            }),
          ),
        ],
      ),
    );
  }

  Widget _customRow(int index) {
    final line = _custom[index];
    return SteelPanel(
      padding: EdgeInsets.all(10),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: SteelField(
                  controller: line.name,
                  hint: '菜单外的菜名',
                  dense: true,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: SteelField(
                  controller: line.price,
                  hint: '单价',
                  prefixText: '¥ ',
                  dense: true,
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(_refreshTotal),
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Row(
            children: [
              AppText('数量', style: T.tiny),
              SizedBox(width: 8),
              _Stepper(
                qty: line.qty,
                onChanged: (value) => setState(() {
                  line.qty = value;
                  _refreshTotal();
                }),
              ),
              Spacer(),
              SteelIconButton(
                icon: Icons.close_rounded,
                tooltip: '删除这道',
                color: Steel.faint,
                onTap: () => setState(() {
                  _custom.removeAt(index).dispose();
                  _refreshTotal();
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CustomLine {
  _CustomLine();

  _CustomLine.fromItem(MealItem item) {
    qty = item.qty;
    name.text = item.name;
    price.text = item.price == 0 ? '' : fmtMoneyShort(item.price);
  }

  final TextEditingController name = TextEditingController();
  final TextEditingController price = TextEditingController();
  int qty = 1;

  void dispose() {
    name.dispose();
    price.dispose();
  }

  MealItem toItem() => MealItem(
    dishId: '',
    name: name.text.trim(),
    price: double.tryParse(price.text.trim()) ?? 0,
    qty: qty,
  );
}

class _Stepper extends StatelessWidget {
  _Stepper({required this.qty, required this.onChanged});

  final int qty;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepButton(
          icon: Icons.remove_rounded,
          onTap: qty <= 0 ? null : () => onChanged(qty - 1),
        ),
        SizedBox(
          width: 34,
          child: AppText(
            '$qty',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: qty > 0 ? Steel.ember : Steel.faint,
            ),
          ),
        ),
        _StepButton(
          icon: Icons.add_rounded,
          onTap: () => onChanged(qty + 1),
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  _StepButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Steel.bgDeep,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: Steel.line),
          ),
          child: Icon(
            icon,
            size: 15,
            color: enabled ? Steel.dim : Steel.a(Steel.faint, 0.4),
          ),
        ),
      ),
    );
  }
}

class _ShopPickerDialog extends StatefulWidget {
  _ShopPickerDialog({required this.shops});

  final List<Shop> shops;

  @override
  State<_ShopPickerDialog> createState() => _ShopPickerDialogState();
}

class _ShopPickerDialogState extends State<_ShopPickerDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final list = widget.shops.where((shop) {
      if (query.isEmpty) return true;
      return shop.name.toLowerCase().contains(query) ||
          shop.category.toLowerCase().contains(query) ||
          shop.dishes.any((dish) => dish.name.toLowerCase().contains(query));
    }).toList();

    return Dialog(
      backgroundColor: Steel.panel,
      insetPadding: EdgeInsets.all(20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Steel.lineHi),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 460, maxHeight: 580),
        child: Padding(
          padding: EdgeInsets.fromLTRB(18, 18, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: AppText('选一家店', style: T.h2)),
                  SteelIconButton(
                    icon: Icons.close_rounded,
                    tooltip: '关闭',
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              SizedBox(height: 12),
              SteelField(
                hint: '搜索店名 / 类型 / 菜品',
                dense: true,
                autofocus: true,
                onChanged: (value) => setState(() => _query = value),
                suffixIcon: Icon(
                  Icons.search_rounded,
                  size: 16,
                  color: Steel.faint,
                ),
              ),
              SizedBox(height: 12),
              Flexible(
                child: list.isEmpty
                    ? Padding(
                        padding: EdgeInsets.symmetric(vertical: 26),
                        child: AppText(
                          '没有匹配的店铺',
                          style: T.small,
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: list.length,
                        separatorBuilder: (context, index) =>
                            SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          final shop = list[index];
                          return HoverPanel(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            onTap: () => Navigator.of(context).pop(shop),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: SteelImage(
                                      name: shop.cover,
                                      icon: Icons.storefront_rounded,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AppText(
                                        shop.name.isEmpty
                                            ? '未命名小店'
                                            : shop.name,
                                        style: T.bodyStrong.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      SizedBox(height: 3),
                                      AppText(
                                        '${shop.channelLabel} · ${shop.dishes.length} 道菜',
                                        style: T.tiny,
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: Steel.faint,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
