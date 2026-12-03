import 'package:material_ui/material_ui.dart';

import '../../data/image_store.dart';
import '../../theme/steel_theme.dart';

/// 从本地媒体库读图；缺失时给一块带纹理的钢板占位。
class SteelImage extends StatelessWidget {
  const SteelImage({
    super.key,
    this.name,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.icon = Icons.restaurant_rounded,
    this.radius,
  });

  final String? name;
  final BoxFit fit;
  final double? width;
  final double? height;
  final IconData icon;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final file = ImageStore.resolve(name);
    if (file == null) return _placeholder();
    final image = Image.file(
      file,
      fit: fit,
      width: width,
      height: height,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      errorBuilder: (context, error, stack) => _placeholder(),
    );
    if (radius == null) return image;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius!),
      child: image,
    );
  }

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Steel.panelHi, Steel.panel],
        ),
        borderRadius: radius == null ? null : BorderRadius.circular(radius!),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 22, color: Steel.a(Steel.faint, 0.85)),
    );
  }
}

/// 方形缩略图 + 点击换图。
class ImageSlot extends StatelessWidget {
  const ImageSlot({
    super.key,
    this.name,
    this.onTap,
    this.onClear,
    this.size = 64,
    this.icon = Icons.add_photo_alternate_outlined,
  });

  final String? name;
  final VoidCallback? onTap;
  final VoidCallback? onClear;
  final double size;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: onTap,
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Steel.bgDeep,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Steel.line),
                  ),
                  child: name == null
                      ? Icon(icon, size: 18, color: Steel.faint)
                      : SteelImage(name: name),
                ),
              ),
            ),
          ),
          if (name != null && onClear != null)
            Positioned(
              right: 2,
              top: 2,
              child: GestureDetector(
                onTap: onClear,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: Steel.a(Colors.black, 0.65),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: Steel.lineHi),
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 12,
                    color: Steel.text,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
