import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/image_store.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../widgets/steel_image.dart';
import '../widgets/price_editor.dart';
import '../widgets/steel_widgets.dart';

class RecipeEditPage extends StatefulWidget {
  const RecipeEditPage({super.key, this.recipe});

  final Recipe? recipe;

  @override
  State<RecipeEditPage> createState() => _RecipeEditPageState();
}

class _RecipeEditPageState extends State<RecipeEditPage> {
  late final TextEditingController _title;
  late final TextEditingController _summary;
  late final TextEditingController _minutes;
  late final TextEditingController _servings;
  late final TextEditingController _tags;
  late final List<_IngredientDraft> _ingredients;
  late final List<_StepDraft> _steps;

  String? _cover;
  double _rating = 0;
  PriceInfo _price = const PriceInfo();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final recipe = widget.recipe;
    _title = TextEditingController(text: recipe?.title ?? '');
    _summary = TextEditingController(text: recipe?.summary ?? '');
    _minutes = TextEditingController(
      text: recipe == null || recipe.minutes == 0 ? '' : '${recipe.minutes}',
    );
    _servings = TextEditingController(
      text: recipe == null || recipe.servings == 0 ? '' : '${recipe.servings}',
    );
    _tags = TextEditingController(text: recipe?.tags.join(' ') ?? '');
    _cover = recipe?.cover;
    _rating = recipe?.rating ?? 0;
    _price = recipe?.price ?? const PriceInfo();
    _ingredients = [
      for (final item in recipe?.ingredients ?? const <Ingredient>[])
        _IngredientDraft.from(item),
    ];
    _steps = [
      for (final item in recipe?.steps ?? const <RecipeStep>[])
        _StepDraft.from(item),
    ];
    if (_ingredients.isEmpty) _ingredients.add(_IngredientDraft());
    if (_steps.isEmpty) _steps.add(_StepDraft());
  }

  @override
  void dispose() {
    _title.dispose();
    _summary.dispose();
    _minutes.dispose();
    _servings.dispose();
    _tags.dispose();
    for (final item in _ingredients) {
      item.dispose();
    }
    for (final item in _steps) {
      item.dispose();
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

  Future<void> _pickInto(void Function(String name) assign) async {
    final name = await _pickImage();
    if (name == null || !mounted) return;
    setState(() => assign(name));
  }

  void _moveStep(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _steps.length) return;
    setState(() {
      final item = _steps.removeAt(index);
      _steps.insert(target, item);
    });
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      toast(context, '先给这道菜起个名字');
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now();
    final recipe = Recipe(
      id: widget.recipe?.id,
      title: title,
      summary: _summary.text.trim(),
      cover: _cover,
      minutes: int.tryParse(_minutes.text.trim()) ?? 0,
      servings: int.tryParse(_servings.text.trim()) ?? 0,
      rating: _rating,
      price: _price,
      tags: _tags.text
          .split(RegExp(r'[,，、\s]+'))
          .where((item) => item.isNotEmpty)
          .toList(),
      ingredients: [
        for (final draft in _ingredients)
          if (draft.name.text.trim().isNotEmpty) draft.toModel(),
      ],
      steps: [
        for (final draft in _steps)
          if (draft.description.text.trim().isNotEmpty ||
              draft.title.text.trim().isNotEmpty ||
              draft.image != null)
            draft.toModel(),
      ],
      createdAt: widget.recipe?.createdAt ?? now,
      updatedAt: now,
    );

    await context.read<AppState>().saveRecipe(recipe);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.recipe != null;
    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: editing ? 'EDIT / 编辑菜谱' : 'NEW / 新建菜谱',
            title: editing ? '编辑菜谱' : '新建菜谱',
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
                    _coverBlock(),
                    const SizedBox(height: 20),
                    SteelField(
                      label: '菜名',
                      controller: _title,
                      hint: '例如：铸铁锅番茄牛腩',
                      autofocus: !editing,
                    ),
                    const SizedBox(height: 14),
                    SteelField(
                      label: '一句话简介',
                      controller: _summary,
                      hint: '可选，卡片上会显示这一行',
                      maxLines: 2,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: SteelField(
                            label: '时长（分钟）',
                            controller: _minutes,
                            hint: '45',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SteelField(
                            label: '份量（人份）',
                            controller: _servings,
                            hint: '2',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SteelField(
                      label: '标签',
                      controller: _tags,
                      hint: '空格或逗号分隔，例如：快手 川菜 下饭',
                      helper: '标签会出现在筛选栏里',
                    ),
                    const SizedBox(height: 16),
                    PriceEditor(
                      initial: _price,
                      onChanged: (price) => _price = price,
                      hint: '这道菜的参考价；0 表示没设，随机时不影响价格目标',
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text('我的评分', style: T.kicker),
                        const SizedBox(width: 12),
                        RatingStars(
                          value: _rating,
                          size: 18,
                          onChanged: (value) =>
                              setState(() => _rating = value),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _rating == 0 ? '未评分' : _rating.toStringAsFixed(1),
                          style: T.tiny,
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    SectionLabel(
                      text: '材料 · INGREDIENTS',
                      trailing: SteelButton(
                        label: '添加材料',
                        icon: Icons.add_rounded,
                        kind: SteelButtonKind.ghost,
                        dense: true,
                        onTap: () =>
                            setState(() => _ingredients.add(_IngredientDraft())),
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < _ingredients.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ingredientRow(i),
                      ),
                    const SizedBox(height: 22),
                    SectionLabel(
                      text: '步骤 · STEPS',
                      trailing: SteelButton(
                        label: '添加步骤',
                        icon: Icons.add_rounded,
                        kind: SteelButtonKind.ghost,
                        dense: true,
                        onTap: () => setState(() => _steps.add(_StepDraft())),
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < _steps.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _stepCard(i),
                      ),
                    const SizedBox(height: 6),
                    SteelButton(
                      label: '再添加一个步骤',
                      icon: Icons.add_rounded,
                      kind: SteelButtonKind.ghost,
                      expand: true,
                      onTap: () => setState(() => _steps.add(_StepDraft())),
                    ),
                    const SizedBox(height: 26),
                    SteelButton(
                      label: _saving ? '保存中…' : '保存菜谱',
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

  Widget _coverBlock() {
    return SizedBox(
      height: 268,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          fit: StackFit.expand,
          children: [
            SteelImage(name: _cover, icon: Icons.add_photo_alternate_outlined),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.center,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xB3000000)],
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
                      onTap: () => setState(() => _cover = null),
                    ),
                    const SizedBox(width: 8),
                  ],
                  SteelButton(
                    label: _cover == null ? '添加封面' : '更换封面',
                    icon: Icons.image_rounded,
                    dense: true,
                    onTap: () => _pickInto((name) => _cover = name),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ingredientRow(int index) {
    final draft = _ingredients[index];
    return SteelPanel(
      padding: const EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ImageSlot(
            name: draft.image,
            size: 62,
            onTap: () => _pickInto((name) => draft.image = name),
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
                        hint: '材料名，例如 牛腩',
                        dense: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: SteelField(
                        controller: draft.amount,
                        hint: '用量，例如 500g',
                        dense: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SteelField(
                  controller: draft.note,
                  hint: '说明（可选）：切法、替代品、购买提示',
                  dense: true,
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          SteelIconButton(
            icon: Icons.close_rounded,
            tooltip: '删除材料',
            color: Steel.faint,
            onTap: () => setState(() => _ingredients.removeAt(index)),
          ),
        ],
      ),
    );
  }

  Widget _stepCard(int index) {
    final draft = _steps[index];
    return SteelPanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Steel.a(Steel.ember, 0.08),
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: Steel.a(Steel.ember, 0.5)),
                ),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Steel.ember,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '步骤 ${index + 1}',
                  style: T.kicker.copyWith(letterSpacing: 1.4),
                ),
              ),
              SteelIconButton(
                icon: Icons.arrow_upward_rounded,
                tooltip: '上移',
                onTap: index == 0 ? null : () => _moveStep(index, -1),
              ),
              SteelIconButton(
                icon: Icons.arrow_downward_rounded,
                tooltip: '下移',
                onTap: index == _steps.length - 1
                    ? null
                    : () => _moveStep(index, 1),
              ),
              SteelIconButton(
                icon: Icons.close_rounded,
                tooltip: '删除步骤',
                color: Steel.faint,
                onTap: () => setState(() => _steps.removeAt(index)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SteelField(
                  controller: draft.title,
                  hint: '这一步做什么（可选标题）',
                  dense: true,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 96,
                child: SteelField(
                  controller: draft.minutes,
                  hint: '分钟',
                  dense: true,
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SteelField(
            controller: draft.description,
            hint: '说明：火候、时间、手感、判断标准……',
            dense: true,
            maxLines: 4,
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ImageSlot(
                name: draft.image,
                size: 68,
                onTap: () => _pickInto((name) => draft.image = name),
                onClear: () => setState(() => draft.image = null),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  draft.image == null
                      ? '给这一步配张图，下次照着做更稳。'
                      : '已添加图片，点击图片可替换。',
                  style: T.tiny,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IngredientDraft {
  _IngredientDraft({String? id}) : id = id ?? newId();

  _IngredientDraft.from(Ingredient item) : id = item.id {
    name.text = item.name;
    amount.text = item.amount;
    note.text = item.note;
    image = item.image;
  }

  final String id;
  final TextEditingController name = TextEditingController();
  final TextEditingController amount = TextEditingController();
  final TextEditingController note = TextEditingController();
  String? image;

  void dispose() {
    name.dispose();
    amount.dispose();
    note.dispose();
  }

  Ingredient toModel() => Ingredient(
    id: id,
    name: name.text.trim(),
    amount: amount.text.trim(),
    note: note.text.trim(),
    image: image,
  );
}

class _StepDraft {
  _StepDraft({String? id}) : id = id ?? newId();

  _StepDraft.from(RecipeStep item) : id = item.id {
    title.text = item.title;
    description.text = item.description;
    minutes.text = item.minutes == 0 ? '' : '${item.minutes}';
    image = item.image;
  }

  final String id;
  final TextEditingController title = TextEditingController();
  final TextEditingController description = TextEditingController();
  final TextEditingController minutes = TextEditingController();
  String? image;

  void dispose() {
    title.dispose();
    description.dispose();
    minutes.dispose();
  }

  RecipeStep toModel() => RecipeStep(
    id: id,
    title: title.text.trim(),
    description: description.text.trim(),
    minutes: int.tryParse(minutes.text.trim()) ?? 0,
    image: image,
  );
}
