import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Which value a built-in row reads from the running app when the Admin has
/// not typed one.
enum AboutLive {
  none,
  flavor,
  webBase;

  static AboutLive parse(Object? v) => values.firstWhere((e) => e.name == v, orElse: () => none);
}

/// One row of "About the application". The built-in rows keep their
/// translation keys as the default text; the Admin's text, when typed, wins.
class AboutEntry {
  const AboutEntry({
    required this.id,
    this.titleKey = '',
    this.valueKey = '',
    this.live = AboutLive.none,
    this.titleAr = '',
    this.titleEn = '',
    this.valueAr = '',
    this.valueEn = '',
  });

  final String id;
  final String titleKey;
  final String valueKey;
  final AboutLive live;
  final String titleAr;
  final String titleEn;
  final String valueAr;
  final String valueEn;

  bool get builtIn => titleKey.isNotEmpty;

  /// The Admin's text for [ar], falling back to the other language.
  String title(bool ar) => _pick(ar, titleAr, titleEn);
  String value(bool ar) => _pick(ar, valueAr, valueEn);

  static String _pick(bool ar, String a, String e) {
    final first = (ar ? a : e).trim();
    return first.isNotEmpty ? first : (ar ? e : a).trim();
  }

  AboutEntry copyWith({String? titleAr, String? titleEn, String? valueAr, String? valueEn}) => AboutEntry(
    id: id,
    titleKey: titleKey,
    valueKey: valueKey,
    live: live,
    titleAr: titleAr ?? this.titleAr,
    titleEn: titleEn ?? this.titleEn,
    valueAr: valueAr ?? this.valueAr,
    valueEn: valueEn ?? this.valueEn,
  );

  factory AboutEntry.fromJson(Map<String, dynamic> j) => AboutEntry(
    id: '${j['id'] ?? ''}',
    titleKey: '${j['titleKey'] ?? ''}',
    valueKey: '${j['valueKey'] ?? ''}',
    live: AboutLive.parse(j['live']),
    titleAr: '${j['titleAr'] ?? ''}',
    titleEn: '${j['titleEn'] ?? ''}',
    valueAr: '${j['valueAr'] ?? ''}',
    valueEn: '${j['valueEn'] ?? ''}',
  );

  Map<String, dynamic> toJson() => {'id': id, 'titleKey': titleKey, 'valueKey': valueKey, 'live': live.name, 'titleAr': titleAr, 'titleEn': titleEn, 'valueAr': valueAr, 'valueEn': valueEn};
}

/// The rows the About page showed before this was configurable.
const defaultAboutEntries = <AboutEntry>[
  AboutEntry(id: 'flavor', titleKey: 'about.flavor', live: AboutLive.flavor),
  AboutEntry(id: 'webBase', titleKey: 'about.webBase', live: AboutLive.webBase),
  AboutEntry(id: 'bibleSource', titleKey: 'about.bibleSource', valueKey: 'about.bibleSourceBody'),
  AboutEntry(id: 'agpeyaSource', titleKey: 'about.agpeyaSource', valueKey: 'about.agpeyaSourceBody'),
  AboutEntry(id: 'mockNotice', titleKey: 'about.mockNotice', valueKey: 'about.mockNoticeBody'),
];

abstract final class AboutRules {
  static const maxRows = 30;
  static const maxText = 600;

  /// `null` when valid, otherwise a translation key.
  static String? validate(List<AboutEntry> rows) {
    if (rows.length > maxRows) return 'about.v.tooMany';
    final ids = <String>{};
    for (final r in rows) {
      if (r.id.isEmpty || !ids.add(r.id)) return 'about.v.id';
      if (!r.builtIn && r.title(true).isEmpty) return 'about.v.title';
      for (final t in [r.titleAr, r.titleEn, r.valueAr, r.valueEn]) {
        if (t.length > maxText) return 'about.v.long';
      }
    }
    return null;
  }
}

/// Reading is open to everybody; every write is Admin only and judged again
/// here (not only by the dashboard), so it holds for a future API too.
abstract class AboutInfoRepository {
  Future<List<AboutEntry>> entries();
  Future<Result<void>> save(AppUser actor, List<AboutEntry> rows);
  Future<Result<void>> restoreDefaults(AppUser actor);
}

Failure aboutDenied() => const UnauthorizedFailure();
