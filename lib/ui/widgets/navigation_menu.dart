import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../ui/widgets/steel_widgets.dart';
import '../pages/calendar_page.dart';
import '../pages/random_page.dart';
import '../pages/search_page.dart';
import '../pages/shopping_page.dart';
import '../pages/timer_page.dart';

/// 手机端「更多」面板：底栏放不下的页面与常用入口都从这里进入。
class MoreSheet extends StatelessWidget {
  const MoreSheet({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  static const List<({int index, String label, IconData icon})> pages = [
    (index: 0, label: '总览', icon: Icons.grid_view_rounded),
    (index: 1, label: '菜谱', icon: Icons.menu_book_rounded),
    (index: 2, label: '品牌', icon: Icons.business_rounded),
    (index: 3, label: '店铺', icon: Icons.storefront_rounded),
    (index: 4, label: '用餐', icon: Icons.restaurant_menu_rounded),
    (index: 5, label: '统计', icon: Icons.bar_chart_rounded),
    (index: 6, label: '设置', icon: Icons.tune_rounded),
  ];

  static Future<void> show(
    BuildContext context,
    ValueChanged<int> onNavigate,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Steel.bgDeep,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
        side: BorderSide(color: Steel.line),
      ),
      builder: (_) => MoreSheet(onNavigate: onNavigate),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final tabs = app.mobileTabs;

    void closeThen(VoidCallback action) {
      Navigator.of(context).pop();
      action();
    }

    Widget tile({
      required IconData icon,
      required String label,
      required String hint,
      required VoidCallback onTap,
    }) {
      return HoverPanel(
        onTap: onTap,
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 18, color: Steel.ember),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(label, style: T.bodyStrong),
                  AppText(hint, style: T.tiny),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 16, color: Steel.faint),
          ],
        ),
      );
    }

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(width: 40, height: 3, color: Steel.lineHi),
              ),
              SizedBox(height: 14),
              SectionLabel(text: '页面 · PAGES'),
              SizedBox(height: 10),
              for (final page in pages)
                Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: tile(
                    icon: page.icon,
                    label: page.label,
                    hint: tabs.contains(_idFor(page.index))
                        ? '已在底栏'
                        : '打开页面',
                    onTap: () => closeThen(() => onNavigate(page.index)),
                  ),
                ),
              SizedBox(height: 12),
              SectionLabel(text: '快捷 · SHORTCUTS'),
              SizedBox(height: 10),
              tile(
                icon: Icons.casino_rounded,
                label: '随机决定',
                hint: '今天吃什么',
                onTap: () => closeThen(
                  () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => RandomPage()),
                  ),
                ),
              ),
              SizedBox(height: 8),
              tile(
                icon: Icons.search_rounded,
                label: '全局搜索',
                hint: '搜遍所有记录',
                onTap: () => closeThen(
                  () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SearchPage(onNavigate: onNavigate),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 8),
              tile(
                icon: Icons.shopping_basket_outlined,
                label: '购物清单',
                hint: '把菜谱材料整理成清单',
                onTap: () => closeThen(
                  () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => ShoppingPage()),
                  ),
                ),
              ),
              SizedBox(height: 8),
              tile(
                icon: Icons.calendar_month_rounded,
                label: '吃饭日历',
                hint: '按日期回看用餐',
                onTap: () => closeThen(
                  () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => CalendarPage()),
                  ),
                ),
              ),
              SizedBox(height: 8),
              tile(
                icon: Icons.timer_rounded,
                label: '计时面板',
                hint: '查看运行中的计时器',
                onTap: () => closeThen(
                  () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const TimerPage()),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _idFor(int index) => [
    'overview',
    'recipes',
    'brands',
    'shops',
    'meals',
    'stats',
    'settings',
  ][index];
}
