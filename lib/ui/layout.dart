import 'package:material_ui/material_ui.dart';

/// 统一的窄屏判断与页面留白。
///
/// 手机上左右各留 16，桌面保持 24；顶部和底部的空白也按比例收紧，
/// 让 320~430 宽的屏幕能多看到一行内容，同时不改变桌面布局。
const double phoneBreakpoint = 600;

bool isPhoneWidth(BuildContext context) =>
    MediaQuery.sizeOf(context).width < phoneBreakpoint;

double pageGutter(BuildContext context) => isPhoneWidth(context) ? 16 : 24;

EdgeInsets pagePadding(
  BuildContext context, {
  double top = 24,
  double bottom = 56,
  double? horizontal,
}) {
  final phone = isPhoneWidth(context);
  final side = horizontal ?? (phone ? 16.0 : 24.0);
  return EdgeInsets.fromLTRB(
    side,
    phone ? top * 0.8 : top,
    side,
    phone ? bottom * 0.85 : bottom,
  );
}

