import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';

/// Circular avatar with the gold ring used across the references.
/// Falls back to the first letter of [name] when there is no picture.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    required this.name,
    this.imagePath,
    this.radius = 26,
    this.ring = true,
    super.key,
  });

  final String name;
  final String? imagePath;
  final double radius;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final inner = radius * 2;
    final Widget content = ClipOval(
      child: SizedBox(
        width: inner,
        height: inner,
        child: imagePath != null && imagePath!.isNotEmpty
            ? AppImage(imagePath!, fit: BoxFit.cover)
            : Container(
                color: AppColors.wine,
                alignment: Alignment.center,
                child: Text(
                  name.isEmpty ? '?' : String.fromCharCode(name.runes.first),
                  style: AppText.h2.copyWith(
                    color: AppColors.white,
                    fontSize: radius * 0.9,
                  ),
                ),
              ),
      ),
    );
    if (!ring) return content;
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.goldSheen, AppColors.gold],
        ),
      ),
      child: content,
    );
  }
}
