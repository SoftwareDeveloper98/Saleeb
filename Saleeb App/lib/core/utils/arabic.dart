import 'package:saleeb_app/core/l10n/l10n.dart';

/// Locale-aware digits and date/time helpers.
///
/// Arabic shows Arabic-Indic digits (the references show ٢٥٠, ٦ مساءً); English
/// keeps Latin digits and English names.
const _arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

/// `250` -> `٢٥٠` in Arabic; `250` stays `250` in English.
String ar(Object? value) {
  final text = '$value';
  if (!AppLocales.isArabic) return text;
  final out = StringBuffer();
  for (final unit in text.runes) {
    final ch = String.fromCharCode(unit);
    final digit = int.tryParse(ch);
    out.write(digit == null ? ch : _arabicDigits[digit]);
  }
  return out.toString();
}

/// Converts Arabic-Indic/Persian digits to ASCII (`٢٥` -> `25`), for inputs.
String toAsciiDigits(String value) {
  final out = StringBuffer();
  for (final unit in value.runes) {
    final ch = String.fromCharCode(unit);
    const arabicStart = 0x0660;
    const persianStart = 0x06F0;
    if (unit >= arabicStart && unit <= arabicStart + 9) {
      out.write(unit - arabicStart);
    } else if (unit >= persianStart && unit <= persianStart + 9) {
      out.write(unit - persianStart);
    } else {
      out.write(ch);
    }
  }
  return out.toString();
}

const _weekdaysAr = {
  DateTime.monday: 'الإثنين',
  DateTime.tuesday: 'الثلاثاء',
  DateTime.wednesday: 'الأربعاء',
  DateTime.thursday: 'الخميس',
  DateTime.friday: 'الجمعة',
  DateTime.saturday: 'السبت',
  DateTime.sunday: 'الأحد',
};

const _weekdaysEn = {
  DateTime.monday: 'Monday',
  DateTime.tuesday: 'Tuesday',
  DateTime.wednesday: 'Wednesday',
  DateTime.thursday: 'Thursday',
  DateTime.friday: 'Friday',
  DateTime.saturday: 'Saturday',
  DateTime.sunday: 'Sunday',
};

const _monthsAr = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

const _monthsEn = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

extension ArabicDate on DateTime {
  String get weekdayName => AppLocales.isArabic
      ? (_weekdaysAr[weekday] ?? '')
      : (_weekdaysEn[weekday] ?? '');

  /// `الجمعة ٤ ديسمبر` / `Friday, December 4`
  String get arabicDayMonth => AppLocales.isArabic
      ? '$weekdayName ${ar(day)} ${_monthsAr[month - 1]}'
      : '$weekdayName, ${_monthsEn[month - 1]} $day';

  /// `٤ ديسمبر ٢٠٢٦` / `December 4, 2026`
  String get arabicFullDate => AppLocales.isArabic
      ? '${ar(day)} ${_monthsAr[month - 1]} ${ar(year)}'
      : '${_monthsEn[month - 1]} $day, $year';

  /// `٦:٠٠ مساءً` / `6:00 PM`
  String get arabicTime {
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    final minute2 = minute.toString().padLeft(2, '0');
    if (!AppLocales.isArabic) {
      return '$hour12:$minute2 ${hour < 12 ? 'AM' : 'PM'}';
    }
    final suffix = hour < 12 ? 'صباحاً' : 'مساءً';
    return '${ar(hour12)}:${ar(minute2)} $suffix';
  }

  /// Short, friendly label (Egyptian dialect, like the references).
  String toRelativeLabel({DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(this);
    final arabic = AppLocales.isArabic;
    if (diff.inMinutes < 1) return arabic ? 'دلوقتي' : 'Just now';
    if (diff.inMinutes < 60) {
      return arabic
          ? 'من ${ar(diff.inMinutes)} دقيقة'
          : '${diff.inMinutes} min ago';
    }
    if (diff.inHours < 2) return arabic ? 'من ساعة' : '1 hour ago';
    if (diff.inHours == 2) return arabic ? 'من ساعتين' : '2 hours ago';
    if (diff.inHours < 24) {
      return arabic
          ? 'من ${ar(diff.inHours)} ساعات'
          : '${diff.inHours} hours ago';
    }
    if (diff.inDays == 1) return arabic ? 'امبارح' : 'Yesterday';
    if (diff.inDays < 30) {
      return arabic ? 'من ${ar(diff.inDays)} يوم' : '${diff.inDays} days ago';
    }
    return arabicFullDate;
  }
}

/// The next occurrence of [weekday] at [hour]:[minute], today included while
/// the meeting has not started yet.
DateTime nextWeekdayAt(
  DateTime from, {
  required int weekday,
  required int hour,
  required int minute,
}) {
  var candidate = DateTime(from.year, from.month, from.day, hour, minute);
  while (candidate.weekday != weekday || candidate.isBefore(from)) {
    candidate = candidate.add(const Duration(days: 1));
  }
  return candidate;
}
