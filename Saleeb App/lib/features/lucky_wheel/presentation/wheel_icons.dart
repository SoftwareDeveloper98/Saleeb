import 'package:flutter/material.dart';

/// Icon names a prize / decoration may use (whitelist: JSON can never name an
/// arbitrary glyph).
const wheelIcons = <String, IconData>{
  'card_giftcard': Icons.card_giftcard_rounded,
  'stars': Icons.stars_rounded,
  'star': Icons.star_rounded,
  'emoji_events': Icons.emoji_events_rounded,
  'workspace_premium': Icons.workspace_premium_rounded,
  'local_offer': Icons.local_offer_rounded,
  'redeem': Icons.redeem_rounded,
  'replay': Icons.replay_rounded,
  'favorite': Icons.favorite_rounded,
  'auto_awesome': Icons.auto_awesome_rounded,
  'menu_book': Icons.menu_book_rounded,
  'church': Icons.church_rounded,
  'shopping_bag': Icons.shopping_bag_rounded,
  'ac_unit': Icons.ac_unit_rounded,
  'water_drop': Icons.water_drop_rounded,
  'wb_sunny': Icons.wb_sunny_rounded,
  'spa': Icons.spa_rounded,
  'eco': Icons.eco_rounded,
};

IconData wheelIcon(String name) => wheelIcons[name] ?? Icons.card_giftcard_rounded;
