import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.url,
    this.size = 40,
    this.onTap,
    this.showRing = false,
  });

  final String? url;
  final double size;
  final VoidCallback? onTap;
  final bool showRing;

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface,
        border: showRing
            ? null
            : Border.all(color: AppColors.border, width: 0.5),
        gradient: showRing
            ? const LinearGradient(
                colors: [
                  Color(0xFFF58529),
                  Color(0xFFDD2A7B),
                  Color(0xFF8134AF),
                ],
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
              )
            : null,
      ),
      padding: showRing ? const EdgeInsets.all(2.5) : EdgeInsets.zero,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: showRing ? Border.all(color: Colors.white, width: 2) : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: url != null && url!.isNotEmpty ? _image(url!) : _placeholder(),
      ),
    );

    if (onTap == null) return avatar;
    return GestureDetector(onTap: onTap, child: avatar);
  }

  Widget _image(String src) {
    if (src.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: src,
        fit: BoxFit.cover,
        placeholder: (_, __) => _placeholder(),
        errorWidget: (_, __, ___) => _placeholder(),
      );
    }
    final path = src.startsWith('file:') ? Uri.parse(src).toFilePath() : src;
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _placeholder(),
    );
  }

  Widget _placeholder() {
    return ColoredBox(
      color: AppColors.surface,
      child: Icon(Icons.person, size: size * 0.55, color: AppColors.textSecondary),
    );
  }
}
