import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../state/timer_service.dart';
import '../theme/steel_theme.dart';
import 'widgets/command_palette.dart';
import 'widgets/navigation_menu.dart';
import 'pages/brands_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/meals_page.dart';
import 'pages/recipes_page.dart';
import 'pages/settings_page.dart';
import 'pages/stats_page.dart';
import 'pages/timer_page.dart';
import 'pages/shops_page.dart';

List<({String id, String label, String en, IconData icon})> _navItems = [
  (id: 'overview', label: '总览', en: 'OVERVIEW', icon: Icons.grid_view_rounded),
  (id: 'recipes', label: '菜谱', en: 'RECIPES', icon: Icons.menu_book_rounded),
  (id: 'brands', label: '品牌', en: 'BRANDS', icon: Icons.business_rounded),
  (id: 'shops', label: '店铺', en: 'PLACES', icon: Icons.storefront_rounded),
  (id: 'meals', label: '用餐', en: 'MEALS', icon: Icons.restaurant_menu_rounded),
  (id: 'stats', label: '统计', en: 'STATS', icon: Icons.bar_chart_rounded),
  (id: 'settings', label: '设置', en: 'SYSTEM', icon: Icons.tune_rounded),
];

class ShellPage extends StatefulWidget {
  ShellPage({super.key});

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  int _index = 0;

  void _go(int index) => setState(() => _index = index);

  void _openCommands() {
    showDialog<void>(
      context: context,
      barrierColor: Steel.a(Colors.black, 0.66),
      builder: (_) => CommandPalette(onNavigate: _go),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 只有底栏配置变化时才重建整个壳；数据变化由各页面自己监听。
    final tabs = context.select<AppState, List<String>>(
      (app) => app.mobileTabs,
    );
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final tabIndices = [
      for (final id in tabs) _navItems.indexWhere((item) => item.id == id),
    ]..removeWhere((index) => index < 0);

    final pages = <Widget>[
      DashboardPage(
        onNavigate: _go,
        onMore: () => MoreSheet.show(context, _go),
      ),
      RecipesPage(),
      BrandsPage(),
      ShopsPage(),
      MealsPage(),
      StatsPage(),
      SettingsPage(),
    ];

    return Focus(
      autofocus: true,
      child: CallbackShortcuts(
        bindings: {
          SingleActivator(LogicalKeyboardKey.keyK, meta: true): _openCommands,
          SingleActivator(LogicalKeyboardKey.keyK, control: true):
              _openCommands,
        },
        child: Scaffold(
          backgroundColor: Steel.bg,
          body: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _GridPainter()),
                ),
              ),
              Positioned(
                top: wide ? 12 : null,
                bottom: wide ? null : 12,
                right: wide ? 248 : 16,
                child: _TimerBadge(),
              ),
              Row(
                children: [
                  if (wide)
                    _Sidebar(
                      index: _index,
                      onSelect: _go,
                      onCommands: _openCommands,
                    ),
                  Expanded(
                    child: SafeArea(
                      bottom: false,
                      child: IndexedStack(index: _index, children: pages),
                    ),
                  ),
                ],
              ),
            ],
          ),
          bottomNavigationBar: wide
              ? null
              : _BottomBar(
                  indices: tabIndices,
                  index: _index,
                  onSelect: _go,
                  onMore: () => MoreSheet.show(context, _go),
                ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  _Sidebar({
    required this.index,
    required this.onSelect,
    required this.onCommands,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onCommands;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 236,
      decoration: BoxDecoration(
        color: Steel.bgDeep,
        border: Border(right: BorderSide(color: Steel.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, 26, 20, 22),
            child: Row(
              children: [
                Container(width: 7, height: 28, color: Steel.ember),
                SizedBox(width: 11),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      '钢与铁',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                        color: Steel.text,
                        height: 1.15,
                      ),
                    ),
                    SizedBox(height: 3),
                    AppText(
                      'MEALTAL',
                      style: T.kickerEmber.copyWith(letterSpacing: 3.6),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Steel.line),
          SizedBox(height: 12),
          for (var i = 0; i < _navItems.length; i++)
            _NavTile(
              key: ValueKey<String>('nav-$i'),
              item: _navItems[i],
              selected: i == index,
              onTap: () => onSelect(i),
            ),
          Divider(height: 1, color: Steel.line),
          SizedBox(height: 6),
          _NavTile(
            key: const ValueKey<String>('nav-commands'),
            item: (
              id: 'commands',
              label: '命令面板',
              en: '⌘K',
              icon: Icons.keyboard_command_key_rounded,
            ),
            selected: false,
            onTap: onCommands,
          ),
          Spacer(),
        ],
      ),
    );
  }
}

class _NavTile extends StatefulWidget {
  const _NavTile({
    super.key,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final ({String id, String label, String en, IconData icon}) item;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_NavTile> createState() => _NavTileState();
}

class _NavTileState extends State<_NavTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.selected;
    final bg = active
        ? Steel.a(Steel.ember, 0.09)
        : (_hover ? Steel.panel : Colors.transparent);
    final fg = active ? Steel.ember : (_hover ? Steel.text : Steel.dim);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: Duration(milliseconds: 130),
            height: 44,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(4),
              border: Border(
                left: BorderSide(
                  color: active ? Steel.ember : Colors.transparent,
                  width: 2,
                ),
              ),
            ),
            child: Row(
              children: [
                SizedBox(width: 12),
                Icon(widget.item.icon, size: 17, color: fg),
                SizedBox(width: 11),
                Expanded(
                  child: AppText(
                    widget.item.label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      letterSpacing: 1.2,
                      color: fg,
                    ),
                  ),
                ),
                AppText(
                  widget.item.en,
                  style: T.mono.copyWith(
                    fontSize: 8.5,
                    letterSpacing: 1.2,
                    color: active
                        ? Steel.a(Steel.ember, 0.8)
                        : Steel.a(Steel.faint, 0.75),
                  ),
                ),
                SizedBox(width: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.indices,
    required this.index,
    required this.onSelect,
    required this.onMore,
  });

