import 'package:mealtal/l10n/app_text.dart';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../../data/image_store.dart';
import '../../state/app_state.dart';
import '../../theme/steel_theme.dart';
import '../widgets/steel_widgets.dart';

/// 找出 media 目录里已经没有记录引用的图片。
class MediaCleanupPage extends StatefulWidget {
  const MediaCleanupPage({super.key});

  @override
  State<MediaCleanupPage> createState() => _MediaCleanupPageState();
}

class _MediaCleanupPageState extends State<MediaCleanupPage> {
  late List<File> _orphans;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    final app = context.read<AppState>();
    _orphans = ImageStore.orphanFiles(app.referencedImageNames());
  }

  static String _size(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
  }

  Future<void> _delete(List<String> names) async {
    if (names.isEmpty) return;
    final app = context.read<AppState>();
    final count = await app.deleteOrphanImages(names);
    if (!mounted) return;
    setState(() => _refresh());
    toast(context, '已清理 $count 张图片');
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final totalSize = ImageStore.directorySize();
    final orphanSize = _orphans.fold<int>(
      0,
      (sum, file) => sum + file.lengthSync(),
    );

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
                onTap: _orphans.isEmpty
                    ? null
                    : () => _delete([
                      for (final file in _orphans) p.basename(file.path),
                    ]),
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 820),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(24, 24, 24, 56),
                  children: [
                    SteelPanel(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            '共 ${app.referencedImageNames().length} 张图片仍被记录引用，'
                            '发现 ${_orphans.length} 张孤儿图片，占用 ${_size(orphanSize)}。'
                            '媒体目录总大小 ${_size(totalSize)}。',
                            style: T.small,
                          ),
                          SizedBox(height: 8),
                          AppText(
                            '清理只删除已经没有记录引用的文件，不会动菜谱、店铺或用餐里的图片。',
                            style: T.tiny,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 24),
                    if (_orphans.isEmpty)
                      EmptyState(
                        icon: Icons.photo_library_outlined,
                        title: '没有孤儿图片',
                        hint: '媒体目录里的图片都还被使用。',
                      )
                    else
                      for (final file in _orphans)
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
                                  child: AppText(
                                    p.basename(file.path),
                                    style: T.small,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                AppText(
                                  _size(file.lengthSync()),
                                  style: T.tiny,
                                ),
                                SizedBox(width: 10),
                                SteelIconButton(
                                  icon: Icons.delete_outline_rounded,
                                  color: Steel.red,
                                  onTap: () => _delete([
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
