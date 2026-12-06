import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'data/db.dart';
import 'data/image_store.dart';
import 'data/repository.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color(0x00000000),
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Color(0xFF090A0C),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  try {
    await ImageStore.init();
    final db = await AppDb.instance();
    final state = AppState(Repository(db));
    // 先把界面挂起来，再异步读数据；大数据量时不会停在空白启动页。
    runApp(
      ChangeNotifierProvider<AppState>.value(value: state, child: MealtalApp()),
    );
    unawaited(state.load());
  } catch (error) {
    runApp(BootErrorApp(message: '$error'));
  }
}
