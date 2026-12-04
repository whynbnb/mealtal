import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/steel_theme.dart';
import '../widgets/steel_widgets.dart';
import '../pages/duplicate_merge_page.dart';
import '../pages/meal_edit_page.dart';
import '../pages/media_cleanup_page.dart';
import '../pages/random_page.dart';
import '../pages/recipe_edit_page.dart';
import '../pages/search_page.dart';
import '../pages/timer_page.dart';
import '../pages/trash_page.dart';

class Command {
  const Command({
    required this.label,
    required this.hint,
    required this.icon,
    required this.run,
  });

  final String label;
  final String hint;
  final IconData icon;
  final VoidCallback run;
}

/// ⌘K / Ctrl+K 打开的命令面板。
class CommandPalette extends StatefulWidget {
  const CommandPalette({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  State<CommandPalette> createState() => _CommandPaletteState();
}

class _CommandPaletteState extends State<CommandPalette> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<Command> _commands(BuildContext context) {
    final root = Navigator.of(context);
    void closeThen(VoidCallback action) {
      root.pop();
      action();
    }

    return [
      for (var i = 0; i < 7; i++)
        Command(
          label: const ['总览', '菜谱', '品牌', '店铺', '用餐', '统计', '设置'][i],
          hint: '打开页面',
          icon: const [
            Icons.grid_view_rounded,
            Icons.menu_book_rounded,
            Icons.business_rounded,
            Icons.storefront_rounded,
            Icons.restaurant_menu_rounded,
            Icons.bar_chart_rounded,
            Icons.tune_rounded,
          ][i],
          run: () {
            root.pop();
            widget.onNavigate(i);
          },
        ),
      Command(
        label: '新建菜谱',
        hint: '写一道新菜',
        icon: Icons.add_rounded,
        run: () => closeThen(
          () => root.push(
            MaterialPageRoute<void>(builder: (_) => RecipeEditPage()),
          ),
        ),
      ),
      Command(
        label: '记一顿',
        hint: '新增用餐记录',
        icon: Icons.receipt_long_rounded,
        run: () => closeThen(
          () => root.push(
            MaterialPageRoute<void>(builder: (_) => MealEditPage()),
          ),
        ),
      ),
      Command(
        label: '今天吃什么',
        hint: '随机决定',
        icon: Icons.casino_rounded,
        run: () => closeThen(
          () => root.push(
            MaterialPageRoute<void>(builder: (_) => RandomPage()),
          ),
        ),
      ),
      Command(
        label: '全局搜索',
        hint: '搜遍所有记录',
        icon: Icons.search_rounded,
        run: () => closeThen(
          () => root.push(
            MaterialPageRoute<void>(
              builder: (_) => SearchPage(onNavigate: widget.onNavigate),
            ),
          ),
        ),
      ),
      Command(
        label: '计时面板',
        hint: '查看运行中的计时器',
        icon: Icons.timer_rounded,
        run: () => closeThen(
          () => root.push(
            MaterialPageRoute<void>(builder: (_) => const TimerPage()),
          ),
        ),
      ),
      Command(
        label: '回收站',
        hint: '恢复删除的记录',
        icon: Icons.restore_from_trash_rounded,
        run: () => closeThen(
          () => root.push(
            MaterialPageRoute<void>(builder: (_) => const TrashPage()),
          ),
        ),
      ),
      Command(
        label: '图片清理',
        hint: '清理孤儿图片',
        icon: Icons.cleaning_services_outlined,
        run: () => closeThen(
          () => root.push(
            MaterialPageRoute<void>(builder: (_) => const MediaCleanupPage()),
          ),
        ),
      ),
      Command(
        label: '合并重复数据',
        hint: '菜谱 / 品牌 / 店铺',
        icon: Icons.merge_type_rounded,
        run: () => closeThen(
          () => root.push(
            MaterialPageRoute<void>(
              builder: (_) => const DuplicateMergePage(),
            ),
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final all = _commands(context);
    final results = query.isEmpty
        ? all
        : all
            .where(
              (command) =>
                  command.label.toLowerCase().contains(query) ||
                  command.hint.toLowerCase().contains(query),
            )
            .toList();

    return Dialog(
      backgroundColor: Steel.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Steel.lineHi),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 520, maxHeight: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(18, 18, 18, 10),
              child: SteelField(
                controller: _controller,
                hint: '输入命令或页面名…',
                autofocus: true,
                suffixIcon: Icon(
                  Icons.keyboard_command_key_rounded,
                  size: 16,
                  color: Steel.ember,
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Divider(height: 1, color: Steel.line),
            Flexible(
              child: SingleChildScrollView(
                child: results.isEmpty
                    ? Padding(
                      padding: EdgeInsets.all(24),
                      child: AppText('没有匹配的命令。', style: T.small),
                    )
                    : Column(
                      children: [
                        for (final command in results)
                          HoverPanel(
                            onTap: command.run,
                            padding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Icon(command.icon, size: 17, color: Steel.ember),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AppText(command.label, style: T.bodyStrong),
                                      AppText(command.hint, style: T.tiny),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 16,
                                  color: Steel.faint,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
