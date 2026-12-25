import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/dialog_config.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';

/// Whitelisted dialog icons (admin picks by name).
const dialogIcons = <String, IconData>{
  'check_circle': Icons.check_circle_rounded,
  'error': Icons.error_rounded,
  'warning': Icons.warning_amber_rounded,
  'info': Icons.info_rounded,
  'help': Icons.help_rounded,
  'celebration': Icons.celebration_rounded,
  'favorite': Icons.favorite_rounded,
  'star': Icons.star_rounded,
  'church': Icons.church_rounded,
  'cancel': Icons.cancel_rounded,
  'lock': Icons.lock_rounded,
  'wifi_off': Icons.wifi_off_rounded,
  'ac_unit': Icons.ac_unit_rounded,
  'wb_sunny': Icons.wb_sunny_rounded,
  'spa': Icons.spa_rounded,
};

/// Fully resolved look of one dialog.
class ResolvedDialogStyle {
  const ResolvedDialogStyle({
    required this.kind,
    required this.accent,
    required this.background,
    required this.text,
    required this.button,
    required this.buttonText,
    required this.icon,
    required this.radius,
    required this.animation,
    required this.haptic,
    required this.sound,
    this.ornament,
  });

  final DialogKind kind;
  final Color accent;
  final Color background;
  final Color text;
  final Color button;
  final Color buttonText;
  final IconData icon;
  final double radius;
  final String animation;
  final bool haptic;
  final bool sound;

  /// Small seasonal decoration next to the icon (null in ordinary time).
  final IconData? ornament;
}

/// Season facts the manager needs (kept as plain values so it has no
/// dependency on the season feature and can be unit tested).
class DialogSeasonInfo {
  const DialogSeasonInfo({this.seasonId, this.primary, this.accent, this.surface, this.textDark});

  final String? seasonId;
  final Color? primary;
  final Color? accent;
  final Color? surface;
  final Color? textDark;
}

/// Single source of truth for how dialogs look. Nothing else hardcodes dialog
/// colours.
///
/// Precedence (later wins, per field):
///   semantic default -> seasonal look (if `followSeason`) -> admin "all
///   seasons" override -> admin override for the active season.
/// The semantic accent of each kind is kept unless the admin overrides it, so
/// an error is always recognisable as an error.
class DialogThemeManager extends ChangeNotifier {
  DialogThemeManager(this._storage) {
    _config = DialogConfig.fromJson(_storage?.readJson(storageKey));
  }

  static const storageKey = 'dialog_theme_v1';

  final LocalStorage? _storage;
  late DialogConfig _config;

  DialogConfig get config => _config;

  static const _semantic = {
    DialogKind.success: 0xFF2E8B3F,
    DialogKind.error: 0xFFC62828,
    DialogKind.warning: 0xFFD98200,
    DialogKind.info: 0xFF1E6FB8,
  };

  static const _calm = {'great_lent', 'holy_week', 'nativity_fast', 'st_mary_fast'};

  static IconData defaultIcon(DialogKind k) => switch (k) {
    DialogKind.success => Icons.check_circle_rounded,
    DialogKind.error => Icons.error_rounded,
    DialogKind.warning => Icons.warning_amber_rounded,
    DialogKind.info => Icons.info_rounded,
    DialogKind.confirm => Icons.help_rounded,
  };

  static IconData? ornamentFor(String? seasonId) => switch (seasonId) {
    'nativity_feast' => Icons.ac_unit_rounded,
    'epiphany' => Icons.star_rounded,
    'easter' || 'resurrection_season' => Icons.wb_sunny_rounded,
    'great_lent' || 'holy_week' => Icons.spa_rounded,
    'st_mary_fast' => Icons.favorite_rounded,
    'nativity_fast' => Icons.star_border_rounded,
    _ => null,
  };

  Future<void> save(DialogConfig c) async {
    _config = c;
    notifyListeners();
    await _storage?.writeJson(storageKey, c.toJson());
  }

  Future<void> reset() => save(DialogConfig.defaults);

  /// Resolves the look of [kind]. [season] is the active (or previewed)
  /// season; pass `null` for plain defaults.
  ResolvedDialogStyle resolve(DialogKind kind, {DialogSeasonInfo? season, bool dark = false, KindStyle? preview}) {
    final follow = _config.followSeason && season != null;
    final id = follow ? season.seasonId : null;
    final primary = follow ? season.primary : null;
    final surface = follow ? season.surface : null;

    // 1. semantic default + seasonal derivation
    final accent0 = kind == DialogKind.confirm ? (primary ?? AppColors.wine) : Color(_semantic[kind]!);
    var s = KindStyle(
      accent: accent0.toARGB32(),
      background: dark ? 0xFF2B2229 : (surface ?? AppColors.white).toARGB32(),
      text: dark ? 0xFFF5ECF1 : (season?.textDark != null && follow ? season.textDark!.toARGB32() : 0xFF2B1B24),
      button: (kind == DialogKind.confirm ? accent0 : accent0).toARGB32(),
      icon: null,
      radius: id != null && _calm.contains(id) ? 16 : 26,
      animation: id != null && _calm.contains(id) ? 'fade' : 'scale',
      haptic: kind == DialogKind.error || kind == DialogKind.warning,
      sound: false,
    );
    // 2. admin overrides
    s = s.over(_config.globalOf(kind));
    if (follow) s = s.over(_config.seasonalOf(id, kind));
    s = s.over(preview);

    final accent = Color(s.accent!);
    final button = Color(s.button!);
    return ResolvedDialogStyle(
      kind: kind,
      accent: accent,
      background: Color(s.background!),
      text: Color(s.text!),
      button: button,
      buttonText: s.buttonText == null ? (button.computeLuminance() > 0.55 ? AppColors.ink : AppColors.white) : Color(s.buttonText!),
      icon: dialogIcons[s.icon] ?? defaultIcon(kind),
      radius: s.radius!,
      animation: s.animation!,
      haptic: s.haptic ?? false,
      sound: s.sound ?? false,
      ornament: follow ? ornamentFor(id) : null,
    );
  }
}
