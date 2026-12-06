import 'package:material_ui/material_ui.dart';

/// 一套配色对应一个明暗模式；Steel 的静态读取口会指向当前生效的那套。
class _Palette {
  const _Palette({
    required this.bg,
    required this.bgDeep,
    required this.panel,
    required this.panelAlt,
    required this.panelHi,
    required this.line,
    required this.lineHi,
    required this.text,
    required this.dim,
    required this.faint,
    required this.ember,
    required this.emberDeep,
    required this.steel,
    required this.gold,
    required this.green,
    required this.red,
    required this.onEmber,
  });

  final Color bg;
  final Color bgDeep;
  final Color panel;
  final Color panelAlt;
  final Color panelHi;
  final Color line;
  final Color lineHi;
  final Color text;
  final Color dim;
  final Color faint;
  final Color ember;
  final Color emberDeep;
  final Color steel;
  final Color gold;
  final Color green;
  final Color red;
  final Color onEmber;
}

const _darkPalette = _Palette(
  bg: Color(0xFF0E1013),
  bgDeep: Color(0xFF090A0C),
  panel: Color(0xFF15181D),
  panelAlt: Color(0xFF1B1F26),
  panelHi: Color(0xFF232830),
  line: Color(0xFF262B33),
  lineHi: Color(0xFF3A424F),
  text: Color(0xFFE9ECF0),
  dim: Color(0xFF97A1AF),
  faint: Color(0xFF67717F),
  ember: Color(0xFFFF6A2B),
  emberDeep: Color(0xFFB8431A),
  steel: Color(0xFF9FB0C4),
  gold: Color(0xFFD8A94B),
  green: Color(0xFF57B98A),
  red: Color(0xFFFF5F56),
  onEmber: Color(0xFF1A0B04),
);

const _lightPalette = _Palette(
  bg: Color(0xFFF3F5F8),
  bgDeep: Color(0xFFE9ECF1),
  panel: Color(0xFFFFFFFF),
  panelAlt: Color(0xFFF7F8FA),
  panelHi: Color(0xFFECEFF4),
  line: Color(0xFFD6DBE3),
  lineHi: Color(0xFFB5BECB),
  text: Color(0xFF171A1F),
  dim: Color(0xFF5D6775),
  faint: Color(0xFF8A94A3),
  ember: Color(0xFFD9541E),
  emberDeep: Color(0xFFA83C12),
  steel: Color(0xFF4B6079),
  gold: Color(0xFFA2761D),
  green: Color(0xFF2A8A61),
  red: Color(0xFFC53B32),
  onEmber: Color(0xFFFFFFFF),
);

/// 「钢与铁」的调色板：冷钢灰的底，熔铁橙的火。
abstract final class Steel {
  static _Palette _palette = _darkPalette;

  static bool get isLight => identical(_palette, _lightPalette);

  static void apply({required bool light}) =>
      _palette = light ? _lightPalette : _darkPalette;

  static Color get bg => _palette.bg;
  static Color get bgDeep => _palette.bgDeep;
  static Color get panel => _palette.panel;
  static Color get panelAlt => _palette.panelAlt;
  static Color get panelHi => _palette.panelHi;
  static Color get line => _palette.line;
  static Color get lineHi => _palette.lineHi;
  static Color get text => _palette.text;
  static Color get dim => _palette.dim;
  static Color get faint => _palette.faint;
  static Color get ember => _palette.ember;
  static Color get emberDeep => _palette.emberDeep;
  static Color get steel => _palette.steel;
  static Color get gold => _palette.gold;
  static Color get green => _palette.green;
  static Color get red => _palette.red;
  static Color get onEmber => _palette.onEmber;

  static Color a(Color color, double opacity) =>
      color.withAlpha((opacity * 255).round());
}

const List<String> _monoFallback = [
  'Menlo',
  'Consolas',
  'DejaVu Sans Mono',
  'Roboto Mono',
  'Courier New',
];

abstract final class T {
  static TextStyle get kicker => TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.4,
    color: Steel.dim,
    height: 1.2,
  );

  static TextStyle get kickerEmber => TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.4,
    color: Steel.ember,
    height: 1.2,
  );

  static TextStyle get h1 => TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
    color: Steel.text,
    height: 1.12,
  );

  static TextStyle get h2 => TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: Steel.text,
    height: 1.2,
  );

  static TextStyle get h3 => TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.1,
    color: Steel.text,
  );

  static TextStyle get body =>
      TextStyle(fontSize: 13.5, height: 1.65, color: Steel.dim);

  static TextStyle get bodyStrong =>
      TextStyle(fontSize: 13.5, height: 1.65, color: Steel.text);

  static TextStyle get small =>
      TextStyle(fontSize: 12, height: 1.45, color: Steel.dim);

  static TextStyle get tiny =>
      TextStyle(fontSize: 11, height: 1.4, color: Steel.faint);

  static TextStyle get mono => TextStyle(
    fontFamily: 'Menlo',
    fontFamilyFallback: _monoFallback,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.6,
    color: Steel.dim,
  );

  static TextStyle get number => TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.2,
    color: Steel.text,
    height: 1,
    fontFeatures: [const FontFeature.tabularFigures()],
  );
}

ThemeData buildSteelTheme({required bool light}) {
  final palette = light ? _lightPalette : _darkPalette;
  final scheme = ColorScheme(
    brightness: light ? Brightness.light : Brightness.dark,
    primary: palette.ember,
    onPrimary: palette.onEmber,
    secondary: palette.steel,
    onSecondary: palette.bg,
    error: palette.red,
    onError: light ? const Color(0xFFFFF1EF) : const Color(0xFF200403),
    surface: palette.bg,
    onSurface: palette.text,
  );

  final base = ThemeData(colorScheme: scheme);

  return base.copyWith(
    scaffoldBackgroundColor: palette.bg,
    canvasColor: palette.bg,
    dividerColor: palette.line,
    iconTheme: IconThemeData(color: palette.dim, size: 20),
    splashColor: Steel.a(palette.ember, 0.08),
    highlightColor: Steel.a(palette.ember, 0.04),
    textTheme: base.textTheme.apply(
      bodyColor: palette.text,
      displayColor: palette.text,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
      },
    ),
    // 手机上不再用默认的 40 左右边距，弹窗能多留出可用宽度。
    dialogTheme: DialogThemeData(
      backgroundColor: palette.panel,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: palette.lineHi),
      ),
    ),
  );
}
