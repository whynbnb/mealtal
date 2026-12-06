import 'dart:io';

import 'package:mealtal/l10n/app_text.dart';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../../data/image_store.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../layout.dart';
import '../widgets/steel_widgets.dart';

enum _MediaFilter { all, referenced, orphan }

/// 查看所有图片、引用位置，并清理孤儿图片。
class MediaCleanupPage extends StatefulWidget {
  const MediaCleanupPage({super.key});

  @override
  State<MediaCleanupPage> createState() => _MediaCleanupPageState();
}

class _MediaCleanupPageState extends State<MediaCleanupPage> {
  _MediaFilter _filter = _MediaFilter.all;
  List<File> _files = const <File>[];
  Map<String, int> _sizes = const <String, int>{};
  Map<String, List<String>> _refs = const <String, List<String>>{};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final app = context.read<AppState>();
    final files = await ImageStore.allFilesAsync();
    final sizes = <String, int>{};
    for (final file in files) {
      try {
        sizes[p.basename(file.path)] = await file.length();
      } on FileSystemException {
        // 文件刚好被删掉就跳过大小统计。
      }
    }
    if (!mounted) return;
    setState(() {
      _files = files;
      _sizes = sizes;
      _refs = app.imageReferences();
      _loading = false;
    });
  }

  static String _size(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
  }

  Future<void> _delete(BuildContext context, List<String> names) async {
    if (names.isEmpty) return;
    final app = context.read<AppState>();
    final count = await app.deleteOrphanImages(names);
    if (!mounted) return;
    await _load();
    if (!mounted || !context.mounted) return;
    toast(context, '已清理 $count 张图片');
  }

  @override
  Widget build(BuildContext context) {
    final refs = _refs;
    final files = _files;
    final orphans = files
        .where((file) => !refs.containsKey(p.basename(file.path)))
        .toList();
    final filtered = switch (_filter) {
      _MediaFilter.all => files,
      _MediaFilter.referenced =>
        files.where((file) => refs.containsKey(p.basename(file.path))).toList(),
      _MediaFilter.orphan => orphans,
    };
    int sizeOf(File file) => _sizes[p.basename(file.path)] ?? 0;
    final totalSize = files.fold<int>(0, (sum, file) => sum + sizeOf(file));
    final orphanSize = orphans.fold<int>(0, (sum, file) => sum + sizeOf(file));

    return Scaffold(
      backgroundColor: Steel.bg,
      body: Column(
        children: [
          SteelTopBar(
            kicker: 'MEDIA / 图片清理',
            title: '图片清理',
            onBack: () => Navigator.of(context).maybePop(),
            actions: [
              SteelButton(
                label: '清理全部',
                icon: Icons.cleaning_services_outlined,
                kind: SteelButtonKind.danger,
                dense: true,
                onTap: orphans.isEmpty
                    ? null
                    : () async {
                        final ok = await confirmAction(
                          context,
                          title: '清理孤儿图片？',
                          message:
                              '会永久删除 ${orphans.length} 张没有记录引用的图片，'
                              '回收站里可恢复的记录已经排除。',
                          confirmLabel: '清理',
                          danger: true,
                        );
                        if (!ok || !context.mounted) return;
                        await _delete(context, [
                          for (final file in orphans) p.basename(file.path),
                        ]);
                      },
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 820),
                child: ListView(
                  padding: pagePadding(context, top: 24, bottom: 56),
                  children: [
                    if (_loading)
                      Padding(
                        padding: EdgeInsets.only(bottom: 14),
                        child: LinearProgressIndicator(
                          minHeight: 4,
                          backgroundColor: Steel.bgDeep,
                          color: Steel.ember,
                        ),
                      ),
                    SteelPanel(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            '共 ${files.length} 张图片，${refs.length} 个文件仍被记录引用，'
                            '发现 ${orphans.length} 张孤儿图片，占用 ${_size(orphanSize)}。'
                            '媒体目录总大小 ${_size(totalSize)}。',
                            style: T.small,
                          ),
                          SizedBox(height: 8),
                          AppText(
                            '清理只删除没有引用位置的图片，菜谱、店铺或用餐里的图片会保留。',
                            style: T.tiny,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        SteelChip(
                          label: '全部 ${files.length}',
                          dense: true,
                          selected: _filter == _MediaFilter.all,
                          onTap: () =>
                              setState(() => _filter = _MediaFilter.all),
                        ),
                        SteelChip(
                          label: '已引用 ${files.length - orphans.length}',
                          dense: true,
                          selected: _filter == _MediaFilter.referenced,
                          onTap: () =>
                              setState(() => _filter = _MediaFilter.referenced),
                        ),
                        SteelChip(
                          label: '孤儿 ${orphans.length}',
                          dense: true,
                          selected: _filter == _MediaFilter.orphan,
                          onTap: () =>
                              setState(() => _filter = _MediaFilter.orphan),
                        ),
                      ],
                    ),
                    SizedBox(height: 18),
                    if (filtered.isEmpty)
                      EmptyState(
                        icon: Icons.photo_library_outlined,
                        title: _filter == _MediaFilter.orphan
                            ? '没有孤儿图片'
                            : '还没有图片',
                        hint: _filter == _MediaFilter.orphan
                            ? '媒体目录里的图片都还被使用。'
                            : '在菜谱、店铺或用餐里添加图片后会出现在这里。',
                      )
                    else
                      for (final file in filtered)
                        Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: SteelPanel(
                            padding: EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.image_outlined,
                                  size: 17,
                                  color: Steel.faint,
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AppText(
                                        p.basename(file.path),
                                        style: T.small,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      SizedBox(height: 3),
                                      AppText(
                                        refs[p.basename(file.path)]?.join(
                                              ' · ',
                                            ) ??
                                            '没有引用位置',
                                        style: T.tiny,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                AppText(
                                  sizeOf(file) == 0 ? '—' : _size(sizeOf(file)),
                                  style: T.tiny,
                                ),
                                SizedBox(width: 10),
                                if (!refs.containsKey(p.basename(file.path)))
                                  SteelIconButton(
                                    icon: Icons.delete_outline_rounded,
                                    color: Steel.red,
                                    onTap: () => _delete(context, [
                                      p.basename(file.path),
                                    ]),
                                  ),
                              ],
                            ),
                          ),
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
