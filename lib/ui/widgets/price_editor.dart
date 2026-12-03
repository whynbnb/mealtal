import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../theme/steel_theme.dart';
import 'steel_widgets.dart';

/// 静态价格 / 动态范围 + 典型值，菜谱和店铺共用。
class PriceEditor extends StatefulWidget {
  const PriceEditor({
    super.key,
    required this.initial,
    required this.onChanged,
    this.hint = '0 表示没设价格，随机时按菜单小计计算',
  });

  final PriceInfo initial;
  final ValueChanged<PriceInfo> onChanged;
  final String hint;

  @override
  State<PriceEditor> createState() => _PriceEditorState();
}

class _PriceEditorState extends State<PriceEditor> {
  late PriceMode _mode;
  late final TextEditingController _value;
  late final TextEditingController _min;
  late final TextEditingController _max;
  late final TextEditingController _typical;

  @override
  void initState() {
    super.initState();
    final price = widget.initial;
    _mode = price.mode;
    _value = TextEditingController(
      text: price.value > 0 ? fmtPrice(price.value) : '',
    );
    _min = TextEditingController(text: price.min > 0 ? fmtPrice(price.min) : '');
    _max = TextEditingController(text: price.max > 0 ? fmtPrice(price.max) : '');
    _typical = TextEditingController(
      text: price.typical > 0 ? fmtPrice(price.typical) : '',
    );
  }

  @override
  void dispose() {
    _value.dispose();
    _min.dispose();
    _max.dispose();
    _typical.dispose();
    super.dispose();
  }

  static String fmtPrice(double value) {
    final text = value.toStringAsFixed(2);
    if (text.endsWith('.00')) return text.substring(0, text.length - 3);
    if (text.endsWith('0')) return text.substring(0, text.length - 1);
    return text;
  }

  double _read(TextEditingController controller) =>
      double.tryParse(controller.text.trim()) ?? 0;

  void _emit() {
    widget.onChanged(
      PriceInfo(
        mode: _mode,
        value: _read(_value),
        min: _read(_min),
        max: _read(_max),
        typical: _read(_typical),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SteelPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('价格', style: T.kicker),
              const Spacer(),
              for (final mode in PriceMode.values)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: SteelChip(
                    label: mode.label,
                    dense: true,
                    selected: _mode == mode,
                    onTap: () => setState(() {
                      _mode = mode;
                      _emit();
                    }),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_mode == PriceMode.fixed)
            SteelField(
              controller: _value,
              hint: '例如 25',
              prefixText: '¥ ',
              dense: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => _emit(),
            )
          else
            Row(
              children: [
                Expanded(
                  child: SteelField(
                    controller: _min,
                    label: '最低',
                    hint: '0',
                    prefixText: '¥',
                    dense: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => _emit(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SteelField(
                    controller: _max,
                    label: '最高',
                    hint: '0',
                    prefixText: '¥',
                    dense: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => _emit(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SteelField(
                    controller: _typical,
                    label: '典型',
                    hint: '0',
                    prefixText: '¥',
                    dense: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => _emit(),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: InfoHint(
              message: _mode == PriceMode.fixed
                  ? widget.hint
                  : '随机时会在最低价与最高价之间取值，并尽量靠近典型值；典型值留空就取中间价。',
            ),
          ),
        ],
      ),
    );
  }
}
