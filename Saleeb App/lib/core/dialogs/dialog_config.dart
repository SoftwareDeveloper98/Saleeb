/// Pure data model of the dialog look. No Flutter imports so it can be tested
/// and, later, served by the backend.
enum DialogKind { success, error, warning, info, confirm }

/// Per-kind overrides set by the admin. Every field is optional: `null` means
/// "use the seasonal / default value".
class KindStyle {
  const KindStyle({this.accent, this.background, this.text, this.button, this.buttonText, this.icon, this.radius, this.animation, this.haptic, this.sound});

  /// ARGB ints.
  final int? accent;
  final int? background;
  final int? text;
  final int? button;
  final int? buttonText;

  /// A name from the icon whitelist (see `dialogIcons`).
  final String? icon;
  final double? radius;

  /// `scale`, `fade`, `slide` or `none`.
  final String? animation;
  final bool? haptic;
  final bool? sound;

  static const animations = ['scale', 'fade', 'slide', 'none'];

  bool get isEmpty => accent == null && background == null && text == null && button == null && buttonText == null && icon == null && radius == null && animation == null && haptic == null && sound == null;

  KindStyle copyWith({
    int? accent,
    int? background,
    int? text,
    int? button,
    int? buttonText,
    String? icon,
    double? radius,
    String? animation,
    bool? haptic,
    bool? sound,
    bool clearAccent = false,
    bool clearBackground = false,
    bool clearText = false,
    bool clearButton = false,
    bool clearButtonText = false,
    bool clearIcon = false,
    bool clearRadius = false,
    bool clearAnimation = false,
    bool clearHaptic = false,
    bool clearSound = false,
  }) => KindStyle(
    accent: clearAccent ? null : (accent ?? this.accent),
    background: clearBackground ? null : (background ?? this.background),
    text: clearText ? null : (text ?? this.text),
    button: clearButton ? null : (button ?? this.button),
    buttonText: clearButtonText ? null : (buttonText ?? this.buttonText),
    icon: clearIcon ? null : (icon ?? this.icon),
    radius: clearRadius ? null : (radius ?? this.radius),
    animation: clearAnimation ? null : (animation ?? this.animation),
    haptic: clearHaptic ? null : (haptic ?? this.haptic),
    sound: clearSound ? null : (sound ?? this.sound),
  );

  /// Fields of [other] win where they are set.
  KindStyle over(KindStyle? other) => other == null
      ? this
      : KindStyle(
          accent: other.accent ?? accent,
          background: other.background ?? background,
          text: other.text ?? text,
          button: other.button ?? button,
          buttonText: other.buttonText ?? buttonText,
          icon: other.icon ?? icon,
          radius: other.radius ?? radius,
          animation: other.animation ?? animation,
          haptic: other.haptic ?? haptic,
          sound: other.sound ?? sound,
        );

  Map<String, Object?> toJson() => {
    if (accent != null) 'accent': accent,
    if (background != null) 'background': background,
    if (text != null) 'text': text,
    if (button != null) 'button': button,
    if (buttonText != null) 'buttonText': buttonText,
    if (icon != null) 'icon': icon,
    if (radius != null) 'radius': radius,
    if (animation != null) 'animation': animation,
    if (haptic != null) 'haptic': haptic,
    if (sound != null) 'sound': sound,
  };

  static int? _c(Object? v) => v is int ? v : (v is num ? v.toInt() : null);

  factory KindStyle.fromJson(Map<dynamic, dynamic> j) {
    final anim = j['animation'];
    final r = j['radius'];
    return KindStyle(
      accent: _c(j['accent']),
      background: _c(j['background']),
      text: _c(j['text']),
      button: _c(j['button']),
      buttonText: _c(j['buttonText']),
      icon: j['icon'] is String ? j['icon'] as String : null,
      radius: r is num ? r.toDouble().clamp(0, 40).toDouble() : null,
      animation: anim is String && animations.contains(anim) ? anim : null,
      haptic: j['haptic'] is bool ? j['haptic'] as bool : null,
      sound: j['sound'] is bool ? j['sound'] as bool : null,
    );
  }
}

/// What the admin configured.
class DialogConfig {
  const DialogConfig({this.followSeason = true, this.global = const {}, this.seasonal = const {}});

  /// `true`: dialogs adopt the active season's look (and the admin's per-season
  /// overrides). `false`: seasons are ignored.
  final bool followSeason;

  /// Applies in every season (kind -> overrides).
  final Map<DialogKind, KindStyle> global;

  /// seasonId -> kind -> overrides. Beats [global] while that season is active.
  final Map<String, Map<DialogKind, KindStyle>> seasonal;

  static const defaults = DialogConfig();

  KindStyle? globalOf(DialogKind k) => global[k];

  KindStyle? seasonalOf(String? seasonId, DialogKind k) => seasonId == null ? null : seasonal[seasonId]?[k];

  DialogConfig withGlobal(DialogKind k, KindStyle? s) {
    final m = {...global};
    if (s == null || s.isEmpty) {
      m.remove(k);
    } else {
      m[k] = s;
    }
    return DialogConfig(followSeason: followSeason, global: m, seasonal: seasonal);
  }

  DialogConfig withSeasonal(String seasonId, DialogKind k, KindStyle? s) {
    final all = {for (final e in seasonal.entries) e.key: {...e.value}};
    final m = all[seasonId] ?? {};
    if (s == null || s.isEmpty) {
      m.remove(k);
    } else {
      m[k] = s;
    }
    if (m.isEmpty) {
      all.remove(seasonId);
    } else {
      all[seasonId] = m;
    }
    return DialogConfig(followSeason: followSeason, global: global, seasonal: all);
  }

  DialogConfig withFollow(bool v) => DialogConfig(followSeason: v, global: global, seasonal: seasonal);

  Map<String, Object?> toJson() => {
    'followSeason': followSeason,
    'global': {for (final e in global.entries) e.key.name: e.value.toJson()},
    'seasonal': {
      for (final s in seasonal.entries) s.key: {for (final e in s.value.entries) e.key.name: e.value.toJson()},
    },
  };

  static DialogKind? _kind(String n) {
    for (final k in DialogKind.values) {
      if (k.name == n) return k;
    }
    return null;
  }

  static Map<DialogKind, KindStyle> _kinds(Object? raw) {
    final out = <DialogKind, KindStyle>{};
    if (raw is Map) {
      raw.forEach((k, v) {
        final kind = _kind('$k');
        if (kind != null && v is Map) {
          final s = KindStyle.fromJson(v);
          if (!s.isEmpty) out[kind] = s;
        }
      });
    }
    return out;
  }

  factory DialogConfig.fromJson(Object? j) {
    if (j is! Map) return defaults;
    final seasonal = <String, Map<DialogKind, KindStyle>>{};
    final raw = j['seasonal'];
    if (raw is Map) {
      raw.forEach((id, v) {
        final m = _kinds(v);
        if (m.isNotEmpty) seasonal['$id'] = m;
      });
    }
    return DialogConfig(followSeason: j['followSeason'] is bool ? j['followSeason'] as bool : true, global: _kinds(j['global']), seasonal: seasonal);
  }
}
