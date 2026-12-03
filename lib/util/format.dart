import '../data/models.dart';

const List<String> _weekdays = ['一', '二', '三', '四', '五', '六', '日'];

String two(int n) => n.toString().padLeft(2, '0');

String fmtDate(DateTime d) => '${d.year}.${two(d.month)}.${two(d.day)}';

String fmtDateTime(DateTime d) =>
    '${fmtDate(d)} ${two(d.hour)}:${two(d.minute)}';

String fmtMonth(DateTime d) => '${d.year} 年 ${two(d.month)} 月';

String fmtWeekday(DateTime d) => '周${_weekdays[d.weekday - 1]}';

String fmtFileStamp(DateTime d) =>
    '${d.year}${two(d.month)}${two(d.day)}-${two(d.hour)}${two(d.minute)}';

String _trimZero(double v) {
  var s = v.toStringAsFixed(2);
  if (s.endsWith('0')) s = s.substring(0, s.length - 1);
  if (s.endsWith('0')) s = s.substring(0, s.length - 1);
  if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  return s;
}

String fmtMoney(double v) {
  if (v <= 0) return '—';
  if (v >= 10000) return '¥${(v / 10000).toStringAsFixed(1)}万';
  return '¥${_trimZero(v)}';
}

String fmtMoneyShort(double v) {
  if (v <= 0) return '0';
  return _trimZero(v);
}

String fmtPriceInfo(PriceInfo price) {
  if (!price.configured) return '未设价格';
  if (price.mode == PriceMode.fixed) return '¥${fmtMoneyShort(price.value)}';
  final typical = price.typical > 0
      ? ' · 典型 ¥${fmtMoneyShort(price.typical)}'
      : '';
  return '¥${fmtMoneyShort(price.min)}~¥${fmtMoneyShort(price.max)}$typical';
}

String fmtRelative(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(d.year, d.month, d.day);
  final diff = today.difference(target).inDays;
  if (diff == 0) return '今天';
  if (diff == 1) return '昨天';
  if (diff > 1 && diff < 7) return '$diff 天前';
  return fmtDate(d);
}
