import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/result/result.dart';

class BibleBook extends Equatable {
  const BibleBook({
    required this.code,
    required this.nameAr,
    required this.nameEn,
    required this.chapters,
    required this.isOldTestament,
    required this.order,
  });

  final String code;
  final String nameAr;
  final String nameEn;
  final int chapters;
  final bool isOldTestament;
  final int order;

  String name(bool arabic) => arabic ? nameAr : nameEn;

  @override
  List<Object?> get props => [code];
}

class BibleChapter extends Equatable {
  const BibleChapter({required this.book, required this.chapter, required this.verses});

  final BibleBook book;
  final int chapter;
  final List<String> verses;

  @override
  List<Object?> get props => [book.code, chapter, verses.length];
}

class VerseRef extends Equatable {
  const VerseRef(this.bookCode, this.chapter, this.verse);

  final String bookCode;
  final int chapter;
  final int verse;

  @override
  List<Object?> get props => [bookCode, chapter, verse];
}

/// The adjacent chapter in canonical book order, including across book
/// boundaries. Returns `null` outside the supplied canon or for an invalid
/// current reference. The destination starts at verse 1; a reader may scroll
/// there after loading the chapter.
VerseRef? adjacentBibleChapter({
  required List<BibleBook> books,
  required String bookCode,
  required int chapter,
  required int delta,
}) {
  if (delta != -1 && delta != 1) return null;
  final ordered = [...books]..sort((a, b) => a.order.compareTo(b.order));
  var index = ordered.indexWhere((book) => book.code == bookCode);
  if (index < 0 || chapter < 1 || chapter > ordered[index].chapters) {
    return null;
  }

  var targetChapter = chapter + delta;
  if (targetChapter < 1) {
    index--;
    if (index < 0) return null;
    targetChapter = ordered[index].chapters;
  } else if (targetChapter > ordered[index].chapters) {
    index++;
    if (index >= ordered.length) return null;
    targetChapter = 1;
  }
  return VerseRef(ordered[index].code, targetChapter, 1);
}

class Bookmark extends Equatable {
  const Bookmark({required this.ref, required this.text, required this.createdAt});

  final VerseRef ref;
  final String text;
  final DateTime createdAt;

  @override
  List<Object?> get props => [ref];
}

class SearchHit extends Equatable {
  const SearchHit({required this.ref, required this.text});

  final VerseRef ref;
  final String text;

  @override
  List<Object?> get props => [ref];
}

class BibleHome extends Equatable {
  const BibleHome({required this.books, required this.available, required this.lastRead});

  final List<BibleBook> books;

  /// Codes of the books whose text is bundled (empty until imported).
  final Set<String> available;

  /// Where "continue reading" resumes (the last verse the reader stopped at).
  final VerseRef? lastRead;

  bool get hasText => available.isNotEmpty;

  @override
  List<Object?> get props => [available, lastRead];
}

/// Number of highlight colours a verse can have (the palette itself lives in
/// the presentation layer; only the index is stored).
const bibleHighlightColorCount = 5;

/// Search stops after this many verses; the UI tells the user the list is capped.
const maxBibleSearchHits = 200;

/// A verse the reader has coloured. [color] is an index `0..4`.
class VerseHighlight extends Equatable {
  const VerseHighlight(this.ref, this.color);

  final VerseRef ref;
  final int color;

  @override
  List<Object?> get props => [ref, color];
}

/// Reading appearance chosen by the user (persisted per user).
class ReadingPrefs extends Equatable {
  const ReadingPrefs({this.fontSize = defaultFontSize, this.dark = false});

  static const double defaultFontSize = 20;
  static const double minFontSize = 14;
  static const double maxFontSize = 36;
  static const double step = 2;

  final double fontSize;

  /// Dark reading theme. Applies to the Bible screens only, never to the app theme.
  final bool dark;

  bool get canIncrease => fontSize < maxFontSize;

  bool get canDecrease => fontSize > minFontSize;

  bool get isDefault => fontSize == defaultFontSize;

  ReadingPrefs increased() => ReadingPrefs(fontSize: (fontSize + step).clamp(minFontSize, maxFontSize), dark: dark);

  ReadingPrefs decreased() => ReadingPrefs(fontSize: (fontSize - step).clamp(minFontSize, maxFontSize), dark: dark);

  ReadingPrefs withFontReset() => ReadingPrefs(dark: dark);

  ReadingPrefs withDark({required bool value}) => ReadingPrefs(fontSize: fontSize, dark: value);

  @override
  List<Object?> get props => [fontSize, dark];
}