  final List<int> indices;
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Steel.bgDeep,
        border: Border(top: BorderSide(color: Steel.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: [
              for (final i in indices)
                Expanded(
                  key: ValueKey<String>('tab-$i'),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelect(i),
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: 150),
                      curve: Curves.easeOut,
                      margin: EdgeInsets.symmetric(horizontal: 5, vertical: 6),
                      decoration: BoxDecoration(
                        color: i == index
                            ? Steel.a(Steel.ember, 0.09)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _navItems[i].icon,
                            size: 19,
                            color: i == index ? Steel.ember : Steel.faint,
                          ),
                          SizedBox(height: 4),
                          AppText(
                            _navItems[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: i == index
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              letterSpacing: 0.6,
                              color: i == index ? Steel.ember : Steel.faint,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              // 当前页面不在自定义底栏里时，用「更多」承担选中态，
              // 避免打开设置、品牌等二级页面后底栏完全没有高亮。
              if (!indices.contains(index))
                Expanded(
                  key: const ValueKey<String>('tab-more'),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onMore,
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: 150),
                      curve: Curves.easeOut,
                      margin: EdgeInsets.symmetric(horizontal: 5, vertical: 6),
                      decoration: BoxDecoration(
                        color: Steel.a(Steel.ember, 0.09),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.more_horiz_rounded,
                            size: 19,
                            color: Steel.ember,
                          ),
                          SizedBox(height: 4),
                          AppText(
                            '更多',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: Steel.ember,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimerBadge extends StatelessWidget {
  const _TimerBadge();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: TimerService.instance,
      builder: (context, _) {
        final timers = TimerService.instance.timers;
        if (timers.isEmpty) return const SizedBox.shrink();
        final first = timers.firstWhere(
          (timer) => timer.running,
          orElse: () => timers.first,
        );
        return MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const TimerPage())),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: Steel.panel,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Steel.a(Steel.ember, 0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.timer_rounded,
                    size: 14,
                    color: first.done ? Steel.green : Steel.ember,
                  ),
                  SizedBox(width: 6),
                  AppText(
                    '${TimerService.instance.activeCount} · ${first.label}',
                    style: T.tiny.copyWith(color: Steel.text),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Color(0x09FFFFFF)
      ..strokeWidth = 1;
    const step = 44.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }

    final glow = Paint()
      ..shader =
          RadialGradient(
            colors: [Steel.a(Steel.ember, 0.10), Colors.transparent],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.72, -90),
              radius: 520,
            ),
          );
    canvas.drawRect(Offset.zero & size, glow);
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) => false;
}
