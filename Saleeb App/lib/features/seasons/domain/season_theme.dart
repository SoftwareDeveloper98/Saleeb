import 'dart:math' as math;

/// Visual identity of a season (colours, decorations, effects). Pure Dart.
///
/// Themes are *looks*; words live in `SeasonContent`. A season definition
/// points at a theme by id, so the same look can serve several occasions.

int? parseHex(Object? v) {
  if (v is! String) return null;
  var h = v.trim().replaceFirst('#', '');
  if (h.length == 6) h = 'FF$h';
  if (h.length != 8) return null;
  return int.tryParse(h, radix: 16);
}

String toHex(int argb) => '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// WCAG relative luminance / contrast ratio of two ARGB ints.
double _lum(int c) {
  double f(int x) {
    final s = x / 255;
    return s <= 0.03928 ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * f((c >> 16) & 0xFF) + 0.7152 * f((c >> 8) & 0xFF) + 0.0722 * f(c & 0xFF);
}

double contrastRatio(int a, int b) {
  final la = _lum(a);
  final lb = _lum(b);
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// The 20 colour slots every theme defines (same names as `SeasonPalette`).
const paletteKeys = [
  'primary', 'primaryLight', 'primaryDark', 'accent', 'accentLight', 'accentSoft', 'background', 'surface', 'tint',
  'card', 'lavender', 'textDark', 'textMuted', 'screenTop', 'screenMid', 'screenBottom', 'cardTop', 'cardBottom',
  'accentGradTop', 'accentGradBottom',
];

class ThemeEffect {
  const ThemeEffect({required this.type, this.intensity = 0.5, this.speed = 1.0, this.color});

  /// none | snow | lights | sparkles | petals | dust
  final String type;

  /// 0..1 — how many particles / how bright.
  final double intensity;
  final double speed;
  final int? color;

  factory ThemeEffect.fromJson(Map<String, dynamic> j) => ThemeEffect(
    type: j['type'] as String? ?? 'none',
    intensity: ((j['intensity'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0),
    speed: ((j['speed'] as num?)?.toDouble() ?? 1.0).clamp(0.2, 3.0),
    color: parseHex(j['color']),
  );

  Map<String, dynamic> toJson() => {
    'type': type,
    'intensity': intensity,
    'speed': speed,
    if (color != null) 'color': toHex(color!),
  };

  ThemeEffect copyWith({String? type, double? intensity, double? speed, int? color}) => ThemeEffect(
    type: type ?? this.type,
    intensity: intensity ?? this.intensity,
    speed: speed ?? this.speed,
    color: color ?? this.color,
  );
}

class ThemeDecoration {
  const ThemeDecoration({
    required this.kind,
    required this.value,
    this.alignment = 'topEnd',
    this.size = 56,
    this.opacity = 0.12,
    this.color,
  });

  /// icon (a built-in glyph name) | cross (drawn) | image (asset / picked file)
  final String kind;
  final String value;

  /// topStart | topEnd | bottomStart | bottomEnd | center
  final String alignment;
  final double size;
  final double opacity;
  final int? color;

  factory ThemeDecoration.fromJson(Map<String, dynamic> j) => ThemeDecoration(
    kind: j['kind'] as String? ?? 'icon',
    value: j['value'] as String? ?? '',
    alignment: j['alignment'] as String? ?? 'topEnd',
    size: ((j['size'] as num?)?.toDouble() ?? 56).clamp(16.0, 200.0),
    opacity: ((j['opacity'] as num?)?.toDouble() ?? 0.12).clamp(0.02, 0.5),
    color: parseHex(j['color']),
  );

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'value': value,
    'alignment': alignment,
    'size': size,
    'opacity': opacity,
    if (color != null) 'color': toHex(color!),
  };
}

class SeasonTheme {
  const SeasonTheme({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr = '',
    this.descriptionEn = '',
    this.enabled = true,
    this.builtIn = true,
    required this.palette,
    this.headingWeight = 800,
    this.fontScale = 1.0,
    this.backgroundImage,
    this.bannerImage,
    this.decorations = const [],
    this.effects = const [],
    this.platformAssets = const {},
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final String descriptionEn;
  final bool enabled;
  final bool builtIn;

  /// slot name → ARGB. Missing slots fall back to the classic palette.
  final Map<String, int> palette;

  /// Typography configuration (the font family itself stays Cairo).
  final int headingWeight;
  final double fontScale;
  final String? backgroundImage;
  final String? bannerImage;
  final List<ThemeDecoration> decorations;
  final List<ThemeEffect> effects;

  /// Platform-specific assets: androidIcon, iosIcon, webIcon, splashImage.
  final Map<String, String?> platformAssets;

  factory SeasonTheme.fromJson(Map<String, dynamic> j) {
    final pal = <String, int>{};
    (j['palette'] as Map? ?? const {}).forEach((k, v) {
      final c = parseHex(v);
      if (c != null && paletteKeys.contains('$k')) pal['$k'] = c;
    });
    final typo = Map<String, dynamic>.from(j['typography'] as Map? ?? const {});
    return SeasonTheme(
      id: j['id'] as String,
      nameAr: j['nameAr'] as String? ?? j['id'] as String,
      nameEn: j['nameEn'] as String? ?? j['id'] as String,
      descriptionAr: j['descriptionAr'] as String? ?? '',
      descriptionEn: j['descriptionEn'] as String? ?? '',
      enabled: j['enabled'] as bool? ?? true,
      builtIn: j['builtIn'] as bool? ?? true,
      palette: pal,
      headingWeight: ((typo['headingWeight'] as num?)?.toInt() ?? 800).clamp(500, 900),
      fontScale: ((typo['fontScale'] as num?)?.toDouble() ?? 1.0).clamp(0.9, 1.2),
      backgroundImage: j['backgroundImage'] as String?,
      bannerImage: j['bannerImage'] as String?,
      decorations: [
        for (final d in (j['decorations'] as List? ?? const [])) ThemeDecoration.fromJson(Map<String, dynamic>.from(d as Map)),
      ],
      effects: [
        for (final e in (j['effects'] as List? ?? const [])) ThemeEffect.fromJson(Map<String, dynamic>.from(e as Map)),
      ],
      platformAssets: {
        for (final e in (j['platformAssets'] as Map? ?? const {}).entries) '${e.key}': e.value as String?,
      },
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'descriptionAr': descriptionAr,
    'descriptionEn': descriptionEn,
    'enabled': enabled,
    'builtIn': builtIn,
    'palette': {for (final e in palette.entries) e.key: toHex(e.value)},
    'typography': {'headingWeight': headingWeight, 'fontScale': fontScale},
    'backgroundImage': backgroundImage,
    'bannerImage': bannerImage,
    'decorations': [for (final d in decorations) d.toJson()],
    'effects': [for (final e in effects) e.toJson()],
    'platformAssets': platformAssets,
  };

  SeasonTheme copyWith({
    String? nameAr,
    String? nameEn,
    String? descriptionAr,
    String? descriptionEn,
    bool? enabled,
    Map<String, int>? palette,
    int? headingWeight,
    double? fontScale,
    String? backgroundImage,
    bool clearBackground = false,
    String? bannerImage,
    bool clearBanner = false,
    List<ThemeDecoration>? decorations,
    List<ThemeEffect>? effects,
    Map<String, String?>? platformAssets,
  }) => SeasonTheme(
    id: id,
    nameAr: nameAr ?? this.nameAr,
    nameEn: nameEn ?? this.nameEn,
    descriptionAr: descriptionAr ?? this.descriptionAr,
    descriptionEn: descriptionEn ?? this.descriptionEn,
    enabled: enabled ?? this.enabled,
    builtIn: builtIn,
    palette: palette ?? this.palette,
    headingWeight: headingWeight ?? this.headingWeight,
    fontScale: fontScale ?? this.fontScale,
    backgroundImage: clearBackground ? null : (backgroundImage ?? this.backgroundImage),
    bannerImage: clearBanner ? null : (bannerImage ?? this.bannerImage),
    decorations: decorations ?? this.decorations,
    effects: effects ?? this.effects,
    platformAssets: platformAssets ?? this.platformAssets,
  );

  /// Human-readable contrast problems (admin editor warns, never blocks).
  List<String> contrastWarnings() {
    int c(String k, int fallback) => palette[k] ?? fallback;
    final bg = c('background', 0xFFF5F0EA);
    final card = c('card', 0xFFFFF6EC);
    final text = c('textDark', 0xFF3B0D3A);
    final muted = c('textMuted', 0xFF8A6A87);
    final primary = c('primary', 0xFF7A1650);
    final out = <String>[];
    if (contrastRatio(text, bg) < 4.5) out.add('textDark/background');
    if (contrastRatio(text, card) < 4.5) out.add('textDark/card');
    if (contrastRatio(0xFFFFFFFF, primary) < 4.5) out.add('white/primary');
    if (contrastRatio(muted, bg) < 3.0) out.add('textMuted/background');
    return out;
  }
}