/// Verse numbers as a compact reference: `{1,2,3,5}` -> `1-3, 5`.
String verseRangeLabel(Iterable<int> verses) {
  final v = verses.toSet().toList()..sort();
  final parts = <String>[];
  var i = 0;
  while (i < v.length) {
    var j = i;
    while (j + 1 < v.length && v[j + 1] == v[j] + 1) {
      j++;
    }
    parts.add(j == i ? '${v[i]}' : '${v[i]}-${v[j]}');
    i = j + 1;
  }
  return parts.join(', ');
}

/// Text copied for a multi-verse selection: verses in chapter order (whatever
/// order they were tapped in), one per line with its number, then the reference.
/// Numbers outside the chapter are ignored.
String formatSelectedVerses({
  required String bookName,
  required int chapter,
  required List<String> verses,
  required Set<int> selected,
}) {
  final valid = selected.where((n) => n >= 1 && n <= verses.length).toList()..sort();
  if (valid.isEmpty) return '';
  final body = valid.map((n) => '$n. ${verses[n - 1]}').join('\n');
  return '$body\n— $bookName $chapter:${verseRangeLabel(valid)}';
}

abstract interface class BibleRepository {
  Future<Result<BibleHome>> home(String userId);

  Future<Result<BibleChapter>> chapter(String bookCode, int chapter);

  Future<Result<List<SearchHit>>> search(String query);

  Future<Result<List<Bookmark>>> bookmarks(String userId);

  Future<Result<bool>> isBookmarked(String userId, VerseRef ref);

  Future<Result<void>> toggleBookmark(String userId, VerseRef ref);

  /// Remembers the verse the user was reading ("continue reading" position).
  Future<Result<void>> saveVerse(String userId, VerseRef ref);

  /// Bookmarked verse numbers of one chapter (one storage read).
  Future<Result<Set<int>>> bookmarkedVerses(String userId, String bookCode, int chapter);

  /// `verse -> colour index` of the highlighted verses of one chapter.
  Future<Result<Map<int, int>>> highlights(String userId, String bookCode, int chapter);

  /// Sets (or, with a `null` [color], removes) the highlight of a verse.
  Future<Result<void>> setHighlight(String userId, VerseRef ref, int? color);

  Future<ReadingPrefs> readingPrefs(String userId);

  Future<void> saveReadingPrefs(String userId, ReadingPrefs prefs);
}

final _arabicDiacritics = RegExp('[ً-ٰٟۖ-ۭـ]');
final _arabicAlef = RegExp('[آأإٱ]');

/// Removes diacritics and unifies letter variants so Arabic search is
/// forgiving (`الرَّبُّ` matches `الرب`, `ٱللهُ` matches `الله`).
String normalizeArabic(String input) {
  return input
      .replaceAll(_arabicDiacritics, '')
      .replaceAll(_arabicAlef, 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .toLowerCase();
}

/// Converts Arabic-Indic and Persian digits to ASCII so `يوحنا ٣:١٦` parses.
String asciiDigits(String input) {
  final b = StringBuffer();
  for (final r in input.runes) {
    if (r >= 0x0660 && r <= 0x0669) {
      b.writeCharCode(r - 0x0660 + 0x30);
    } else if (r >= 0x06F0 && r <= 0x06F9) {
      b.writeCharCode(r - 0x06F0 + 0x30);
    } else {
      b.writeCharCode(r);
    }
  }
  return b.toString();
}

final _refPattern = RegExp(r'^(.*?)[\s:.,؛-]*(\d{1,3})(?:\s*[:.,\s-]\s*(\d{1,3}))?\s*$');

/// Recognises a verse reference in a search box: `يوحنا 3:16`, `يوحنا ٣ ١٦`,
/// `تكوين 1`, `John 3:16`, `1 Corinthians 13`, `1CO 13:4`. Returns `null` when the text is not a
/// reference to a known book/chapter. A chapter-only reference gets verse 1.
///
/// Book matching is exact on the normalised Arabic/English name or the USFM
/// code; no fuzzy guessing, so ordinary words are never mistaken for a book.
VerseRef? parseVerseReference(String query, List<BibleBook> books) {
  final m = _refPattern.firstMatch(asciiDigits(query.trim()));
  if (m == null) return null;
  final name = m.group(1)!.trim();
  if (name.isEmpty) return null;
  final chapter = int.parse(m.group(2)!);
  final verse = m.group(3) == null ? 1 : int.parse(m.group(3)!);
  String key(String s) => normalizeArabic(s).replaceAll(RegExp(r'^(سفر|رساله|انجيل)\s+'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
  final wanted = key(name);
  for (final b in books) {
    final names = {key(b.nameAr), b.nameEn.toLowerCase(), b.code.toLowerCase()};
    if (names.contains(wanted) || names.contains(wanted.replaceAll('.', ''))) {
      if (chapter < 1 || chapter > b.chapters || verse < 1) return null;
      return VerseRef(b.code, chapter, verse);
    }
  }
  return null;
}
