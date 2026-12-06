import 'package:mealtal/l10n/app_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';

/// 一块钢板：细边、方角、无阴影。
class SteelPanel extends StatelessWidget {
  const SteelPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
    this.radius = 6,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? Steel.panel,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? Steel.line),
      ),
      child: child,
    );
  }
}

/// 可点击的钢板，带悬停高亮。
class HoverPanel extends StatefulWidget {
  const HoverPanel({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(0),
    this.radius = 6,
    this.selected = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool selected;

  @override
  State<HoverPanel> createState() => _HoverPanelState();
}

class _HoverPanelState extends State<HoverPanel> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final active = _hover || widget.selected;
    return MouseRegion(
      cursor: widget.onTap == null
          ? MouseCursor.defer
          : SystemMouseCursors.click,
      onEnter: (_) {
        if (widget.onTap != null) setState(() => _hover = true);
      },
      onExit: (_) {
        if (_hover) setState(() => _hover = false);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: Duration(milliseconds: 130),
          curve: Curves.easeOut,
          padding: widget.padding,
          decoration: BoxDecoration(
            color: active ? Steel.panelAlt : Steel.panel,
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(
              color: active ? Steel.a(Steel.ember, 0.55) : Steel.line,
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

enum SteelButtonKind { primary, ghost, danger }

class SteelButton extends StatefulWidget {
  const SteelButton({
    super.key,
    required this.label,
    this.onTap,
    this.icon,
    this.kind = SteelButtonKind.primary,
    this.dense = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final SteelButtonKind kind;
  final bool dense;
  final bool expand;

  @override
  State<SteelButton> createState() => _SteelButtonState();
}

class _SteelButtonState extends State<SteelButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final (bg, fg, border) = switch (widget.kind) {
      SteelButtonKind.primary => (
        enabled
            ? (_hover ? Color(0xFFFF7F47) : Steel.ember)
            : Steel.a(Steel.ember, 0.35),
        Color(0xFF1A0B04),
        Colors.transparent,
      ),
      SteelButtonKind.ghost => (
        _hover && enabled ? Steel.panelAlt : Colors.transparent,
        enabled ? Steel.text : Steel.faint,
        _hover && enabled ? Steel.a(Steel.ember, 0.5) : Steel.line,
      ),
      SteelButtonKind.danger => (
        _hover && enabled ? Steel.a(Steel.red, 0.12) : Colors.transparent,
        enabled ? Steel.red : Steel.a(Steel.red, 0.4),
        Steel.a(Steel.red, _hover && enabled ? 0.7 : 0.4),
      ),
    };

    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: widget.dense ? 14 : 16, color: fg),
          SizedBox(width: 7),
        ],
        Flexible(
          child: AppText(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: widget.dense ? 12 : 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
              color: fg,
            ),
          ),
        ),
      ],
    );

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) {
        if (enabled) setState(() => _hover = true);
      },
      onExit: (_) {
        if (_hover) setState(() => _hover = false);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: Duration(milliseconds: 120),
          height: widget.dense ? 32 : 38,
          padding: EdgeInsets.symmetric(horizontal: widget.dense ? 12 : 15),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: border),
          ),
          child: content,
        ),
      ),
    );
  }
}

class SteelIconButton extends StatelessWidget {
  const SteelIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.tooltip,
    this.color,
    this.size = 30,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final button = IconButton(
      onPressed: onTap,
      iconSize: size * 0.55,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(width: size, height: size),
      splashRadius: size * 0.5,
      color: color ?? Steel.dim,
      hoverColor: Steel.panelAlt,
      icon: Icon(icon),
    );
    if (tooltip == null) return button;
    return Tooltip(
      message: context.select<AppState, String>((app) => app.tr(tooltip!)),
      child: button,
    );
  }
}

/// 说明文字默认收起，鼠标悬浮或长按时才显示。
class InfoHint extends StatelessWidget {
  InfoHint({super.key, required this.message, this.color});

  final String message;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: context.select<AppState, String>((app) => app.tr(message)),
      preferBelow: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.help,
        child: Padding(
          padding: EdgeInsets.all(2),
          child: Icon(
            Icons.info_outline_rounded,
            size: 13,
            color: color ?? Steel.faint,
          ),
        ),
      ),
    );
  }
}

