import 'package:mealtal/l10n/app_text.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/image_store.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../layout.dart';
import '../widgets/steel_image.dart';
import '../widgets/price_editor.dart';
import '../widgets/steel_widgets.dart';

class ShopEditPage extends StatefulWidget {
  ShopEditPage({super.key, this.shop, this.brand});

  final Shop? shop;

  /// 从品牌页进来时预选的品牌。
  final Brand? brand;

  @override
  State<ShopEditPage> createState() => _ShopEditPageState();
}

class _ShopEditPageState extends State<ShopEditPage> {
  static List<String> _presetCategories = [
    '中餐',
    '日料',
    '面馆',
    '烧烤',
    '咖啡',
    '甜品',
    '快餐',
    '小吃',
  ];

  late final TextEditingController _name;
  late final TextEditingController _category;
  late final TextEditingController _tags;
  late final TextEditingController _address;
  late final TextEditingController _phone;
  late final TextEditingController _note;
  late final List<_DishDraft> _dishes;
  late final List<String> _images;

  final Map<String, TextEditingController> _overrides =
      <String, TextEditingController>{};

  double _rating = 0;
  PriceInfo _price = PriceInfo();
  bool _favorite = false;
  bool _closed = false;
  bool _delivery = true;
  bool _dineIn = true;
  String _brandId = '';
  bool _saving = false;

  Brand? get _brand {
    final id = _brandId;
    if (id.isEmpty) return null;
    return context.read<AppState>().brand(id);
  }

  @override
  void initState() {
    super.initState();
    final shop = widget.shop;
    _name = TextEditingController(text: shop?.name ?? '');
    _category = TextEditingController(text: shop?.category ?? '');
    _tags = TextEditingController(text: shop?.tags.join(' ') ?? '');
    _address = TextEditingController(text: shop?.address ?? '');
    _phone = TextEditingController(text: shop?.phone ?? '');
    _note = TextEditingController(text: shop?.note ?? '');
    _rating = shop?.rating ?? 0;
    _price = shop?.price ?? PriceInfo();
    _favorite = shop?.favorite ?? false;
    _closed = shop?.closed ?? false;
    _delivery = shop?.delivery ?? true;
    _dineIn = shop?.dineIn ?? true;
    _images = [...?shop?.images];
    _brandId = shop?.brandId ?? widget.brand?.id ?? '';
    _dishes = [
      for (final dish in shop?.dishes ?? <ShopDish>[])
        _DishDraft.from(dish),
    ];
    if (_dishes.isEmpty) _dishes.add(_DishDraft());
    _syncOverrides();
  }

  /// 品牌换了，就重建每个共享菜品的本店价格输入框。
  void _syncOverrides() {
    for (final controller in _overrides.values) {
      controller.dispose();
    }
    _overrides.clear();
    final brand = _brand;
    if (brand == null) return;
    final shop = widget.shop;
    for (final dish in brand.dishes) {
      final existing = shop?.priceOverrides[dish.id];
      _overrides[dish.id] = TextEditingController(
        text: existing == null ? '' : fmtMoneyShort(existing),
      );
    }
  }

  Future<void> _pickBrand() async {
    final app = context.read<AppState>();
    final picked = await showDialog<String>(
      context: context,
      barrierColor: Steel.a(Colors.black, 0.66),
      builder: (_) => _BrandPickerDialog(
        brands: app.brands,
        selectedId: _brandId,
      ),
    );
    if (picked == null || !mounted) return;
    _setBrand(picked);
  }

