import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/steel_theme.dart';
import '../widgets/steel_widgets.dart';

/// 跟着菜谱步骤走的倒计时。到点后应用内弹窗提醒，不需要联网。
class TimerPage extends StatefulWidget {
  const TimerPage({
    super.key,
    required this.title,
    required this.minutes,
  });

  final String title;
  final int minutes;

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  late int _remaining;
  Timer? _timer;
  bool _running = false;

  int get _totalSeconds => (widget.minutes <= 0 ? 1 : widget.minutes) * 60;

  @override
  void initState() {
    super.initState();
    _remaining = _totalSeconds;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _label {
    final minutes = _remaining ~/ 60;
    final seconds = _remaining % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining <= 1) {
        _timer?.cancel();
        setState(() {
          _remaining = 0;
          _running = false;
        });
        _done();
      } else {
        setState(() => _remaining--);
      }
    });
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _remaining = _totalSeconds;
      _running = false;
    });
  }

  Future<void> _done() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierColor: Steel.a(Colors.black, 0.66),
      builder: (_) => Dialog(
        backgroundColor: Steel.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: Steel.a(Steel.ember, 0.6)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('时间到', style: T.h2),
              const SizedBox(height: 8),
              Text('「${widget.title}」这一步该好了。', style: T.small),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerRight,
                child: SteelButton(
                  label: '知道了',
                  dense: true,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = _remaining / _totalSeconds;
    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: 'TIMER / 计时',
            title: widget.title,
            onBack: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 30, 24, 64),
                  children: [
                    SteelPanel(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Text(
                            _label,
                            style: const TextStyle(
                              fontSize: 64,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2,
                              color: Steel.text,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 16),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: progress.clamp(0.0, 1.0),
                              minHeight: 6,
                              backgroundColor: Steel.bgDeep,
                              color: Steel.ember,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _running ? '正在计时' : (_remaining == 0 ? '完成了' : '已暂停'),
                            style: T.tiny,
                          ),
                          const SizedBox(height: 26),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              SteelButton(
                                label: _running ? '暂停' : (_remaining == 0 ? '再来一次' : '开始'),
                                icon: _running
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                onTap: _remaining == 0 ? _reset : _toggle,
                              ),
                              SteelButton(
                                label: '重置',
                                icon: Icons.restart_alt_rounded,
                                kind: SteelButtonKind.ghost,
                                onTap: _reset,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '这一步原本写了 ${widget.minutes} 分钟。计时在应用内运行，切到别的页面也不会停。',
                      style: T.tiny,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
