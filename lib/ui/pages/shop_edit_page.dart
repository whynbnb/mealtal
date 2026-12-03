import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/image_store.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../widgets/steel_image.dart';
import '../widgets/steel_widgets.dart';

class ShopEditPage extends StatefulWidget {
  const ShopEditPage({super.key, this.shop});

  final Shop? shop;

  @override
  State<ShopEditPage> createState() => _ShopEditPageState();
}

class _ShopEditPageState extends State<ShopEditPage> {
  static const List<String> _presetCategories = [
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
  late final TextEditingController _address;
  late final TextEditingController _phone;
  late final TextEditingController _note;
  late final List<_DishDraft> _dishes;
  late final List<String> _images;

  double _rating = 0;
  bool _favorite = false;
  bool _delivery = true;
  bool _dineIn = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final shop = widget.shop;
    _name = TextEditingController(text: shop?.name ?? '');
    _category = TextEditingController(text: shop?.category ?? '');
    _address = TextEditingController(text: shop?.address ?? '');
    _phone = TextEditingController(text: shop?.phone ?? '');
    _note = TextEditingController(text: shop?.note ?? '');
    _rating = shop?.rating ?? 0;
    _favorite = shop?.favorite ?? false;
    _delivery = shop?.delivery ?? true;
    _dineIn = shop?.dineIn ?? true;
    _images = [...?shop?.images];
    _dishes = [
      for (final dish in shop?.dishes ?? const <ShopDish>[])
        _DishDraft.from(dish),
    ];
    if (_dishes.isEmpty) _dishes.add(_DishDraft());
  }

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _address.dispose();
    _phone.dispose();
    _note.dispose();
    for (final dish in _dishes) {
      dish.dispose();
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
    final shop = Shop(
      id: widget.shop?.id,
      name: name,
      category: _category.text.trim(),
      address: _address.text.trim(),
      phone: _phone.text.trim(),
      rating: _rating,
      note: _note.text.trim(),
      images: _images,
      dishes: [
        for (final draft in _dishes)
          if (draft.name.text.trim().isNotEmpty) draft.toModel(),
      ],
      favorite: _favorite,
      delivery: _delivery,
      dineIn: _dineIn,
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
      message: '「${shop.name}」的菜单、照片和用餐记录都会被移除，无法恢复。',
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
                constraints: const BoxConstraints(maxWidth: 840),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 72),
                  children: [
                    SteelField(
                      label: '店名',
                      controller: _name,
                      hint: '例如：巷口那家牛肉面',
                      autofocus: !editing,
                    ),
                    const SizedBox(height: 16),
                    SteelField(
                      label: '类型',
                      controller: _category,
                      hint: '中餐 / 面馆 / 咖啡……',
                    ),
                    const SizedBox(height: 8),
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
                    const SizedBox(height: 18),
                    Text('经营方式', style: T.kicker),
                    const SizedBox(height: 8),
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
                    const SizedBox(height: 16),
                    SteelField(
                      label: '地址',
                      controller: _address,
                      hint: '写到能找到的详细程度',
                    ),
                    const SizedBox(height: 14),
                    SteelField(
                      label: '电话',
                      controller: _phone,
                      hint: '可选',
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Text('评分', style: T.kicker),
                        const SizedBox(width: 12),
                        RatingStars(
                          value: _rating,
                          size: 20,
                          onChanged: (value) =>
                              setState(() => _rating = value),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _rating == 0 ? '未评分' : _rating.toStringAsFixed(1),
                          style: T.tiny,
                        ),
                        const Spacer(),
                        SteelChip(
                          label: '收藏',
                          icon: Icons.favorite_rounded,
                          dense: true,
                          selected: _favorite,
                          onTap: () =>
                              setState(() => _favorite = !_favorite),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SteelField(
                      label: '备注',
                      controller: _note,
                      hint: '必点什么、几点去不用排队、避雷……',
                      maxLines: 4,
                    ),
                    const SizedBox(height: 26),
                    SectionLabel(text: '照片 · PHOTOS'),
                    const SizedBox(height: 10),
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
                              child: const Icon(
                                Icons.add_photo_alternate_outlined,
                                size: 20,
                                color: Steel.faint,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    SectionLabel(
                      text: '招牌菜 · DISHES',
                      trailing: SteelButton(
                        label: '添加菜品',
                        icon: Icons.add_rounded,
                        kind: SteelButtonKind.ghost,
                        dense: true,
                        onTap: () => setState(() => _dishes.add(_DishDraft())),
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < _dishes.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _dishRow(i),
                      ),
                    const SizedBox(height: 24),
                    SteelButton(
                      label: _saving ? '保存中…' : '保存小店',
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

  Widget _dishRow(int index) {
    final draft = _dishes[index];
    return SteelPanel(
      padding: const EdgeInsets.all(10),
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
          const SizedBox(width: 10),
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
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: SteelField(
                        controller: draft.price,
                        hint: '价格',
                        prefixText: '¥ ',
                        dense: true,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SteelField(
                  controller: draft.note,
                  hint: '口味备注（可选）：加辣、少面、必点……',
                  dense: true,
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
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
