/// Media items are plain strings so posts, chat, reels, profiles and the shop
/// can all store them the same way.
///
/// * `assets/...`              bundled demo image
/// * `media://<id>`           an image uploaded through the media library
/// * `http(s)://...`, `blob:`  network (web picks are `blob:` URLs)
/// * anything else             a local file path chosen on the device
/// * `video:<source>`          the same three forms, but a video
abstract final class MediaRef {
  static const _videoPrefix = 'video:';
  static const _videoExtensions = ['.mp4', '.mov', '.m4v', '.webm', '.mkv', '.3gp'];

  static String video(String source) => '$_videoPrefix$source';

  static bool isVideo(String ref) {
    if (ref.startsWith(_videoPrefix)) return true;
    final lower = ref.toLowerCase().split('?').first;
    return _videoExtensions.any(lower.endsWith);
  }

  /// The path/URL without the `video:` marker.
  static String source(String ref) => ref.startsWith(_videoPrefix) ? ref.substring(_videoPrefix.length) : ref;

  static bool isAsset(String ref) => source(ref).startsWith('assets/');

  static bool isNetwork(String ref) {
    final s = source(ref);
    return s.startsWith('http://') || s.startsWith('https://') || s.startsWith('blob:');
  }

  static bool isUploaded(String ref) => source(ref).startsWith('media://');

  static bool isFile(String ref) => !isAsset(ref) && !isNetwork(ref) && !isUploaded(ref);

  /// Demo videos (public Flutter sample assets) for the "sample" choice.
  static const sampleVideos = [
    'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
    'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4',
  ];

  static const sampleImages = [
    'assets/images/saleeb/thumb_lesson.jpg',
    'assets/images/saleeb/thumb_worship.jpg',
    'assets/images/saleeb/card_trip.jpg',
  ];
}
