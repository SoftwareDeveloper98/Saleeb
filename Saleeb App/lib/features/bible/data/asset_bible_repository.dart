import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/features/bible/domain/bible_domain.dart';

/// Reads the Bible from `assets/content/bible/<CODE>.json` (see the README in
/// that folder: the files come from the public-domain Van Dyck USFM package
/// through `tool/usfm_to_json.dart`). No verse is ever hard-coded here.
///
/// Book metadata comes from `assets/content/bible/bible_canon.json`.
/// Bookmarks, highlights, reading preferences and the "continue reading" position are stored per user in [LocalStorage].
class AssetBibleRepository implements BibleRepository {
  AssetBibleRepository(this._storage, {AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final LocalStorage _storage;
  final AssetBundle _bundle;

  static const contentDir = 'assets/content/bible';
  static const canonAsset = '$contentDir/bible_canon.json';

  List<BibleBook>? _canon;
  Set<String>? _available;
  final Map<String, List<List<String>>> _cache = {};

  Future<List<BibleBook>> _books() async {
    if (_canon != null) return _canon!;
    final raw = jsonDecode(await _bundle.loadString(canonAsset)) as List<dynamic>;
    return _canon = [
      for (final b in raw.cast<Map<String, dynamic>>())
        BibleBook(
          code: b['code'] as String,
          nameAr: b['nameAr'] as String,
          nameEn: b['nameEn'] as String,
          chapters: b['chapters'] as int,
          isOldTestament: b['testament'] == 'OT',
          order: b['order'] as int,
        ),
    ];
  }

  Future<Set<String>> _availableBooks() async {
    if (_available != null) return _available!;
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
      return _available = {
        for (final a in manifest.listAssets())
          if (a.startsWith('$contentDir/') &&
              a.endsWith('.json') &&
              a != canonAsset)
            a.substring(contentDir.length + 1, a.length - 5),
      };
    } on Object {
      return _available = <String>{};
    }
  }

  /// Books kept in memory after being read (reading is chapter-by-chapter, so
  /// only the few books the user actually opens stay cached).
  static const _maxCachedBooks = 4;

  /// Parsing already in flight, so two screens asking for the same book share one request.
  final Map<String, Future<List<List<String>>?>> _inFlight = {};

  Future<List<List<String>>?> _load(String code, {bool keep = true}) {
    final cached = _cache[code];
    if (cached != null) return Future.value(cached);
    return _inFlight[code] ??= _read(code, keep: keep).whenComplete(() {
      _inFlight.remove(code); // block body: returning the removed future would make it wait on itself
    });
  }

  Future<List<List<String>>?> _read(String code, {required bool keep}) async {
    if (!(await _availableBooks()).contains(code)) return null;
    final data = jsonDecode(await _bundle.loadString('$contentDir/$code.json')) as Map<String, dynamic>;
    final chapters = [
      for (final ch in data['chapters'] as List<dynamic>) [for (final v in ch as List<dynamic>) v as String],
    ];
    if (keep) {
      if (_cache.length >= _maxCachedBooks) _cache.remove(_cache.keys.first);
      _cache[code] = chapters;
    }
    return chapters;
  }

  String _bmKey(String u) => 'bible_bm_$u';

  String _progKey(String u) => 'bible_prog_$u';

  @override
  Future<Result<BibleHome>> home(String userId) async {
    try {
      final prog = (_storage.readJson(_progKey(userId)) as Map<String, dynamic>?) ?? {};
      final last = prog['last'] as Map<String, dynamic>?;
      return Result.ok(
        BibleHome(
          books: await _books(),
          available: await _availableBooks(),
          lastRead: last == null ? null : VerseRef(last['b'] as String, last['c'] as int, (last['v'] as int?) ?? 1),
        ),
      );
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  @override
  Future<Result<BibleChapter>> chapter(String bookCode, int chapter) async {
    try {
      final book = (await _books()).where((b) => b.code == bookCode).firstOrNull;
      if (book == null || chapter < 1 || chapter > book.chapters) {
        return const Result.err(NotFoundFailure('chapter'));
      }
      final data = await _load(bookCode);
      if (data == null) return const Result.err(ContentMissingFailure('bible'));
      if (chapter > data.length) return const Result.err(NotFoundFailure('chapter'));
      return Result.ok(BibleChapter(book: book, chapter: chapter, verses: data[chapter - 1]));
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  @override
  Future<Result<List<SearchHit>>> search(String query) async {
    final trimmed = query.trim();
    try {
      final available = await _availableBooks();
      if (available.isEmpty) return const Result.err(ContentMissingFailure('bible'));
      final books = await _books();

      // 1) "يوحنا 3:16" style references jump straight to the verse.
      final ref = parseVerseReference(trimmed, books);
      if (ref != null && available.contains(ref.bookCode)) {
        final data = await _load(ref.bookCode);
        if (data != null && ref.chapter <= data.length && ref.verse <= data[ref.chapter - 1].length) {
          return Result.ok([SearchHit(ref: ref, text: data[ref.chapter - 1][ref.verse - 1])]);
        }
        return const Result.err(NotFoundFailure('verse'));
      }

      // 2) Word / phrase search over the bundled text.
      final q = normalizeArabic(asciiDigits(trimmed)).replaceAll(RegExp(r'\s+'), ' ');
      if (q.length < 2) return const Result.ok([]);
      final hits = <SearchHit>[];
      for (final book in books) {
        if (!available.contains(book.code)) continue;
        final chapters = await _load(book.code, keep: false);
        if (chapters == null) continue;
        for (var c = 0; c < chapters.length; c++) {
          for (var v = 0; v < chapters[c].length; v++) {
            if (normalizeArabic(chapters[c][v]).contains(q)) {
              hits.add(SearchHit(ref: VerseRef(book.code, c + 1, v + 1), text: chapters[c][v]));
              if (hits.length >= maxBibleSearchHits) return Result.ok(hits);
            }
          }
        }
      }
      return Result.ok(hits);
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  List<Map<String, dynamic>> _readBm(String u) =>
      [...((_storage.readJson(_bmKey(u)) as List<dynamic>?) ?? const []).cast<Map<String, dynamic>>()];

  @override
  Future<Result<List<Bookmark>>> bookmarks(String userId) async {
    try {
      final out = <Bookmark>[];
      for (final b in _readBm(userId)) {
        final ref = VerseRef(b['b'] as String, b['c'] as int, b['v'] as int);
        final data = await _load(ref.bookCode);
        final text = (data != null && ref.chapter <= data.length && ref.verse <= data[ref.chapter - 1].length)
            ? data[ref.chapter - 1][ref.verse - 1]
            : '';
        out.add(Bookmark(ref: ref, text: text, createdAt: DateTime.parse(b['t'] as String)));
      }
      return Result.ok(out.reversed.toList());
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  @override
  Future<Result<bool>> isBookmarked(String userId, VerseRef ref) async => Result.ok(
    _readBm(userId).any((b) => b['b'] == ref.bookCode && b['c'] == ref.chapter && b['v'] == ref.verse),
  );

  @override
  Future<Result<void>> toggleBookmark(String userId, VerseRef ref) async {
    final list = _readBm(userId);
    final before = list.length;
    list.removeWhere((b) => b['b'] == ref.bookCode && b['c'] == ref.chapter && b['v'] == ref.verse);
    if (list.length == before) {
      list.add({'b': ref.bookCode, 'c': ref.chapter, 'v': ref.verse, 't': DateTime.now().toIso8601String()});
    }
    await _storage.writeJson(_bmKey(userId), list);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> saveVerse(String userId, VerseRef ref) async {
    try {
      // Only the resume position is kept; chapters-read tracking no longer exists.
      await _storage.writeJson(_progKey(userId), {
        'last': {'b': ref.bookCode, 'c': ref.chapter, 'v': ref.verse},
      });
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  @override
  Future<Result<Set<int>>> bookmarkedVerses(String userId, String bookCode, int chapter) async => Result.ok({
    for (final b in _readBm(userId))
      if (b['b'] == bookCode && b['c'] == chapter) b['v'] as int,
  });

  String _hlKey(String u) => 'bible_hl_$u';

  String _hlId(VerseRef r) => '${r.bookCode}:${r.chapter}:${r.verse}';

  Map<String, dynamic> _readHl(String u) =>
      Map<String, dynamic>.from((_storage.readJson(_hlKey(u)) as Map<String, dynamic>?) ?? {});

  @override
  Future<Result<Map<int, int>>> highlights(String userId, String bookCode, int chapter) async {
    final prefix = '$bookCode:$chapter:';
    return Result.ok({
      for (final e in _readHl(userId).entries)
        if (e.key.startsWith(prefix)) int.parse(e.key.substring(prefix.length)): e.value as int,
    });
  }

  @override
  Future<Result<void>> setHighlight(String userId, VerseRef ref, int? color) async {
    if (color != null && (color < 0 || color >= bibleHighlightColorCount)) {
      return const Result.err(NotFoundFailure('color'));
    }
    try {
      final all = _readHl(userId);
      if (color == null) {
        all.remove(_hlId(ref));
      } else {
        all[_hlId(ref)] = color;
      }
      await _storage.writeJson(_hlKey(userId), all);
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }

  String _prefsKey(String u) => 'bible_prefs_$u';

  @override
  Future<ReadingPrefs> readingPrefs(String userId) async {
    final m = _storage.readJson(_prefsKey(userId));
    if (m is! Map<String, dynamic>) return const ReadingPrefs();
    final size = (m['fontSize'] as num?)?.toDouble() ?? ReadingPrefs.defaultFontSize;
    return ReadingPrefs(
      fontSize: size.clamp(ReadingPrefs.minFontSize, ReadingPrefs.maxFontSize),
      dark: m['dark'] == true,
    );
  }

  @override
  Future<void> saveReadingPrefs(String userId, ReadingPrefs prefs) =>
      _storage.writeJson(_prefsKey(userId), {'fontSize': prefs.fontSize, 'dark': prefs.dark});
}
