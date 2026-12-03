import 'package:material_ui/material_ui.dart';

/// 「钢与铁」的调色板：冷钢灰的底，熔铁橙的火。
abstract final class Steel {
  static const bg = Color(0xFF0E1013);
  static const bgDeep = Color(0xFF090A0C);
  static const panel = Color(0xFF15181D);
  static const panelAlt = Color(0xFF1B1F26);
  static const panelHi = Color(0xFF232830);
  static const line = Color(0xFF262B33);
  static const lineHi = Color(0xFF3A424F);
  static const text = Color(0xFFE9ECF0);
  static const dim = Color(0xFF97A1AF);
  static const faint = Color(0xFF67717F);
  static const ember = Color(0xFFFF6A2B);
  static const emberDeep = Color(0xFFB8431A);
  static const steel = Color(0xFF9FB0C4);
  static const gold = Color(0xFFD8A94B);
  static const green = Color(0xFF57B98A);
  static const red = Color(0xFFFF5F56);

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
  static const kicker = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.4,
    color: Steel.dim,
    height: 1.2,
  );

  static const kickerEmber = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.4,
    color: Steel.ember,
    height: 1.2,
  );

  static const h1 = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
    color: Steel.text,
    height: 1.12,
  );

  static const h2 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: Steel.text,
    height: 1.2,
  );

  static const h3 = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.1,
    color: Steel.text,
  );

  static const body = TextStyle(
    fontSize: 13.5,
    height: 1.65,
    color: Steel.dim,
  );

  static const bodyStrong = TextStyle(
    fontSize: 13.5,
    height: 1.65,
    color: Steel.text,
  );

  static const small = TextStyle(fontSize: 12, height: 1.45, color: Steel.dim);

  static const tiny = TextStyle(fontSize: 11, height: 1.4, color: Steel.faint);

  static const mono = TextStyle(
    fontFamily: 'Menlo',
    fontFamilyFallback: _monoFallback,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.6,
    color: Steel.dim,
  );

  static const number = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.2,
    color: Steel.text,
    height: 1,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

ThemeData buildSteelTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Steel.ember,
    onPrimary: Color(0xFF1A0B04),
    secondary: Steel.steel,
    onSecondary: Steel.bg,
    error: Steel.red,
    onError: Color(0xFF200403),
    surface: Steel.bg,
    onSurface: Steel.text,
  );

  final base = ThemeData(colorScheme: scheme);

  return base.copyWith(
    scaffoldBackgroundColor: Steel.bg,
    canvasColor: Steel.bg,
    dividerColor: Steel.line,
    iconTheme: const IconThemeData(color: Steel.dim, size: 20),
    splashColor: Steel.a(Steel.ember, 0.08),
    highlightColor: Steel.a(Steel.ember, 0.04),
    textTheme: base.textTheme.apply(
      bodyColor: Steel.text,
      displayColor: Steel.text,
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
  );
}
