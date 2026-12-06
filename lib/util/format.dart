import '../data/models.dart';

const List<String> _weekdays = ['一', '二', '三', '四', '五', '六', '日'];
const List<String> _weekdaysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const List<String> _monthsEn = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// 由 App 在切换语言时设置，供不依赖 BuildContext 的格式化函数使用。
bool formatEnglish = false;

String two(int n) => n.toString().padLeft(2, '0');

String fmtDate(DateTime d) => '${d.year}.${two(d.month)}.${two(d.day)}';

String fmtDateTime(DateTime d) =>
    '${fmtDate(d)} ${two(d.hour)}:${two(d.minute)}';

String fmtMonth(DateTime d) => formatEnglish
    ? '${_monthsEn[d.month - 1]} ${d.year}'
    : '${d.year} 年 ${two(d.month)} 月';

String fmtWeekday(DateTime d) => formatEnglish
    ? _weekdaysEn[d.weekday - 1]
    : '周${_weekdays[d.weekday - 1]}';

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
  if (v >= 10000) {
    return formatEnglish
        ? '¥${(v / 1000).toStringAsFixed(1)}k'
        : '¥${(v / 10000).toStringAsFixed(1)}万';
  }
  return '¥${_trimZero(v)}';
}

String fmtMoneyShort(double v) {
  if (v <= 0) return '0';
  return _trimZero(v);
}

String fmtPriceInfo(PriceInfo price) {
  if (!price.configured) return formatEnglish ? 'No price' : '未设价格';
  if (price.mode == PriceMode.fixed) return '¥${fmtMoneyShort(price.value)}';
  final typical = price.typical > 0
      ? (formatEnglish
            ? ' · typical ¥${fmtMoneyShort(price.typical)}'
            : ' · 典型 ¥${fmtMoneyShort(price.typical)}')
      : '';
  return '¥${fmtMoneyShort(price.min)}~¥${fmtMoneyShort(price.max)}$typical';
}

String fmtRelative(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(d.year, d.month, d.day);
  final diff = today.difference(target).inDays;
  if (diff == 0) return formatEnglish ? 'Today' : '今天';
  if (diff == 1) return formatEnglish ? 'Yesterday' : '昨天';
  if (diff > 1 && diff < 7) {
    return formatEnglish ? '$diff days ago' : '$diff 天前';
  }
  return fmtDate(d);
}
