import 'package:saleeb_app/app/app_routes.dart';

/// Where a home item may point: a preset key or an internal path.
bool homeRouteValid(String r) => homeRoutePresets.containsKey(r) || (r.startsWith('/') && !r.startsWith('//') && !r.contains('://') && !r.contains(' '));

/// Preset key -> route (label key is `home.route.<key>`).
const homeRoutePresets = <String, String>{
  'competition': AppRoutes.studentCompetition,
  'shop': AppRoutes.studentShop,
  'community': AppRoutes.community,
  'bible': AppRoutes.bibleHome,
  'agpeya': AppRoutes.agpeya,
  'reels': AppRoutes.studentReels,
  'events': AppRoutes.events,
  'achievements': AppRoutes.achievements,
  'challenges': AppRoutes.challenges,
  'spin': AppRoutes.spin,
  'friends': AppRoutes.friends,
  'missed': AppRoutes.missed,
  'qr': AppRoutes.studentQr,
  'chat': AppRoutes.chat,
  'offers': AppRoutes.offers,
};
