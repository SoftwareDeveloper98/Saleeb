import 'package:saleeb_app/core/media/media_models.dart';

/// The images that ship inside the app, listed so management users can pick
/// them instead of uploading again. Bundled files are read-only references:
/// they are never copied, replaced or deleted at runtime.
///
/// Keep in sync with `assets/images/saleeb/` (a test checks every path exists
/// when run with `flutter test`).
abstract final class BundledMedia {
  static const _p = 'assets/images/saleeb/';

  static MediaAsset _a(String file, String name, MediaCategory c) => MediaAsset(id: 'bundled:$file', source: MediaSourceType.bundled, ref: '$_p$file', name: name, category: c);

  static final List<MediaAsset> all = List.unmodifiable([
    _a('hero_home.jpg', 'Home hero', MediaCategory.home),
    _a('hero_community.jpg', 'Community hero', MediaCategory.home),
    _a('hero_signup.jpg', 'Sign-up hero', MediaCategory.home),
    _a('bible_banner.jpg', 'Bible banner', MediaCategory.banners),
    _a('card_trip.jpg', 'Trip card', MediaCategory.events),
    _a('card_first_hour.jpg', 'First hour card', MediaCategory.events),
    _a('card_weekly_lesson.jpg', 'Weekly lesson card', MediaCategory.events),
    _a('thumb_lesson.jpg', 'Lesson thumbnail', MediaCategory.events),
    _a('thumb_worship.jpg', 'Worship thumbnail', MediaCategory.events),
    _a('reel_thumb.jpg', 'Reel thumbnail', MediaCategory.general),
    _a('qr_scan_bg.jpg', 'QR scan background', MediaCategory.general),
    _a('prod_airpods.jpg', 'Earbuds', MediaCategory.products),
    _a('prod_headphones.jpg', 'Headphones', MediaCategory.products),
    _a('prod_powerbank.jpg', 'Power bank', MediaCategory.products),
    _a('prod_watch.jpg', 'Watch', MediaCategory.products),
    _a('avatar_mina.jpg', 'Avatar Mina', MediaCategory.characters),
    _a('avatar_mariam.jpg', 'Avatar Mariam', MediaCategory.characters),
    _a('avatar_peter.jpg', 'Avatar Peter', MediaCategory.characters),
    _a('avatar_youssef.jpg', 'Avatar Youssef', MediaCategory.characters),
    _a('saleeb_logo_full.png', 'Saleeb logo', MediaCategory.general),
    _a('saleeb_icon.png', 'Saleeb icon', MediaCategory.general),
    _a('saleeb_splash_logo.png', 'Splash logo', MediaCategory.general),
  ]);

  static MediaAsset? byRef(String ref) {
    for (final a in all) {
      if (a.ref == ref) return a;
    }
    return null;
  }
}