  /// 解除品牌时，把共享菜单按当前价格复制成店铺自有菜品，避免菜单凭空消失。
  void _setBrand(String id) {
    if (id == _brandId) return;
    final previous = _brand;
    if (id.isEmpty && previous != null) {
      setState(() {
        for (final dish in previous.dishes) {
          _dishes.add(
            _DishDraft.fromBrand(
              dish,
              widget.shop?.priceOverrides[dish.id] ?? dish.price,
            ),
          );
        }
        _brandId = '';
        _syncOverrides();
      });
      toast(context, '已把共享菜单复制成店铺自有菜品');
      return;
    }
    setState(() {
      _brandId = id;
      _syncOverrides();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _tags.dispose();
    _address.dispose();
    _phone.dispose();
    _note.dispose();
    for (final dish in _dishes) {
      dish.dispose();
    }
    for (final controller in _overrides.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<String?> _pickImage() async {
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.image,
        dialogTitle: '选择图片',
      );
      if (picked == null) return null;
      return await ImageStore.save(picked);
    } catch (e) {
      if (mounted) toast(context, '选图失败：$e');
      return null;
    }
  }

  Future<void> _addImage() async {
    final name = await _pickImage();
    if (name == null || !mounted) return;
    setState(() => _images.add(name));
  }

  Future<void> _replaceImage(int index) async {
    final name = await _pickImage();
    if (name == null || !mounted) return;
    setState(() => _images[index] = name);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      toast(context, '先写一下店名');
      return;
    }
    if (!_delivery && !_dineIn) {
      toast(context, '至少选一种经营方式：外卖或堂食');
      return;
    }
    setState(() => _saving = true);
    final overrides = <String, double>{};
    for (final entry in _overrides.entries) {
      final value = double.tryParse(entry.value.text.trim());
      if (value != null && value > 0) overrides[entry.key] = value;
    }
    final shop = Shop(
      id: widget.shop?.id,
      name: name,
      category: _category.text.trim(),
      tags: splitTags(_tags.text),
      address: _address.text.trim(),
      phone: _phone.text.trim(),
      rating: _rating,
      note: _note.text.trim(),
      price: _price,
      images: _images,
      dishes: [
        for (final draft in _dishes)
          if (draft.name.text.trim().isNotEmpty) draft.toModel(),
      ],
      favorite: _favorite,
      closed: _closed,
      delivery: _delivery,
      dineIn: _dineIn,
      brandId: _brandId,
      priceOverrides: overrides,
      createdAt: widget.shop?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );
    await context.read<AppState>().saveShop(shop);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final shop = widget.shop;
    if (shop == null) return;
    final ok = await confirmAction(
      context,
      title: '删除这家店铺？',
      message: '「${shop.name}」的菜单、照片和用餐记录都会被移除，会先放进回收站，可从设置里的回收站恢复。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    await context.read<AppState>().deleteShop(shop.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.shop != null;
    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: editing ? 'EDIT / 编辑店铺' : 'NEW / 添加店铺',
            title: editing ? '编辑店铺' : '添加店铺',
            onBack: () => Navigator.of(context).maybePop(),
            actions: [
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
                constraints: BoxConstraints(maxWidth: 840),
                child: ListView(
                  padding: pagePadding(context, top: 22, bottom: 72),
                  children: [
                    SteelField(
                      label: '店名',
                      controller: _name,
                      hint: '例如：巷口那家牛肉面',
                      autofocus: !editing,
                    ),
                    SizedBox(height: 16),
                    SteelField(
                      label: '类型',
                      controller: _category,
                      hint: '中餐 / 面馆 / 汉堡……',
                      helper: '同类型的店铺会在详情页的「同类店铺」里互相推荐',
                    ),
                    SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final item in _presetCategories)
                          SteelChip(
                            label: item,
                            dense: true,
                            selected: _category.text.trim() == item,
                            onTap: () => setState(() => _category.text = item),
                          ),
                      ],
                    ),
                    SizedBox(height: 18),
                    SteelField(
                      label: '标签',
                      controller: _tags,
                      hint: '自助餐 深夜营业 适合聚餐',
                      helper: '空格或逗号分隔。随机决定和按标签筛选都会用到，比如选「自助餐」只摇这类店。',
                    ),
                    SizedBox(height: 18),
                    PriceEditor(
                      initial: _price,
                      onChanged: (price) => _price = price,
                      hint: '这一顿的参考价；留 0 就按随机到的菜品小计计算',
                    ),
                    SizedBox(height: 18),
                    AppText('所属品牌', style: T.kicker),
                    SizedBox(height: 8),
                    SteelPanel(
                      padding: EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Steel.bgDeep,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Steel.line),
                            ),
                            child: Icon(
                              _brand == null
                                  ? Icons.storefront_rounded
                                  : Icons.business_rounded,
                              size: 17,
                              color: Steel.faint,
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  _brand?.name ?? '独立店铺',
                                  style: T.bodyStrong.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SizedBox(height: 3),
                                AppText(
                                  _brand == null
                                      ? '不共享菜单，菜品全部自己维护'
                                      : '共享 ${_brand!.dishes.length} 道菜 · 本店可单独定价',
                                  style: T.tiny,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 10),
                          SteelButton(
                            label: _brand == null ? '关联品牌' : '更换品牌',
                            kind: SteelButtonKind.ghost,
                            dense: true,
                            onTap: _pickBrand,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 18),
                    AppText('经营方式', style: T.kicker),
                    SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        SteelChip(
                          label: '支持外卖',
                          icon: Icons.delivery_dining_rounded,
                          dense: true,
                          selected: _delivery,
                          onTap: () =>
                              setState(() => _delivery = !_delivery),
                        ),
                        SteelChip(
                          label: '支持堂食',
                          icon: Icons.table_restaurant_rounded,
                          dense: true,
                          selected: _dineIn,
                          onTap: () => setState(() => _dineIn = !_dineIn),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    SteelField(
                      label: '地址',
                      controller: _address,
                      hint: '写到能找到的详细程度',
                    ),
                    SizedBox(height: 14),
                    SteelField(
                      label: '电话',
                      controller: _phone,
                      hint: '可选',
                      keyboardType: TextInputType.phone,
                    ),
                    SizedBox(height: 18),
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
                          _rating == 0 ? '未评分' : _rating.toStringAsFixed(1),
                          style: T.tiny,
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        SteelChip(
                          label: '收藏',
                          icon: Icons.favorite_rounded,
                          dense: true,
                          selected: _favorite,
                          onTap: () =>
                              setState(() => _favorite = !_favorite),
                        ),
                        SteelChip(
                          label: '已歇业',
                          icon: Icons.do_not_disturb_on_outlined,
                          dense: true,
                          selected: _closed,
                          onTap: () => setState(() => _closed = !_closed),
                        ),
                      ],
                    ),
                    SizedBox(height: 18),
                    SteelField(
                      label: '备注',
                      controller: _note,
                      hint: '必点什么、几点去不用排队、避雷……',
                      maxLines: 4,
                    ),
                    SizedBox(height: 26),
                    SectionLabel(text: '照片 · PHOTOS'),
                    SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < _images.length; i++)
                          ImageSlot(
                            name: _images[i],
                            size: 76,
                            onTap: () => _replaceImage(i),
                            onClear: () =>
                                setState(() => _images.removeAt(i)),
                          ),
                        if (_images.length < 9)
                          GestureDetector(
                            onTap: _addImage,
                            child: Container(
                              width: 76,
                              height: 76,
                              decoration: BoxDecoration(
                                color: Steel.bgDeep,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Steel.line),
                              ),
                              child: Icon(
                                Icons.add_photo_alternate_outlined,
                                size: 20,
                                color: Steel.faint,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (_brand != null) ...[
                      SizedBox(height: 26),
                      SectionLabel(
                        text: '品牌共享菜单 · 本店价格',
                        trailing: InfoHint(message: '留空 = 跟随品牌'),
                      ),
                      SizedBox(height: 8),
                      InfoHint(
                        message: '改价只影响本店；清空输入框就回到品牌默认价。',
                      ),
                      SizedBox(height: 10),
                      for (final dish in _brand!.dishes)
                        Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: _brandDishRow(dish),
                        ),
                    ],
                    SizedBox(height: 26),
                    SectionLabel(
                      text: _brand == null ? '菜单 · MENU' : '店铺特有菜品 · OWN DISHES',
                      trailing: SteelButton(
                        label: '添加菜品',
                        icon: Icons.add_rounded,
                        kind: SteelButtonKind.ghost,
                        dense: true,
                        onTap: () => setState(() => _dishes.add(_DishDraft())),
                      ),
                    ),
                    SizedBox(height: 12),
                    for (var i = 0; i < _dishes.length; i++)
                      Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: _dishRow(i),
                      ),
                    SizedBox(height: 24),
                    SteelButton(
                      label: _saving ? '保存中…' : '保存店铺',
                      icon: Icons.check_rounded,
                      expand: true,
                      onTap: _saving ? null : _save,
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

  Widget _brandDishRow(BrandDish dish) {
    return SteelPanel(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  dish.name.isEmpty ? '未命名菜品' : dish.name,
                  style: T.bodyStrong.copyWith(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 2),
                AppText('品牌默认 ${fmtMoney(dish.price)}', style: T.tiny),
              ],
            ),
          ),
          SizedBox(width: 10),
          SizedBox(
            width: 122,
            child: SteelField(
              controller: _overrides[dish.id],
              hint: '跟随品牌',
              prefixText: '¥ ',
              dense: true,
              keyboardType: TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dishRow(int index) {
    final draft = _dishes[index];
    return SteelPanel(
      padding: EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ImageSlot(
            name: draft.image,
            size: 62,
            onTap: () async {
              final name = await _pickImage();
              if (name == null || !mounted) return;
              setState(() => draft.image = name);
            },
            onClear: () => setState(() => draft.image = null),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: SteelField(
                        controller: draft.name,
                        hint: '菜名，例如 招牌牛肉面',
                        dense: true,
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: SteelField(
                        controller: draft.price,
                        hint: '价格',
                        prefixText: '¥ ',
                        dense: true,
                        keyboardType: TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                SteelField(
                  controller: draft.note,
                  hint: '口味备注（可选）：加辣、少面、必点……',
                  dense: true,
                ),
              ],
            ),
          ),
          SizedBox(width: 4),
          SteelIconButton(
            icon: Icons.close_rounded,
            tooltip: '删除菜品',
            color: Steel.faint,
            onTap: () => setState(() => _dishes.removeAt(index)),
          ),
        ],
      ),
    );
  }
}

class _DishDraft {
  _DishDraft({String? id}) : id = id ?? newId();

