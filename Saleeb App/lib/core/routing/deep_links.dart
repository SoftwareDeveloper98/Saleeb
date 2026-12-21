/// Canonical, shareable URLs for every meaningful screen.
///
/// The same path works as: a go_router location, a web URL, an Android App
/// Link / iOS Universal Link (once the domain is verified, see
/// docs/DEEP_LINKS.md) and the `osrety://` custom scheme fallback. Legacy
/// `saleeb://` links remain accepted for compatibility.
abstract final class DeepLinks {
  static const webBase = String.fromEnvironment(
    'WEB_BASE_URL',
    defaultValue: 'https://saleeb.app',
  );

  /// `/shared/community/post/FP-01` -> `https://saleeb.app/shared/community/post/FP-01`
  static String web(String path) => '$webBase$path';

  /// `osrety://open/shared/community/post/FP-01`
  static String scheme(String path) => 'osrety://open$path';

  /// Converts any incoming link (https or custom scheme) to an in-app path.
  static String? toPath(String link) {
    final uri = Uri.tryParse(link);
    if (uri == null) return null;
    if (uri.scheme == 'osrety' || uri.scheme == 'saleeb') {
      final host = uri.host;
      final path = uri.path;
      final joined = host == 'open' ? path : '/$host$path';
      return uri.hasQuery ? '$joined?${uri.query}' : joined;
    }
    if (uri.scheme == 'https' || uri.scheme == 'http') {
      final path = uri.path.isEmpty ? '/' : uri.path;
      return uri.hasQuery ? '$path?${uri.query}' : path;
    }
    return null;
  }
}
