import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/features/home_config/domain/home_routes.dart';

/// Whitelisted icons an admin can choose for sections and items.
const homeIcons = <String, IconData>{
  'trophy': Icons.emoji_events_outlined,
  'shop': Icons.shopping_bag_outlined,
  'groups': Icons.groups_outlined,
  'book': Icons.menu_book_outlined,
  'pray': Icons.volunteer_activism_outlined,
  'movie': Icons.movie_creation_outlined,
  'event': Icons.event_outlined,
  'chat': Icons.chat_bubble_outline_rounded,
  'campaign': Icons.campaign_outlined,
  'star': Icons.star_outline_rounded,
  'family': Icons.family_restroom,
  'gift': Icons.card_giftcard_rounded,
  'church': Icons.church_outlined,
  'spin': Icons.casino_outlined,
  'heart': Icons.favorite_border_rounded,
  'school': Icons.school_outlined,
  'music': Icons.music_note_outlined,
  'camera': Icons.photo_camera_outlined,
  'bell': Icons.notifications_none_rounded,
  'map': Icons.map_outlined,
};

IconData homeIcon(String? name, [IconData fallback = Icons.widgets_outlined]) => homeIcons[name] ?? fallback;

const _shellRoutes = {AppRoutes.studentHome, AppRoutes.studentCompetition, AppRoutes.studentReels, AppRoutes.studentShop, AppRoutes.studentAccount};

/// Opens a home item's target. Only preset keys or internal paths are valid,
/// so a config can never send people to an arbitrary external address.
void openHomeRoute(BuildContext context, String? route) {
  if (route == null || !homeRouteValid(route)) return;
  final path = homeRoutePresets[route] ?? route;
  if (_shellRoutes.contains(path)) {
    context.go(path);
  } else {
    context.push(path);
  }
}

/// Campaign occasions a banner can be tagged with (label key `home.occ.<key>`).
const homeOccasions = ['christmasFast', 'christmas', 'epiphany', 'resurrection', 'greatLent', 'nayrouz', 'event', 'anniversary', 'spiritual'];