  _DishDraft.from(ShopDish dish) : id = dish.id {
    name.text = dish.name;
    price.text = dish.price == 0
        ? ''
        : dish.price.toStringAsFixed(
            dish.price == dish.price.roundToDouble() ? 0 : 2,
          );
    note.text = dish.note;
    image = dish.image;
  }

  _DishDraft.fromBrand(BrandDish dish, double unitPrice) : id = newId() {
    name.text = dish.name;
    price.text = unitPrice == 0
        ? ''
        : unitPrice.toStringAsFixed(
            unitPrice == unitPrice.roundToDouble() ? 0 : 2,
          );
    note.text = dish.note;
    image = dish.image;
  }

  final String id;
  final TextEditingController name = TextEditingController();
  final TextEditingController price = TextEditingController();
  final TextEditingController note = TextEditingController();
  String? image;

  void dispose() {
    name.dispose();
    price.dispose();
    note.dispose();
  }

  ShopDish toModel() => ShopDish(
    id: id,
    name: name.text.trim(),
    price: double.tryParse(price.text.trim()) ?? 0,
    note: note.text.trim(),
    image: image,
  );
}


class _BrandPickerDialog extends StatefulWidget {
  _BrandPickerDialog({required this.brands, required this.selectedId});

  final List<Brand> brands;
  final String selectedId;

