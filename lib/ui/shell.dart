import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../theme/steel_theme.dart';
import 'pages/brands_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/meals_page.dart';
import 'pages/recipes_page.dart';
import 'pages/settings_page.dart';
import 'pages/stats_page.dart';
import 'pages/shops_page.dart';

const List<({String label, String en, IconData icon})> _navItems = [
  (label: '总览', en: 'OVERVIEW', icon: Icons.grid_view_rounded),
  (label: '菜谱', en: 'RECIPES', icon: Icons.menu_book_rounded),
  (label: '品牌', en: 'BRANDS', icon: Icons.business_rounded),
  (label: '店铺', en: 'PLACES', icon: Icons.storefront_rounded),
  (label: '用餐', en: 'MEALS', icon: Icons.restaurant_menu_rounded),
  (label: '统计', en: 'STATS', icon: Icons.bar_chart_rounded),
  (label: '设置', en: 'SYSTEM', icon: Icons.tune_rounded),
];

class ShellPage extends StatefulWidget {
  const ShellPage({super.key});

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  int _index = 0;

  void _go(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;

    final pages = <Widget>[
      DashboardPage(onNavigate: _go),
      const RecipesPage(),
      const BrandsPage(),
      const ShopsPage(),
      const MealsPage(),
      const StatsPage(),
      const SettingsPage(),
    ];

    return Scaffold(
      backgroundColor: Steel.bg,
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: _GridPainter())),
          ),
          Row(
            children: [
              if (wide)
                _Sidebar(index: _index, onSelect: _go),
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
          : _BottomBar(index: _index, onSelect: _go),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 236,
      decoration: const BoxDecoration(
        color: Steel.bgDeep,
        border: Border(right: BorderSide(color: Steel.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
            child: Row(
              children: [
                Container(width: 7, height: 28, color: Steel.ember),
                const SizedBox(width: 11),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '钢与铁',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                        color: Steel.text,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'MEALTAL',
                      style: T.kickerEmber.copyWith(letterSpacing: 3.6),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Steel.line),
          const SizedBox(height: 12),
          for (var i = 0; i < _navItems.length; i++)
            _NavTile(
              key: ValueKey<String>('nav-$i'),
              item: _navItems[i],
              selected: i == index,
              onTap: () => onSelect(i),
            ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 1, color: Steel.line),
                const SizedBox(height: 12),
                Text('LOCAL ARCHIVE · ${AppInfo.versionLabel}', style: T.mono),
                const SizedBox(height: 4),
                Text('数据只留在这台设备', style: T.tiny),
              ],
            ),
          ),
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

  final ({String label, String en, IconData icon}) item;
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 130),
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
                const SizedBox(width: 12),
                Icon(widget.item.icon, size: 17, color: fg),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    widget.item.label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      letterSpacing: 1.2,
                      color: fg,
                    ),
                  ),
                ),
                Text(
                  widget.item.en,
                  style: T.mono.copyWith(
                    fontSize: 8.5,
                    letterSpacing: 1.2,
                    color: active
                        ? Steel.a(Steel.ember, 0.8)
                        : Steel.a(Steel.faint, 0.75),
                  ),
                ),
                const SizedBox(width: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Steel.bgDeep,
        border: Border(top: BorderSide(color: Steel.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: [
              for (var i = 0; i < _navItems.length; i++)
                Expanded(
                  key: ValueKey<String>('tab-$i'),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelect(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _navItems[i].icon,
                          size: 19,
                          color: i == index ? Steel.ember : Steel.faint,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _navItems[i].label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6,
                            color: i == index ? Steel.ember : Steel.faint,
                          ),
                        ),
                      ],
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

class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = const Color(0x09FFFFFF)
      ..strokeWidth = 1;
    const step = 44.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }

    final glow = Paint()
      ..shader = RadialGradient(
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
