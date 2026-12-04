import 'dart:async';

import 'package:flutter/foundation.dart';

class CookingTimer extends ChangeNotifier {
  CookingTimer({
    required this.id,
    required this.title,
    required this.totalSeconds,
    required this.onChanged,
  }) : _remaining = totalSeconds;

  final String id;
  final String title;
  final int totalSeconds;
  final VoidCallback onChanged;

  int _remaining;
  bool _running = false;
  bool _done = false;
  Timer? _timer;

  int get remaining => _remaining;
  bool get running => _running;
  bool get done => _done;

  double get progress =>
      totalSeconds <= 0 ? 0 : (_remaining / totalSeconds).clamp(0.0, 1.0);

  String get label {
    final minutes = _remaining ~/ 60;
    final seconds = _remaining % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  void start() {
    if (_done) reset();
    if (_running) return;
    _running = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _notify();
  }

  void pause() {
    _timer?.cancel();
    _timer = null;
    _running = false;
    _notify();
  }

  void toggle() => _running ? pause() : start();

  void reset() {
    _timer?.cancel();
    _timer = null;
    _running = false;
    _done = false;
    _remaining = totalSeconds;
    _notify();
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
    _running = false;
    _remaining = 0;
    _notify();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  void _tick() {
    if (_remaining <= 1) {
      _timer?.cancel();
      _timer = null;
      _running = false;
      _remaining = 0;
      _done = true;
      _notify();
      return;
    }
    _remaining--;
    _notify();
  }

  void _notify() {
    onChanged();
    notifyListeners();
  }
}

/// 全局计时器：切换页面或关闭计时页都会继续。
class TimerService extends ChangeNotifier {
  TimerService._();

  static final TimerService instance = TimerService._();

  /// 测试里关掉自动计时，避免 FakeAsync 残留周期定时器。
  bool autoStartEnabled = true;

  final List<CookingTimer> _timers = <CookingTimer>[];

  List<CookingTimer> get timers => List<CookingTimer>.unmodifiable(_timers);

  int get activeCount => _timers.where((timer) => timer.running).length;

  CookingTimer start({
    String? id,
    required String title,
    required int minutes,
    bool autoStart = true,
  }) {
    final key = id ?? '$title-$minutes';
    for (final timer in _timers) {
      if (timer.id == key) {
        if (autoStart && autoStartEnabled) timer.start();
        return timer;
      }
    }
    final timer = CookingTimer(
      id: key,
      title: title,
      totalSeconds: (minutes <= 0 ? 1 : minutes) * 60,
      onChanged: _changed,
    );
    _timers.add(timer);
    if (autoStart && autoStartEnabled) timer.start();
    notifyListeners();
    return timer;
  }

  void toggle(String id) {
    final timer = _find(id);
    timer?.toggle();
  }

  void reset(String id) {
    final timer = _find(id);
    timer?.reset();
  }

  void cancel(String id) {
    final timer = _find(id);
    if (timer == null) return;
    timer.cancel();
    _timers.remove(timer);
    timer.dispose();
    notifyListeners();
  }

  void clearFinished() {
    final finished = _timers.where((timer) => timer.done).toList();
    for (final timer in finished) {
      timer.dispose();
      _timers.remove(timer);
    }
    if (finished.isNotEmpty) notifyListeners();
  }

  CookingTimer? _find(String id) {
    for (final timer in _timers) {
      if (timer.id == id) return timer;
    }
    return null;
  }

  void _changed() {
    Future<void>.microtask(() {
      if (hasListeners) notifyListeners();
    });
  }
}
