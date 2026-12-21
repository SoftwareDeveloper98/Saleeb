import 'dart:io' show File;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/media/media_ref.dart';

/// Which size a widget needs. A real image service maps this to a variant
/// (see [ImageUrlResolver]); today it only drives decode size and docs.
enum ImageVariant { thumb, small, medium, large, original }

/// Turns a stored image URL into the URL of the requested variant.
///
/// The default keeps the URL unchanged: there is **no CDN or resizing service
/// in this project yet**, so nothing is invented. When one exists, set
/// [AppImage.resolver] once (e.g. append `?w=320`) and every image benefits.
typedef ImageUrlResolver = String Function(String url, ImageVariant variant);

/// Image used everywhere (assets, picked files, http(s) URLs).
///
/// * decodes at the size it is shown (`cacheWidth`/`cacheHeight`) instead of at
///   the file's full resolution, which bounds memory in long lists,
/// * shows a placeholder while loading and a fallback when it fails,
/// * fades in without shifting layout (give it `width`/`height` or a parent
///   with bounds),
/// * network images are fetched lazily when their widget is built (inside
///   `ListView.builder`, only visible rows) and share Flutter's bounded
///   [ImageCache]. Call [AppImage.clearCaches] on logout so private images do
///   not survive the session.
class AppImage extends StatelessWidget {
  const AppImage(
    this.path, {
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.alignment = Alignment.center,
    this.variant = ImageVariant.medium,
    super.key,
  });

  final String path;
  final BoxFit fit;
  final double? width;
  final double? height;
  final AlignmentGeometry alignment;
  final ImageVariant variant;

  /// Bytes of an image uploaded through the media library (`media://id`).
  /// Set once at start-up by the media library.
  static Uint8List? Function(String ref)? uploadedBytes;

  /// Optional hook for a future image service. Identity by default.
  static ImageUrlResolver resolver = (url, _) => url;

  /// Bounds Flutter's decoded-image cache (defaults are 1000 images / 100 MB).
  static void configureCache({int maxImages = 200, int maxBytes = 60 << 20}) {
    final c = PaintingBinding.instance.imageCache;
    c.maximumSize = maxImages;
    c.maximumSizeBytes = maxBytes;
  }

  /// Drops every decoded image held in memory (logout / account switch).
  static void clearCaches() {
    final c = PaintingBinding.instance.imageCache;
    c.clear();
    c.clearLiveImages();
  }

  @override
  Widget build(BuildContext context) {
    final image = width != null || height != null
        ? _build(context, width, height)
        : LayoutBuilder(
            builder: (context, c) => _build(
              context,
              c.hasBoundedWidth ? c.maxWidth : null,
              c.hasBoundedHeight ? c.maxHeight : null,
            ),
          );
    if (MediaQuery.disableAnimationsOf(context)) return image;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.965, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      builder: (context, progress, child) => Opacity(
        opacity: progress,
        child: Transform.scale(scale: progress, child: child),
      ),
      child: image,
    );
  }

  Widget _build(BuildContext context, double? w, double? h) {
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    int? px(double? v) => v != null && v.isFinite && v > 0 ? (v * dpr).round() : null;
    // Give the decoder only one bound so the aspect ratio is kept.
    final cw = px(w);
    final ch = cw == null ? px(h) : null;

    Widget placeholder() => Container(width: width, height: height, color: AppColors.lavender);
    Widget error(BuildContext _, Object _, StackTrace? _) => Container(
          width: width,
          height: height,
          color: AppColors.lavender,
          alignment: Alignment.center,
          child: Icon(Icons.image_not_supported_outlined, color: AppColors.textMuted),
        );
    Widget fade(BuildContext context, Widget child, int? frame, bool sync) {
      if (sync || MediaQuery.disableAnimationsOf(context)) return child;
      final loaded = frame != null;
      return AnimatedOpacity(
        opacity: loaded ? 1 : 0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: AnimatedScale(
          scale: loaded ? 1 : 0.97,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          child: loaded ? child : placeholder(),
        ),
      );
    }

    if (MediaRef.isNetwork(path)) {
      return Image.network(
        resolver(path, variant),
        fit: fit,
        width: width,
        height: height,
        alignment: alignment,
        cacheWidth: cw,
        cacheHeight: ch,
        gaplessPlayback: true,
        frameBuilder: fade,
        loadingBuilder: (context, child, p) => p == null ? child : Stack(fit: StackFit.passthrough, children: [placeholder(), Opacity(opacity: 0, child: child)]),
        errorBuilder: error,
      );
    }
    if (MediaRef.isUploaded(path)) {
      final b = uploadedBytes?.call(path);
      if (b == null) return error(context, 'missing', null);
      return Image.memory(b, fit: fit, width: width, height: height, alignment: alignment, cacheWidth: cw, cacheHeight: ch, gaplessPlayback: true, errorBuilder: error);
    }
    if (MediaRef.isFile(path)) {
      return Image.file(File(path), fit: fit, width: width, height: height, alignment: alignment, cacheWidth: cw, cacheHeight: ch, frameBuilder: fade, errorBuilder: error);
    }
    return Image.asset(path, fit: fit, width: width, height: height, alignment: alignment, cacheWidth: cw, cacheHeight: ch, errorBuilder: error);
  }
}
