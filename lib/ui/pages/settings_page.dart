import 'package:mealtal/l10n/app_text.dart';

import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../../app_info.dart';
import '../../data/backup_zip.dart';
import '../../data/db.dart';
import '../../data/image_store.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../../util/format.dart';
import '../layout.dart';
import '../widgets/steel_widgets.dart';
import 'duplicate_merge_page.dart';
import 'media_cleanup_page.dart';
import '../widgets/navigation_menu.dart';
import 'trash_page.dart';

class SettingsPage extends StatelessWidget {
  SettingsPage({super.key});

  Future<void> _export(BuildContext context) async {
    final app = context.read<AppState>();
    final encoder = JsonEncoder.withIndent('  ');
    final bytes = Uint8List.fromList(
      utf8.encode(encoder.convert(app.exportMap())),
    );
    try {
      final uri = await FilePicker.saveFile(
        fileName: 'mealtal-${fmtFileStamp(DateTime.now())}.json',
        bytes: bytes,
        mimeType: 'application/json',
        dialogTitle: '导出备份',
      );
      if (!context.mounted) return;
      if (uri != null) toast(context, '备份已导出');
    } catch (e) {
      if (!context.mounted) return;
      toast(context, '导出失败：$e');
    }
  }

  /// 导出 JSON + media 图片为一个 ZIP，换设备只需带走一个文件。
  Future<void> _exportZip(BuildContext context) async {
    final app = context.read<AppState>();
    final bytes = BackupZip.build(
      app.exportMap(),
      mediaPath: ImageStore.basePath,
    );
    try {
      final uri = await FilePicker.saveFile(
        fileName: 'mealtal-${fmtFileStamp(DateTime.now())}.zip',
        bytes: bytes,
        mimeType: 'application/zip',
        dialogTitle: '导出整包备份',
      );
      if (!context.mounted) return;
      if (uri != null) toast(context, '整包备份已导出');
    } catch (e) {
      if (!context.mounted) return;
      toast(context, '导出失败：$e');
    }
  }

