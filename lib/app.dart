import 'package:material_ui/material_ui.dart';

import 'theme/steel_theme.dart';
import 'ui/shell.dart';

class MealtalApp extends StatelessWidget {
  const MealtalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '钢与铁 · Mealtal',
      debugShowCheckedModeBanner: false,
      theme: buildSteelTheme(),
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const ShellPage(),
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
      theme: buildSteelTheme(),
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
