import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/media/media_ref.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';

/// Lets the user choose a photo and/or video from the gallery or the camera.
///
/// The OS asks for camera/gallery access only at this moment (in context). If
/// the picker fails or is denied, a message is shown and nothing is attached.
/// Bundled sample media are offered only when a caller passes
/// `allowSamples: true` (never in the shipped screens).
///
/// Returns a media reference string (see [MediaRef]) or `null` when cancelled.
Future<String?> pickMedia(
  BuildContext context, {
  bool photos = true,
  bool videos = false,
  bool allowSamples = false,
}) async {
  final choice = await showModalBottomSheet<_Choice>(
    context: context,
    backgroundColor: AppColors.ivory,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (photos)
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: AppColors.wine),
              title: Text(ctx.t('media.galleryPhoto')),
              onTap: () => Navigator.pop(ctx, _Choice.galleryPhoto),
            ),
          if (photos)
            ListTile(
              leading: Icon(Icons.photo_camera_outlined, color: AppColors.wine),
              title: Text(ctx.t('media.cameraPhoto')),
              onTap: () => Navigator.pop(ctx, _Choice.cameraPhoto),
            ),
          if (videos)
            ListTile(
              leading: Icon(Icons.video_library_outlined, color: AppColors.wine),
              title: Text(ctx.t('media.galleryVideo')),
              onTap: () => Navigator.pop(ctx, _Choice.galleryVideo),
            ),
          if (videos)
            ListTile(
              leading: Icon(Icons.videocam_outlined, color: AppColors.wine),
              title: Text(ctx.t('media.cameraVideo')),
              onTap: () => Navigator.pop(ctx, _Choice.cameraVideo),
            ),
          if (allowSamples)
            ListTile(
              leading: Icon(Icons.auto_awesome_outlined, color: AppColors.textMuted),
              title: Text(ctx.t('media.sample')),
              onTap: () => Navigator.pop(ctx, _Choice.sample),
            ),
        ],
      ),
    ),
  );
  if (choice == null || !context.mounted) return null;
  try {
    final picker = ImagePicker();
    switch (choice) {
      case _Choice.galleryPhoto:
        return (await picker.pickImage(source: ImageSource.gallery, maxWidth: 1800, imageQuality: 85))?.path;
      case _Choice.cameraPhoto:
        return (await picker.pickImage(source: ImageSource.camera, maxWidth: 1800, imageQuality: 85))?.path;
      case _Choice.galleryVideo:
        final v = await picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 3));
        return v == null ? null : MediaRef.video(v.path);
      case _Choice.cameraVideo:
        final v = await picker.pickVideo(source: ImageSource.camera, maxDuration: const Duration(minutes: 3));
        return v == null ? null : MediaRef.video(v.path);
      case _Choice.sample:
        return await _pickSample(context, videos: videos, photos: photos);
    }
  } on Object {
    if (context.mounted) showAppSnack(context, context.t('media.pickFailed'), error: true);
    return null;
  }
}

enum _Choice { galleryPhoto, cameraPhoto, galleryVideo, cameraVideo, sample }

Future<String?> _pickSample(BuildContext context, {required bool videos, required bool photos}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: AppColors.ivory,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(ctx.t('media.pickDemo'), style: AppText.h3),
            const SizedBox(height: 4),
            Text(ctx.t('media.pickDemoNote'), style: AppText.caption),
            const SizedBox(height: 12),
            if (photos)
              Row(
                children: [
                  for (final s in MediaRef.sampleImages)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: GestureDetector(
                          onTap: () => Navigator.of(ctx).pop(s),
                          child: ClipRRect(borderRadius: BorderRadius.circular(14), child: AppImage(s, height: 90)),
                        ),
                      ),
                    ),
                ],
              ),
            if (videos)
              Wrap(
                spacing: 8,
                children: [
                  for (final (i, v) in MediaRef.sampleVideos.indexed)
                    ActionChip(
                      avatar: const Icon(Icons.play_circle_outline),
                      label: Text('${ctx.t('media.sampleVideo')} ${ctx.l10n.number(i + 1)}'),
                      onPressed: () => Navigator.of(ctx).pop(MediaRef.video(v)),
                    ),
                ],
              ),
          ],
        ),
      ),
    ),
  );
}