/// 输入框。刻意不用全局 InputDecorationTheme，样式全部在这里。
class SteelField extends StatelessWidget {
  const SteelField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.helper,
    this.maxLines = 1,
    this.minLines,
    this.keyboardType,
    this.onChanged,
    this.onSubmitted,
    this.prefixText,
    this.suffixIcon,
    this.autofocus = false,
    this.dense = false,
    this.focusNode,
    this.textInputAction,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? helper;
  final int maxLines;
  final int? minLines;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String? prefixText;
  final Widget? suffixIcon;
  final bool autofocus;
  final bool dense;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    final hintText = hint == null
        ? null
        : context.select<AppState, String>((app) => app.tr(hint!));
    final field = TextField(
      controller: controller,
      focusNode: focusNode,
      maxLines: maxLines,
      minLines: minLines,
      keyboardType: keyboardType,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      autofocus: autofocus,
      textInputAction: textInputAction,
      cursorColor: Steel.ember,
      cursorWidth: 1.4,
      style: TextStyle(
        fontSize: dense ? 13 : 14,
        color: Steel.text,
        height: 1.45,
      ),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: Steel.bgDeep,
        hintText: hintText,
        hintStyle: TextStyle(
          color: Steel.a(Steel.faint, 0.9),
          fontSize: dense ? 12.5 : 13.5,
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: dense ? 10 : 12,
          vertical: dense ? 10 : 13,
        ),
        prefixText: prefixText,
        prefixStyle: TextStyle(
          color: Steel.faint,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        suffixIcon: suffixIcon == null
            ? null
            : Padding(padding: EdgeInsets.only(right: 10), child: suffixIcon),
        suffixIconConstraints: BoxConstraints(minWidth: 28, minHeight: 28),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: Steel.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: Steel.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: Steel.ember, width: 1.2),
        ),
      ),
    );

    if (label == null && helper == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null || helper != null)
          Padding(
            padding: EdgeInsets.only(bottom: 7),
            child: Row(
              children: [
                if (label != null) AppText(label!, style: T.kicker),
                Spacer(),
                if (helper != null) InfoHint(message: helper!),
              ],
            ),
          ),
        field,
      ],
    );
  }
}

class SteelChip extends StatelessWidget {
  const SteelChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
    this.dense = false,
    this.animate = true,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool dense;

