import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'state/app_state.dart';
import 'theme/steel_theme.dart';
import 'util/format.dart';
import 'ui/shell.dart';

class MealtalApp extends StatefulWidget {
  const MealtalApp({super.key});

  @override
  State<MealtalApp> createState() => _MealtalAppState();
}

class _MealtalAppState extends State<MealtalApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    // 系统跟随模式下，Steel 的自定义色板也要一起切换。
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final platform = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    final light = app.themeMode == AppThemeMode.light ||
        (app.themeMode == AppThemeMode.system &&
            platform == Brightness.light);
    Steel.apply(light: light);
    formatEnglish = app.isEnglish;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: const Color(0x00000000),
        statusBarIconBrightness:
            light ? Brightness.dark : Brightness.light,
        statusBarBrightness: light ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: Steel.bgDeep,
        systemNavigationBarIconBrightness:
            light ? Brightness.dark : Brightness.light,
      ),
    );

    final themeMode = switch (app.themeMode) {
      AppThemeMode.system => ThemeMode.system,
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.dark => ThemeMode.dark,
    };

    return MaterialApp(
      title: app.tr('钢与铁 · Mealtal'),
      debugShowCheckedModeBanner: false,
      theme: buildSteelTheme(light: true),
      darkTheme: buildSteelTheme(light: false),
      themeMode: themeMode,
      locale: app.locale,
      supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: ShellPage(),
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: 0.9,
        maxScaleFactor: 1.3,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}

class BootErrorApp extends StatelessWidget {
  const BootErrorApp({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildSteelTheme(light: false),
      home: Scaffold(
        backgroundColor: Steel.bg,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('启动失败', style: T.h1),
                  const SizedBox(height: 12),
                  Text('数据库或图片目录没能初始化：', style: T.body),
                  const SizedBox(height: 10),
                  SelectableText(
                    message,
                    style: T.mono.copyWith(color: Steel.red, height: 1.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
