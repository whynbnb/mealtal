import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mealtal/l10n/en.dart';

final _cjk = RegExp(r'[\u4e00-\u9fa5]');
final _literal = RegExp(r"'([^'\\]*(?:\\.[^'\\]*)*)'");

List<String> _uiFiles(Directory dir) => dir
    .listSync(recursive: true)
    .whereType<File>()
    .where((file) => file.path.endsWith('.dart'))
    .where((file) => !file.path.replaceAll('\\', '/').contains('/l10n/'))
    .map((file) => file.path)
    .toList();

void main() {
  test('英文文案覆盖所有界面字面量', () async {
    final files = _uiFiles(Directory('lib/ui'));
    final missing = <String>{};

    for (final path in files) {
      final source = File(path).readAsStringSync();
      for (final match in _literal.allMatches(source)) {
        final text = match.group(1) ?? '';
        if (!_cjk.hasMatch(text)) continue;
        if (text.contains(r'$')) continue;
        if (enStrings.containsKey(text) || enPhrases.containsKey(text)) continue;
        if (text.length <= 2 && enPhrases.values.any((value) => text.contains(value))) {
          continue;
        }
        missing.add('$path: $text');
      }
    }

    expect(missing, isEmpty, reason: '缺少英文文案：\n${missing.join('\n')}');
  });
}