  /// 关掉选中态的颜色过渡，用于需要瞬间切换、不想要闪烁的场景。
  final bool animate;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: animate ? Duration(milliseconds: 120) : Duration.zero,
          padding: EdgeInsets.symmetric(
            horizontal: dense ? 10 : 12,
            vertical: dense ? 6 : 8,
          ),
          decoration: BoxDecoration(
            color: selected ? Steel.a(Steel.ember, 0.13) : Steel.panel,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: selected ? Steel.a(Steel.ember, 0.6) : Steel.line,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: dense ? 12 : 13,
                  color: selected ? Steel.ember : Steel.dim,
                ),
                SizedBox(width: 5),
              ],
              AppText(
                label,
                style: TextStyle(
                  fontSize: dense ? 11.5 : 12.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  color: selected ? Steel.ember : Steel.dim,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  SectionLabel({super.key, required this.text, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final english = context.select<AppState, bool>((app) => app.isEnglish);
    final label = english && text.contains('·')
        ? text.split('·').last.trim()
        : text;
    return Row(
      children: [
        Container(width: 3, height: 12, color: Steel.ember),
        SizedBox(width: 8),
        Expanded(
          child: AppText(
            label,
            style: T.kicker.copyWith(letterSpacing: 1.6, color: Steel.dim),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class TagBadge extends StatelessWidget {
  const TagBadge({super.key, required this.text, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: Steel.a(color ?? Steel.steel, 0.08),
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: Steel.a(color ?? Steel.steel, 0.35)),
      ),
      child: AppText(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: color ?? Steel.steel,
        ),
      ),
    );
  }
}

class RatingStars extends StatelessWidget {
  const RatingStars({
    super.key,
    this.value = 0,
    this.onChanged,
    this.size = 16,
    this.color,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onChanged == null
                ? null
                : () => onChanged!(value == i + 1 ? 0 : i + 1.0),
            child: Padding(
              padding: EdgeInsets.only(right: 2),
              child: Icon(
                value >= i + 0.75
                    ? Icons.star_rounded
                    : (value >= i + 0.25
                          ? Icons.star_half_rounded
                          : Icons.star_outline_rounded),
                size: size,
                color: value >= i + 0.25
                    ? (color ?? Steel.gold)
                    : Steel.a(Steel.dim, 0.35),
              ),
            ),
          ),
      ],
    );
  }
}

class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.kicker,
    this.subtitle,
    this.actions = const <Widget>[],
  });

  final String title;
  final String? kicker;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final english = context.select<AppState, bool>((app) => app.isEnglish);
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 600;
        final titleBlock = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (kicker != null) ...[
              AppText(kicker!, style: T.kickerEmber),
              SizedBox(height: 9),
            ],
            AppText(title, style: T.h1),
            if (subtitle != null && !english) ...[
              SizedBox(height: 8),
              AppText(
                subtitle!,
                style: T.body,
                maxLines: narrow ? 2 : null,
                overflow: narrow ? TextOverflow.ellipsis : null,
              ),
            ],
          ],
        );
        if (narrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleBlock,
              if (actions.isNotEmpty) ...[
                SizedBox(height: 16),
                Wrap(spacing: 10, runSpacing: 10, children: actions),
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: titleBlock),
            if (actions.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(left: 16),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) SizedBox(width: 10),
                      actions[i],
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// 子页面顶栏：返回 + 标题 + 操作。
class SteelTopBar extends StatelessWidget {
  const SteelTopBar({
    super.key,
    required this.title,
    this.kicker,
    this.onBack,
    this.actions = const <Widget>[],
  });

  final String title;
  final String? kicker;
  final VoidCallback? onBack;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Steel.bgDeep,
        border: Border(bottom: BorderSide(color: Steel.line)),
      ),
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            Widget titleBlock() => Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (kicker != null) AppText(kicker!, style: T.kickerEmber),
                  if (kicker != null) SizedBox(height: 3),
                  AppText(
                    title,
                    style: T.h3.copyWith(fontSize: 15),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            );

            Widget actionRow() => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) SizedBox(width: 8),
                  actions[i],
                ],
              ],
            );

            final back = onBack == null
                ? const SizedBox.shrink()
                : SteelIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: '返回',
                    size: 36,
                    onTap: onBack,
                  );

            // 手机上多个操作按钮放不下时改成第二行，横向滚动保证都能点到。
            if (constraints.maxWidth < 560 && actions.length > 1) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 56,
                    child: Row(
                      children: [
                        back,
                        if (onBack != null) SizedBox(width: 6),
                        titleBlock(),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 44,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: actionRow(),
                      ),
                    ),
                  ),
                ],
              );
            }

            return SizedBox(
              height: 62,
              child: Row(
                children: [
                  back,
                  if (onBack != null) SizedBox(width: 6),
                  titleBlock(),
                  if (actions.isNotEmpty) ...[SizedBox(width: 10), actionRow()],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.hint,
    this.action,
  });

  final IconData icon;
  final String title;
  final String hint;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 52, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: Steel.panel,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Steel.line),
              ),
              child: Icon(icon, size: 24, color: Steel.faint),
            ),
            SizedBox(height: 16),
            AppText(title, style: T.h3),
            SizedBox(height: 6),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 380),
              child: AppText(hint, style: T.small, textAlign: TextAlign.center),
            ),
            if (action != null) ...[SizedBox(height: 18), action!],
          ],
        ),
      ),
    );
  }
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = '确认',
  bool danger = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Steel.a(Colors.black, 0.62),
    builder: (ctx) => Dialog(
      backgroundColor: Steel.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Steel.lineHi),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: EdgeInsets.fromLTRB(22, 22, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(title, style: T.h2),
              SizedBox(height: 10),
              AppText(message, style: T.body),
              SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SteelButton(
                    label: '取消',
                    kind: SteelButtonKind.ghost,
                    onTap: () => Navigator.of(ctx).pop(false),
                  ),
                  SizedBox(width: 10),
                  SteelButton(
                    label: confirmLabel,
                    kind: danger
                        ? SteelButtonKind.danger
                        : SteelButtonKind.primary,
                    onTap: () => Navigator.of(ctx).pop(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return result ?? false;
}

void toast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: AppText(
        message,
        style: TextStyle(fontSize: 13, color: Steel.text),
      ),
      backgroundColor: Steel.panelHi,
      behavior: SnackBarBehavior.floating,
      margin: EdgeInsets.fromLTRB(16, 0, 16, 16),
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: Steel.lineHi),
      ),
      duration: Duration(seconds: 2),
    ),
  );
}
