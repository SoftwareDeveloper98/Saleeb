import 'dart:typed_data';

import 'package:saleeb_app/core/media/media_models.dart';

/// Why an image was refused. The UI maps [key] to a translated message.
enum MediaProblem { empty, badUrl, notHttp, urlCredentials, urlTooLong, unsupportedType, tooLarge, mismatch, unreadable, animatedNotAllowed, tooManyImages, tooSmall }

class MediaCheck {
  const MediaCheck.ok({this.mime, this.animated = false}) : problem = null;
  const MediaCheck.bad(this.problem)
      : mime = null,
        animated = false;

  final MediaProblem? problem;
  final String? mime;
  final bool animated;

  bool get ok => problem == null;
  String get messageKey => 'media.err.${problem!.name}';
}

/// Pure checks. File type is decided from the **bytes**, never the extension.
abstract final class MediaValidation {
  static const _imageExt = {'jpg', 'jpeg', 'png', 'webp', 'gif'};

  /// Typical image URL. Only `http(s)`, no embedded credentials, sane length.
  /// (Whether it really serves an image is checked by loading it.)
  static MediaCheck url(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return const MediaCheck.bad(MediaProblem.empty);
    if (s.length > MediaLimits.maxUrlLength) return const MediaCheck.bad(MediaProblem.urlTooLong);
    if (RegExp(r'\s').hasMatch(s)) return const MediaCheck.bad(MediaProblem.badUrl);
    final u = Uri.tryParse(s);
    if (u == null || !u.hasScheme) return const MediaCheck.bad(MediaProblem.badUrl);
    if (u.scheme != 'https' && u.scheme != 'http') return const MediaCheck.bad(MediaProblem.notHttp);
    if (u.host.isEmpty) return const MediaCheck.bad(MediaProblem.badUrl);
    if (u.userInfo.isNotEmpty) return const MediaCheck.bad(MediaProblem.urlCredentials);
    if (!u.host.contains('.') && u.host != 'localhost') return const MediaCheck.bad(MediaProblem.badUrl);
    final ext = u.path.split('.').last.toLowerCase();
    final looksLikeImage = _imageExt.contains(ext);
    return MediaCheck.ok(mime: looksLikeImage ? _mimeOfExt(ext) : null, animated: ext == 'gif');
  }

  static String _mimeOfExt(String e) => switch (e) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/gif',
      };

  /// Detects the real type from the first bytes. `null` = not a supported image
  /// (SVG, HTML, executables, text ... are all rejected).
  static String? sniff(Uint8List b) {
    if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return 'image/jpeg';
    if (b.length >= 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47 && b[4] == 0x0D && b[5] == 0x0A && b[6] == 0x1A && b[7] == 0x0A) return 'image/png';
    if (b.length >= 6 && b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x38 && (b[4] == 0x39 || b[4] == 0x37) && b[5] == 0x61) return 'image/gif';
    if (b.length >= 12 && b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46 && b[8] == 0x57 && b[9] == 0x45 && b[10] == 0x42 && b[11] == 0x50) return 'image/webp';
    return null;
  }

  /// Validates picked file bytes for a field. [fileName] is only compared with
  /// the detected type to catch renamed files.
  static MediaCheck file(Uint8List bytes, {String fileName = '', required MediaFieldSpec spec}) {
    if (bytes.isEmpty) return const MediaCheck.bad(MediaProblem.empty);
    if (bytes.length > spec.maxBytes) return const MediaCheck.bad(MediaProblem.tooLarge);
    final mime = sniff(bytes);
    if (mime == null) return const MediaCheck.bad(MediaProblem.unsupportedType);
    final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';
    if (ext.isNotEmpty && _imageExt.contains(ext) && _mimeOfExt(ext) != mime) return const MediaCheck.bad(MediaProblem.mismatch);
    final animated = mime == 'image/gif';
    if (animated && !spec.allowAnimated) return const MediaCheck.bad(MediaProblem.animatedNotAllowed);
    return MediaCheck.ok(mime: mime, animated: animated);
  }

  /// A bundled-asset reference must stay inside `assets/`.
  static bool bundledPath(String ref) => ref.startsWith('assets/') && !ref.contains('..') && !ref.contains('\\');
}
