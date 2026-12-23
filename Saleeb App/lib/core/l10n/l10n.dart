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

  /// Inline next/transition arrow with the correct visual direction.
  String get inlineArrow => isArabic ? '←' : '→';

  TextDirection get direction =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  String t(String key, [Map<String, Object?>? args]) {
    final primary = isArabic ? arStrings : enStrings;
    final secondary = isArabic ? enStrings : arStrings;
    var text = primary[key] ?? secondary[key] ?? key;
    if (args != null) {
      args.forEach((k, v) {
        final rendered = v is num
            ? number(v)
            : localizeDigits('$v', locale: locale);
        text = text.replaceAll('{$k}', rendered);
      });
    }
    return localizeDigits(text, locale: locale);
  }

  /// Locale-aware number: `1,250` / `١٬٢٥٠`.
  String number(num value) => localizeDigits(
    NumberFormat.decimalPattern(locale.toString()).format(value),
    locale: locale,
  );

  /// `Dec 12, 2026` / `١٢ ديسمبر ٢٠٢٦`.
  String date(DateTime d) => localizeDigits(
    DateFormat.yMMMd(locale.toString()).format(d),
    locale: locale,
  );

  /// `Friday, Dec 12` / `الجمعة ١٢ ديسمبر`.
  String dayMonth(DateTime d) => localizeDigits(
    DateFormat.MMMEd(locale.toString()).format(d),
    locale: locale,
  );

  String time(DateTime d) => localizeDigits(
    DateFormat.jm(locale.toString()).format(d),
    locale: locale,
  );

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
String localizedText(String ar, String en) => localizeDigits(
  !AppLocales.isArabic && en.trim().isNotEmpty ? en : ar,
);

/// Translation in an explicit [locale], independent of the active UI locale.
/// Use for values persisted per language (for example bilingual clone names).
String trFor(Locale locale, String key, [Map<String, Object?>? args]) =>
    AppLocalizations(locale).t(key, args);

/// Normalizes decimal digits in display text to the active locale's script.
/// Arabic uses Arabic-Indic digits; English uses Latin digits. Other text and
/// punctuation are preserved exactly.
String localizeDigits(String value, {Locale? locale}) {
  final arabic = (locale ?? AppLocales.current).languageCode == 'ar';
  final out = StringBuffer();
  for (final rune in value.runes) {
    final digit = switch (rune) {
      >= 0x0030 && <= 0x0039 => rune - 0x0030,
      >= 0x0660 && <= 0x0669 => rune - 0x0660,
      >= 0x06F0 && <= 0x06F9 => rune - 0x06F0,
      _ => null,
    };
    if (digit == null) {
      out.writeCharCode(rune);
    } else {
      out.writeCharCode((arabic ? 0x0660 : 0x0030) + digit);
    }
  }
  return out.toString();
}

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
