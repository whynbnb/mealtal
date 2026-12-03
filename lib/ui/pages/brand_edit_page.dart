import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/image_store.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../widgets/steel_image.dart';
import '../widgets/steel_widgets.dart';

class BrandEditPage extends StatefulWidget {
  const BrandEditPage({super.key, this.brand});

  final Brand? brand;

  @override
  State<BrandEditPage> createState() => _BrandEditPageState();
}

class _BrandEditPageState extends State<BrandEditPage> {
  static const List<String> _presetCategories = [
    '快餐',
    '汉堡',
    '炸鸡',
    '咖啡',
    '奶茶',
    '火锅',
    '烧烤',
    '面馆',
  ];

  late final TextEditingController _name;
  late final TextEditingController _category;
  late final TextEditingController _tags;
  late final TextEditingController _note;
  late final List<_BrandDishDraft> _dishes;

  String? _cover;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final brand = widget.brand;
    _name = TextEditingController(text: brand?.name ?? '');
    _category = TextEditingController(text: brand?.category ?? '');
    _tags = TextEditingController(text: brand?.tags.join(' ') ?? '');
    _note = TextEditingController(text: brand?.note ?? '');
    _cover = brand?.cover;
    _dishes = [
      for (final dish in brand?.dishes ?? const <BrandDish>[])
        _BrandDishDraft.from(dish),
    ];
    if (_dishes.isEmpty) _dishes.add(_BrandDishDraft());
  }

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _tags.dispose();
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

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      toast(context, '先给品牌起个名字');
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now();
    final brand = Brand(
      id: widget.brand?.id,
      name: name,
      category: _category.text.trim(),
      tags: splitTags(_tags.text),
      note: _note.text.trim(),
      cover: _cover,
      dishes: [
        for (final draft in _dishes)
          if (draft.name.text.trim().isNotEmpty) draft.toModel(),
      ],
      createdAt: widget.brand?.createdAt ?? now,
      updatedAt: now,
    );
    await context.read<AppState>().saveBrand(brand);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.brand != null;
    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: editing ? 'EDIT / 编辑品牌' : 'NEW / 新建品牌',
            title: editing ? '编辑品牌' : '新建品牌',
            onBack: () => Navigator.of(context).maybePop(),
            actions: [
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
                    SizedBox(
                      height: 190,
                      width: double.infinity,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            SteelImage(
                              name: _cover,
                              icon: Icons.business_rounded,
                            ),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.center,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Color(0xB3000000),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              right: 12,
                              bottom: 12,
                              child: Row(
                                children: [
                                  if (_cover != null) ...[
                                    SteelButton(
                                      label: '移除',
                                      kind: SteelButtonKind.ghost,
                                      dense: true,
                                      onTap: () =>
                                          setState(() => _cover = null),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  SteelButton(
                                    label: _cover == null ? '添加封面' : '更换封面',
                                    icon: Icons.image_rounded,
                                    dense: true,
                                    onTap: () async {
                                      final name = await _pickImage();
                                      if (name == null || !mounted) return;
                                      setState(() => _cover = name);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SteelField(
                      label: '品牌名',
                      controller: _name,
                      hint: '例如：KFC / 麦当劳',
                      autofocus: !editing,
                    ),
                    const SizedBox(height: 14),
                    SteelField(
                      label: '类型',
                      controller: _category,
                      hint: '快餐 / 炸鸡 / 咖啡……',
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
                    const SizedBox(height: 14),
                    SteelField(
                      label: '标签',
                      controller: _tags,
                      hint: '快餐 自助餐 24 小时',
                      helper: '旗下门店会继承这些标签，随机决定时可以直接按它们筛。',
                    ),
                    const SizedBox(height: 14),
                    SteelField(
                      label: '备注',
                      controller: _note,
                      hint: '品牌介绍、会员日、外卖偏好……',
                      maxLines: 3,
                    ),
                    const SizedBox(height: 26),
                    SectionLabel(
                      text: '共享菜单 · SHARED MENU',
                      trailing: SteelButton(
                        label: '添加菜品',
                        icon: Icons.add_rounded,
                        kind: SteelButtonKind.ghost,
                        dense: true,
                        onTap: () =>
                            setState(() => _dishes.add(_BrandDishDraft())),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '这里维护默认价。门店没有单独定价时，会跟随这里的价格变化。',
                      style: T.tiny,
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < _dishes.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _dishRow(i),
                      ),
                    const SizedBox(height: 22),
                    SteelButton(
                      label: _saving ? '保存中…' : '保存品牌',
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
                        hint: '菜品名，例如 香辣鸡腿堡',
                        dense: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: SteelField(
                        controller: draft.price,
                        hint: '默认价',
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
                  hint: '备注（可选）：规格、套餐、辣度……',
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

class _BrandDishDraft {
  _BrandDishDraft({String? id}) : id = id ?? newId();

  _BrandDishDraft.from(BrandDish dish) : id = dish.id {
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

  BrandDish toModel() => BrandDish(
    id: id,
    name: name.text.trim(),
    price: double.tryParse(price.text.trim()) ?? 0,
    note: note.text.trim(),
    image: image,
  );
}
