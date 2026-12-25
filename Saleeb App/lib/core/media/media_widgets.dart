import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/media/media_ref.dart';
import 'package:saleeb_app/core/media/media_viewer.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';

/// A photo, or a dark play tile for a video, that opens the full-screen
/// viewer (zoom / pan / close) when tapped. [gallery] + [index] let the
/// viewer swipe between the sibling items.
class MediaTile extends StatelessWidget {
  const MediaTile({
    required this.media,
    this.gallery,
    this.index = 0,
    this.height,
    this.width = double.infinity,
    this.radius = 16,
    this.openOnTap = true,
    super.key,
  });

  final String media;
  final List<String>? gallery;
  final int index;
  final double? height;
  final double width;
  final double radius;
  final bool openOnTap;

  @override
  Widget build(BuildContext context) {
    final isVideo = MediaRef.isVideo(media);
    final child = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: isVideo
          ? Container(
              width: width,
              height: height ?? 190,
              color: AppColors.black,
              alignment: Alignment.center,
              child: const Icon(Icons.play_circle_fill_rounded, color: AppColors.white70, size: 56),
            )
          : AppImage(media, height: height ?? 190, width: width, fit: BoxFit.cover),
    );
    if (!openOnTap) return child;
    return GestureDetector(
      onTap: () => openMediaViewer(context, gallery ?? [media], initial: gallery == null ? 0 : index),
      child: child,
    );
  }
}

/// Makes any avatar / name open that person's profile.
class ProfileTap extends StatelessWidget {
  const ProfileTap({required this.userId, required this.child, super.key});

  final String userId;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => context.push(AppRoutes.profile(userId)),
    child: child,
  );
}