  @override
  State<_BrandPickerDialog> createState() => _BrandPickerDialogState();
}

class _BrandPickerDialogState extends State<_BrandPickerDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final list = widget.brands.where((brand) {
      if (query.isEmpty) return true;
      return brand.name.toLowerCase().contains(query) ||
          brand.category.toLowerCase().contains(query);
    }).toList();

    return Dialog(
      backgroundColor: Steel.panel,
      insetPadding: EdgeInsets.all(20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Steel.lineHi),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 440, maxHeight: 560),
        child: Padding(
          padding: EdgeInsets.fromLTRB(18, 18, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: AppText('所属品牌', style: T.h2)),
                  SteelIconButton(
                    icon: Icons.close_rounded,
                    tooltip: '关闭',
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              SizedBox(height: 12),
              SteelField(
                hint: '搜索品牌',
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
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    _option(
                      title: '独立店铺',
                      subtitle: '不共享菜单，菜品全部自己维护',
                      icon: Icons.storefront_rounded,
                      value: '',
                    ),
                    for (final brand in list)
                      Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: _option(
                          title: brand.name.isEmpty ? '未命名品牌' : brand.name,
                          subtitle:
                              '${brand.dishes.length} 道共享菜${brand.category.isEmpty ? '' : ' · ${brand.category}'}',
                          icon: Icons.business_rounded,
                          value: brand.id,
                        ),
                      ),
                    if (list.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 22),
                        child: AppText(
                          '没有匹配的品牌',
                          style: T.small,
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _option({
    required String title,
    required String subtitle,
    required IconData icon,
    required String value,
  }) {
    final selected = widget.selectedId == value;
    return HoverPanel(
      selected: selected,
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: () => Navigator.of(context).pop(value),
      child: Row(
        children: [
          Icon(
            icon,
            size: 17,
            color: selected ? Steel.ember : Steel.faint,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  title,
                  style: T.bodyStrong.copyWith(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 2),
                AppText(subtitle, style: T.tiny),
              ],
            ),
          ),
          if (selected)
            Icon(Icons.check_rounded, size: 16, color: Steel.ember),
        ],
      ),
    );
  }
}