  /// 导入前静默留一份当前数据的兜底副本，不需要用户再选路径。
  Future<void> _autoBackup(AppState app) async {
    final dir = Directory(p.join(AppDb.root, 'data'));
    if (!dir.existsSync()) await dir.create(recursive: true);
    final file = File(p.join(dir.path, 'auto-backup.json'));
    final encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(app.exportMap()));
  }

  Future<bool?> _askMode(BuildContext context) => showDialog<bool?>(
    context: context,
    barrierColor: Steel.a(Colors.black, 0.66),
    builder: (_) => Dialog(
      backgroundColor: Steel.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Steel.lineHi),
      ),
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText('导入方式', style: T.h2),
            SizedBox(height: 10),
            AppText(
              '覆盖：先清空现有数据，再从备份恢复。\n'
              '合并：保留现有数据，只补进备份里还没有的记录。',
              style: T.small,
            ),
            SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                SteelButton(
                  label: '取消',
                  kind: SteelButtonKind.ghost,
                  dense: true,
                  onTap: () => Navigator.of(context).pop(),
                ),
                SteelButton(
                  label: '合并',
                  kind: SteelButtonKind.ghost,
                  dense: true,
                  onTap: () => Navigator.of(context).pop(false),
                ),
                SteelButton(
                  label: '覆盖',
                  kind: SteelButtonKind.danger,
                  dense: true,
                  onTap: () => Navigator.of(context).pop(true),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _import(BuildContext context) async {
    final app = context.read<AppState>();
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json', 'zip'],
        dialogTitle: '选择备份文件',
      );
      if (picked.isEmpty || !context.mounted) return;
      final path = picked.first.path;
      if (path == null) return;

      await _autoBackup(app);
      if (!context.mounted) return;
      final isZip = p.extension(path).toLowerCase() == '.zip';
      late Map<String, dynamic> decoded;
      List<({String name, Uint8List bytes})> media = const [];
      if (isZip) {
        final extracted = BackupZip.extract(await File(path).readAsBytes());
        decoded = extracted.data;
        media = extracted.media;
      } else {
        final raw = jsonDecode(await File(path).readAsString());
        if (raw is! Map<String, dynamic>) {
          throw FormatException('备份文件格式不对');
        }
        decoded = raw;
      }
      if (!context.mounted) return;
      final overwrite = await _askMode(context);
      if (overwrite == null || !context.mounted) return;
      // 先落图片，再 reload 数据，避免界面先渲染出缺失的图片占位。
      for (final file in media) {
        await ImageStore.writeBytes(file.name, file.bytes);
      }
      await app.importData(decoded, overwrite: overwrite);
      if (!context.mounted) return;
      toast(context, overwrite ? '已覆盖导入备份' : '已合并导入备份');
    } catch (e) {
      if (!context.mounted) return;
      toast(context, '导入失败：$e');
    }
  }

  Future<void> _clear(BuildContext context) async {
    final ok = await confirmAction(
      context,
      title: '清空所有数据？',
      message: '菜谱、品牌、店铺、用餐记录和已保存的图片都会从本机删除。建议先导出备份。',
      confirmLabel: '全部清空',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    await context.read<AppState>().clearAll();
    await ImageStore.clearAll();
    // 导入前自动留的兜底备份也算本机数据，清空时一并删掉。
    final autoBackup = File(p.join(AppDb.root, 'data', 'auto-backup.json'));
    if (autoBackup.existsSync()) {
      try {
        await autoBackup.delete();
      } on FileSystemException {
        // 删不掉就保留，至少记录和图片已经清空。
      }
    }
    if (!context.mounted) return;
    toast(context, '已清空全部数据');
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final root = AppDb.root;
    final media = ImageStore.basePath;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 900),
        child: ListView(
          padding: pagePadding(context, top: 30, bottom: 64),
          children: [
            PageHeader(
              kicker: 'SYSTEM / 设置',
              title: '设置',
              subtitle: '数据只存在这台设备上，不上传、不联网。',
            ),
            SizedBox(height: 28),
            SectionLabel(text: '数据 · DATA'),
            SizedBox(height: 12),
            SteelPanel(
              padding: EdgeInsets.all(isPhoneWidth(context) ? 14 : 18),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 12.0;
                  final columns = constraints.maxWidth < phoneBreakpoint
                      ? 2
                      : 4;
                  final width =
                      (constraints.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: columns == 2 ? 18 : 0,
                    children: [
                      SizedBox(
                        width: width,
                        child: _Count(
                          label: '菜谱',
                          value: '${app.recipeCount}',
                          unit: '道',
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: _Count(
                          label: '品牌',
                          value: '${app.brandCount}',
                          unit: '个',
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: _Count(
                          label: '店铺',
                          value: '${app.shopCount}',
                          unit: '家',
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: _Count(
                          label: '用餐',
                          value: '${app.mealCount}',
                          unit: '顿',
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            SizedBox(height: 28),
            SectionLabel(text: '备份 · EXPORT'),
            SizedBox(height: 12),
            SteelPanel(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    '把菜谱、品牌、店铺、用餐、购物清单与设置导出成 JSON 或整包 ZIP。'
                    'ZIP 会一起打包图片，导入时会把图片恢复到媒体目录。',
                    style: T.small,
                    hideInEnglish: true,
                  ),
                  SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SteelButton(
                        label: '导出全部数据',
                        icon: Icons.file_download_outlined,
                        onTap: () => _export(context),
                      ),
                      SteelButton(
                        label: '导出整包 ZIP',
                        icon: Icons.folder_zip_outlined,
                        kind: SteelButtonKind.ghost,
                        onTap: () => _exportZip(context),
                      ),
                      SteelButton(
                        label: '导入备份',
                        icon: Icons.file_upload_outlined,
                        kind: SteelButtonKind.ghost,
                        onTap: () => _import(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 28),
            SectionLabel(text: '回收站 · TRASH'),
            SizedBox(height: 12),
            SteelPanel(
              padding: EdgeInsets.all(isPhoneWidth(context) ? 14 : 18),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final text = AppText(
                    '回收站里有 ${app.trash.length} 条记录。删除的菜谱、品牌、店铺和用餐都能从这里恢复。',
                    style: T.small,
                  );
                  final button = SteelButton(
                    label: '打开回收站',
                    icon: Icons.restore_from_trash_rounded,
                    kind: SteelButtonKind.ghost,
                    dense: true,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const TrashPage(),
                      ),
                    ),
                  );
                  if (constraints.maxWidth < 520) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [text, SizedBox(height: 12), button],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: text),
                      SizedBox(width: 12),
                      button,
                    ],
                  );
                },
              ),
            ),
            SizedBox(height: 28),
            SectionLabel(text: '语言 · LANGUAGE'),
            SizedBox(height: 12),
            SteelPanel(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    '系统跟随设备的语言；手动选择后立刻生效。',
                    style: T.small,
                    hideInEnglish: true,
                  ),
                  SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final item in AppLanguage.values)
                        SteelChip(
                          label: switch (item) {
                            AppLanguage.system => '系统',
                            AppLanguage.chinese => '中文',
                            AppLanguage.english => '英文',
                          },
                          dense: true,
                          selected: app.language == item,
                          onTap: () => app.setLanguage(item),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 28),
            SectionLabel(text: '外观 · APPEARANCE'),
            SizedBox(height: 12),
            SteelPanel(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText('系统跟随设备的明暗设置。', style: T.small, hideInEnglish: true),
                  SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final item in AppThemeMode.values)
                        SteelChip(
                          label: switch (item) {
                            AppThemeMode.system => '系统',
                            AppThemeMode.light => '浅色',
                            AppThemeMode.dark => '深色',
                          },
                          dense: true,
                          selected: app.themeMode == item,
                          onTap: () => app.setThemeMode(item),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 28),
            SectionLabel(text: '导航 · NAVIGATION'),
            SizedBox(height: 12),
            SteelPanel(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    '手机底栏显示 3 或 4 个入口；总览固定，其余页面可自选和排序。'
                    '没放进底栏的页面可以从总览的「更多」进入。',
                    style: T.small,
                    hideInEnglish: true,
                  ),
                  SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final count in [3, 4])
                        SteelChip(
                          label: '$count 个入口',
                          dense: true,
                          selected: app.mobileTabs.length == count,
                          onTap: () => app.setMobileTabCount(count),
                        ),
                      SteelButton(
                        label: '恢复默认',
                        icon: Icons.restart_alt_rounded,
                        kind: SteelButtonKind.ghost,
                        dense: true,
                        onTap: () => app.resetMobileTabs(),
                      ),
                    ],
                  ),
                  SizedBox(height: 14),
                  Divider(height: 1, color: Steel.line),
                  SizedBox(height: 6),
                  for (final page in MoreSheet.pages) ...[
                    _NavRow(
                      icon: page.icon,
                      label: page.label,
                      fixed: page.index == 0,
                      selected: app.mobileTabs.contains(_navId(page.index)),
                      canMoveUp: app.mobileTabs.indexOf(_navId(page.index)) > 1,
                      canMoveDown:
                          app.mobileTabs.indexOf(_navId(page.index)) > 0 &&
                          app.mobileTabs.indexOf(_navId(page.index)) <
                              app.mobileTabs.length - 1,
                      onToggle: () => _toggleNav(context, app, page.index),
                      onMove: (delta) =>
                          app.moveMobileTab(_navId(page.index), delta),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: 28),
            SectionLabel(text: '随机 · DICE'),
            SizedBox(height: 12),
            SteelPanel(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText('随机决定时避开最近 N 天吃过的店和菜。候选全被过滤掉时会自动放宽。', style: T.small),
                  SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final days in [0, 3, 7, 14, 30])
                        SteelChip(
                          label: days == 0 ? '不限' : '$days 天内不重复',
                          dense: true,
                          selected: app.avoidDays == days,
                          onTap: () => app.setAvoidDays(days),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 28),
            SectionLabel(text: '存储位置 · STORAGE'),
            SizedBox(height: 12),
            SteelPanel(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AppText('数据目录', style: T.kicker),
                      Spacer(),
                      SteelButton(
                        label: '复制路径',
                        icon: Icons.copy_rounded,
                        kind: SteelButtonKind.ghost,
                        dense: true,
                        onTap: () async {
                          await Clipboard.setData(ClipboardData(text: root));
                          if (!context.mounted) return;
                          toast(context, '路径已复制');
                        },
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  SelectableText(
                    root.isEmpty ? '（尚未初始化）' : root,
                    style: T.mono.copyWith(
                      color: Steel.steel,
                      fontSize: 11.5,
                      height: 1.5,
                    ),
                  ),
                  SizedBox(height: 10),
                  AppText(
                    '图片目录：${media.isEmpty ? '—' : media}',
                    style: T.tiny,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SteelButton(
                        label: '清理孤儿图片',
                        icon: Icons.cleaning_services_outlined,
                        kind: SteelButtonKind.ghost,
                        dense: true,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const MediaCleanupPage(),
                          ),
                        ),
                      ),
                      SteelButton(
                        label: '合并重复数据',
                        icon: Icons.merge_type_rounded,
                        kind: SteelButtonKind.ghost,
                        dense: true,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const DuplicateMergePage(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 28),
            SectionLabel(text: '危险操作 · DANGER'),
            SizedBox(height: 12),
            SteelPanel(
              padding: EdgeInsets.all(isPhoneWidth(context) ? 14 : 18),
              borderColor: Steel.a(Steel.red, 0.28),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final text = AppText('清空本机上的全部记录。这个操作不可撤销。', style: T.small);
                  final button = SteelButton(
                    label: '清空数据',
                    icon: Icons.delete_forever_outlined,
                    kind: SteelButtonKind.danger,
                    onTap: () => _clear(context),
                  );
                  if (constraints.maxWidth < 520) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [text, SizedBox(height: 12), button],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: text),
                      SizedBox(width: 12),
                      button,
                    ],
                  );
                },
              ),
            ),
            SizedBox(height: 28),
            SectionLabel(text: '关于 · ABOUT'),
            SizedBox(height: 12),
            SteelPanel(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(width: 6, height: 26, color: Steel.ember),
                      AppText(
                        AppInfo.name,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.4,
                          color: Steel.text,
                        ),
                      ),
                      AppText(
                        'MEALTAL · ${AppInfo.versionLabel}',
                        style: T.mono,
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  AppText(
                    'Meal + Metal。给吃饭这件事做一本钢铁质感的本地账本：'
                    '菜谱按步骤拆解，材料和步骤都能配图；品牌共享菜单，各店按需覆盖价格；外卖与堂食都记在同一本账里。',
                    style: T.small,
                  ),
                  SizedBox(height: 10),
                  AppText(
                    '本软件以 GPL-3.0-or-later 许可证开源，可自由使用、修改与再分发。',
                    style: T.small,
                  ),
                  SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      TagBadge(text: 'Android'),
                      TagBadge(text: 'macOS'),
                      TagBadge(text: 'Windows'),
                      TagBadge(text: 'iOS'),
                      TagBadge(text: 'Linux'),
                      TagBadge(text: 'OFFLINE'),
                      TagBadge(text: 'GPL-3.0-or-later'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _navId(int index) => [
  'overview',
  'recipes',
  'brands',
  'shops',
  'meals',
  'stats',
  'settings',
][index];

void _toggleNav(BuildContext context, AppState app, int index) {
  final id = _navId(index);
  if (id == 'overview') {
    toast(context, '总览固定在底栏');
    return;
  }
  final selected = app.mobileTabs.contains(id);
  if (selected && app.mobileTabs.length <= 3) {
    toast(context, '至少保留 3 个入口');
    return;
  }
  if (!selected && app.mobileTabs.length >= 4) {
    toast(context, '最多 4 个入口');
    return;
  }
  final next = [
    for (final item in app.mobileTabs)
      if (item != id) item,
    if (!selected) id,
  ];
  app.setMobileTabs(next);
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.icon,
    required this.label,
    required this.fixed,
    required this.selected,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onToggle,
    required this.onMove,
  });

  final IconData icon;
  final String label;
  final bool fixed;
  final bool selected;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback onToggle;
  final ValueChanged<int> onMove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 16, color: selected ? Steel.ember : Steel.faint),
          SizedBox(width: 10),
          Expanded(child: AppText(label, style: T.small)),
          if (fixed)
            AppText('固定', style: T.tiny)
          else ...[
            SteelIconButton(
              icon: Icons.arrow_upward_rounded,
              tooltip: '上移',
              onTap: canMoveUp ? () => onMove(-1) : null,
            ),
            SteelIconButton(
              icon: Icons.arrow_downward_rounded,
              tooltip: '下移',
              onTap: canMoveDown ? () => onMove(1) : null,
            ),
            SizedBox(width: 4),
            SteelChip(
              label: selected ? '已显示' : '显示',
              dense: true,
              selected: selected,
              onTap: onToggle,
            ),
          ],
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.label, required this.value, required this.unit});

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(label, style: T.kicker.copyWith(letterSpacing: 1.6)),
        SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AppText(value, style: T.number.copyWith(fontSize: 26)),
            SizedBox(width: 4),
            if (!context.select<AppState, bool>((app) => app.isEnglish))
              Padding(
                padding: EdgeInsets.only(bottom: 3),
                child: AppText(unit, style: T.tiny),
              ),
          ],
        ),
      ],
    );
  }
}
