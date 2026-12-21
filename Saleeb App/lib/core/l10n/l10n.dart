import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:saleeb_app/core/l10n/translations_ar.dart';
import 'package:saleeb_app/core/l10n/translations_en.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';

/// Supported UI languages. Arabic is the default.
abstract final class AppLocales {
  static const ar = Locale('ar');
  static const en = Locale('en');
  static const supported = [ar, en];

  /// Read by non-widget code (digit formatting, `ar()`), kept in sync by
  /// [LocaleCubit].
  static Locale current = ar;

  static bool get isArabic => current.languageCode == 'ar';
}

/// Centralized translations. Keys look like `feature.thing`.
///
/// Missing keys fall back to the other language, then to the key itself, so a
/// forgotten translation is visible but never crashes.
class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations) ??
      const AppLocalizations(AppLocales.ar);

  bool get isArabic => locale.languageCode == 'ar';

  TextDirection get direction =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  String t(String key, [Map<String, Object?>? args]) {
    final primary = isArabic ? arStrings : enStrings;
    final secondary = isArabic ? enStrings : arStrings;
    var text = primary[key] ?? secondary[key] ?? key;
    if (args != null) {
      args.forEach((k, v) => text = text.replaceAll('{$k}', '$v'));
    }
    return text;
  }

  /// Locale-aware integer: `1,250` / `١٬٢٥٠`.
  String number(num value) => NumberFormat.decimalPattern(locale.toString())
      .format(value);

  /// `Dec 12, 2026` / `١٢ ديسمبر ٢٠٢٦`.
  String date(DateTime d) => DateFormat.yMMMd(locale.toString()).format(d);

  /// `Friday, Dec 12` / `الجمعة ١٢ ديسمبر`.
  String dayMonth(DateTime d) => DateFormat.MMMEd(locale.toString()).format(d);

  String time(DateTime d) => DateFormat.jm(locale.toString()).format(d);

  String dateTime(DateTime d) => '${date(d)} · ${time(d)}';

  /// "now", "5 min ago", ... in the current language.
  String relative(DateTime d, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(d);
    if (diff.inMinutes < 1) return t('time.now');
    if (diff.inMinutes < 60) {
      return t('time.minutesAgo', {'n': number(diff.inMinutes)});
    }
    if (diff.inHours < 24) {
      return t('time.hoursAgo', {'n': number(diff.inHours)});
    }
    if (diff.inDays < 7) {
      return t('time.daysAgo', {'n': number(diff.inDays)});
    }
    return date(d);
  }
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'ar' || locale.languageCode == 'en';

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  String t(String key, [Map<String, Object?>? args]) => l10n.t(key, args);

  bool get isArabic => l10n.isArabic;
}

/// Translation for non-widget code (domain labels, cubits) using the active
/// locale kept in [AppLocales.current].
String tr(String key, [Map<String, Object?>? args]) =>
    AppLocalizations(AppLocales.current).t(key, args);

/// Picks [en] for English when it has content, otherwise falls back to [ar].
String localizedText(String ar, String en) =>
    !AppLocales.isArabic && en.trim().isNotEmpty ? en : ar;

/// Holds the selected language and persists it.
class LocaleCubit extends Cubit<Locale> {
  LocaleCubit(this._storage) : super(_initial(_storage)) {
    AppLocales.current = state;
  }

  final LocalStorage _storage;

  static const _key = 'app_locale';

  static Locale _initial(LocalStorage s) {
    final saved = s.readJson(_key);
    return saved == 'en' ? AppLocales.en : AppLocales.ar;
  }

  Future<void> setLocale(Locale locale) async {
    AppLocales.current = locale;
    emit(locale);
    await _storage.writeJson(_key, locale.languageCode);
  }

  Future<void> toggle() =>
      setLocale(state.languageCode == 'ar' ? AppLocales.en : AppLocales.ar);
}
