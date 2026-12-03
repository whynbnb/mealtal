import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/image_store.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../widgets/steel_image.dart';
import '../widgets/steel_widgets.dart';

class TakeoutEditPage extends StatefulWidget {
  const TakeoutEditPage({super.key, this.takeout});

  final Takeout? takeout;

  @override
  State<TakeoutEditPage> createState() => _TakeoutEditPageState();
}

class _TakeoutEditPageState extends State<TakeoutEditPage> {
  static const List<String> _platforms = ['美团', '饿了么', '堂食', '自取', '其他'];

  late final TextEditingController _shop;
  late final TextEditingController _dishes;
  late final TextEditingController _price;
  late final TextEditingController _note;

  String _platform = '';
  double _rating = 0;
  DateTime _date = DateTime.now();
  String? _image;
  bool _favorite = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.takeout;
    _shop = TextEditingController(text: item?.shopName ?? '');
    _dishes = TextEditingController(text: item?.dishes ?? '');
    _price = TextEditingController(
      text: item == null || item.price == 0
          ? ''
          : fmtMoneyShort(item.price),
    );
    _note = TextEditingController(text: item?.note ?? '');
    _platform = item?.platform ?? '';
    _rating = item?.rating ?? 0;
    _date = item?.orderedAt ?? DateTime.now();
    _image = item?.image;
    _favorite = item?.favorite ?? false;
  }

  @override
  void dispose() {
    _shop.dispose();
    _dishes.dispose();
    _price.dispose();
    _note.dispose();
    super.dispose();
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
      helpText: '选择下单日期',
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
  }

  Future<void> _save() async {
    final shop = _shop.text.trim();
    if (shop.isEmpty) {
      toast(context, '先写一下店名');
      return;
    }
    setState(() => _saving = true);
    final item = Takeout(
      id: widget.takeout?.id,
      shopName: shop,
      platform: _platform,
      dishes: _dishes.text.trim(),
      price: double.tryParse(_price.text.trim()) ?? 0,
      rating: _rating,
      orderedAt: _date,
      note: _note.text.trim(),
      image: _image,
      favorite: _favorite,
    );
    await context.read<AppState>().saveTakeout(item);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final item = widget.takeout;
    if (item == null) return;
    final ok = await confirmAction(
      context,
      title: '删除这条外卖记录？',
      message: '「${item.shopName}」的这顿饭会被移除，无法恢复。',
      confirmLabel: '删除',
      danger: true,
    );
    if (!ok || !mounted) return;
    await context.read<AppState>().deleteTakeout(item.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.takeout != null;
    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: editing ? 'EDIT / 编辑外卖' : 'NEW / 记录外卖',
            title: editing ? '编辑外卖记录' : '记录一顿外卖',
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
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 64),
                  children: [
                    SteelField(
                      label: '店名',
                      controller: _shop,
                      hint: '例如：楼下那家兰州拉面',
                      autofocus: !editing,
                    ),
                    const SizedBox(height: 16),
                    Text('平台 / 方式', style: T.kicker),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final item in _platforms)
                          SteelChip(
                            label: item,
                            dense: true,
                            selected: _platform == item,
                            onTap: () => setState(
                              () => _platform = _platform == item ? '' : item,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SteelField(
                      label: '点了什么',
                      controller: _dishes,
                      hint: '例如：牛肉面 + 卤蛋 + 冰峰',
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: SteelField(
                            label: '金额',
                            controller: _price,
                            hint: '32',
                            prefixText: '¥ ',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('日期', style: T.kicker),
                              const SizedBox(height: 7),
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
                                  const SizedBox(width: 8),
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
                          label: '收藏这家',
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
                      hint: '好吃 / 踩雷 / 下次点什么',
                      maxLines: 3,
                    ),
                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ImageSlot(
                          name: _image,
                          size: 72,
                          onTap: _pickImage,
                          onClear: () => setState(() => _image = null),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('小票 / 餐品照片', style: T.kicker),
                              const SizedBox(height: 6),
                              Text(
                                _image == null
                                    ? '拍张小票或餐品，方便以后回忆价格和分量。'
                                    : '已添加图片，点击图片可替换。',
                                style: T.tiny,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    SteelButton(
                      label: _saving ? '保存中…' : '保存记录',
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
}
