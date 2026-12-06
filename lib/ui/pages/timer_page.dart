import 'package:mealtal/l10n/app_text.dart';

import 'package:material_ui/material_ui.dart';

import '../../state/timer_service.dart';
import '../../theme/steel_theme.dart';
import '../layout.dart';
import '../widgets/steel_widgets.dart';

/// 全局计时面板。计时器由 TimerService 管理，切页面也会继续。
class TimerPage extends StatefulWidget {
  const TimerPage({
    super.key,
    this.title,
    this.minutes,
    this.timerId,
  });

  final String? title;
  final int? minutes;
  final String? timerId;

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.title == null || widget.minutes == null) return;
      TimerService.instance.start(
        id: widget.timerId,
        title: widget.title!,
        minutes: widget.minutes!,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = TimerService.instance;
    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: 'TIMER / 计时',
            title: '计时面板',
            onBack: () => Navigator.of(context).maybePop(),
            actions: [
              SteelButton(
                label: '清除完成',
                icon: Icons.delete_sweep_outlined,
                kind: SteelButtonKind.ghost,
                dense: true,
                onTap: service.clearFinished,
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 640),
                child: AnimatedBuilder(
                  animation: service,
                  builder: (context, _) {
                    final timers = service.timers;
                    return ListView(
                      padding: pagePadding(context, top: 24, bottom: 56),
                      children: [
                        SteelPanel(
                          padding: EdgeInsets.all(16),
                          child: AppText(
                            '计时在后台统一运行，切换页面或退出计时页都会继续。',
                            style: T.small,
                          ),
                        ),
                        SizedBox(height: 18),
                        if (timers.isEmpty)
                          EmptyState(
                            icon: Icons.timer_off_outlined,
                            title: '还没有计时器',
                            hint: '在菜谱步骤或烹饪模式里点分钟数，就能在这里看到。',
                          )
                        else
                          for (final timer in timers)
                            Padding(
                              padding: EdgeInsets.only(bottom: 12),
                              child: SteelPanel(
                                padding: EdgeInsets.all(18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: AppText(
                                            timer.title,
                                            style: T.bodyStrong,
                                          ),
                                        ),
                                        AppText(
                                          timer.done
                                              ? '已完成'
                                              : (timer.running ? '正在计时' : '已暂停'),
                                          style: T.tiny.copyWith(
                                            color: timer.done
                                                ? Steel.green
                                                : Steel.dim,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 12),
                                    Center(
                                      child: AppText(
                                        timer.label,
                                        style: TextStyle(
                                          fontSize: 48,
                                          fontWeight: FontWeight.w800,
                                          color: timer.done
                                              ? Steel.green
                                              : Steel.text,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: 12),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(3),
                                      child: SizedBox(
                                        height: 6,
                                        child: LinearProgressIndicator(
                                          value: timer.progress,
                                          minHeight: 6,
                                          backgroundColor: Steel.bgDeep,
                                          color: Steel.ember,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: 16),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        SteelButton(
                                          label: timer.done
                                              ? '重新开始'
                                              : (timer.running ? '暂停' : '开始'),
                                          icon: timer.running
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          dense: true,
                                          onTap: () => timer.done
                                              ? timer.start()
                                              : timer.toggle(),
                                        ),
                                        SteelButton(
                                          label: '重置',
                                          icon: Icons.restart_alt_rounded,
                                          kind: SteelButtonKind.ghost,
                                          dense: true,
                                          onTap: timer.reset,
                                        ),
                                        SteelButton(
                                          label: '删除',
                                          icon: Icons.close_rounded,
                                          kind: SteelButtonKind.danger,
                                          dense: true,
                                          onTap: () => service.cancel(timer.id),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
