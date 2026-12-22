import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/features/bible/data/asset_bible_repository.dart';
import 'package:saleeb_app/features/bible/domain/bible_domain.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A tiny in-memory bundle with SYNTHETIC verses (not scripture) so the
/// repository logic can be tested without bundling any real text.
class _Bundle extends CachingAssetBundle {
  _Bundle(this.files);

  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage({for (final k in files.keys) k: <Object>[]})!;
    }
    final s = files[key];
    if (s == null) throw FlutterError('missing $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(s)));
  }
}

void main() {
  test('normalizeArabic ignores diacritics and letter variants', () {
    expect(normalizeArabic('الرَّبُّ'), normalizeArabic('الرب'));
    expect(normalizeArabic('أحب'), normalizeArabic('احب'));
  });

  test('adjacent chapter navigation crosses book boundaries in canon order', () {
    const books = [
      BibleBook(code: 'GEN', nameAr: 'التكوين', nameEn: 'Genesis', chapters: 2, isOldTestament: true, order: 1),
      BibleBook(code: 'EXO', nameAr: 'الخروج', nameEn: 'Exodus', chapters: 3, isOldTestament: true, order: 2),
    ];
    expect(
      adjacentBibleChapter(books: books, bookCode: 'GEN', chapter: 2, delta: 1),
      const VerseRef('EXO', 1, 1),
    );
    expect(
      adjacentBibleChapter(books: books, bookCode: 'EXO', chapter: 1, delta: -1),
      const VerseRef('GEN', 2, 1),
    );
    expect(adjacentBibleChapter(books: books, bookCode: 'GEN', chapter: 1, delta: -1), isNull);
    expect(adjacentBibleChapter(books: books, bookCode: 'EXO', chapter: 3, delta: 1), isNull);
    expect(adjacentBibleChapter(books: books, bookCode: 'GEN', chapter: 1, delta: 2), isNull);
  });

  test('missing book text reports ContentMissingFailure, never invents text', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final repo = AssetBibleRepository(
      LocalStorage(await SharedPreferences.getInstance()),
      bundle: _Bundle({
        'assets/content/bible/bible_canon.json': jsonEncode([
          {'code': 'TST', 'nameAr': 'تجريبي', 'nameEn': 'Test', 'chapters': 1, 'testament': 'OT', 'order': 1},
        ]),
      }),
    );
    final r = await repo.chapter('TST', 1);
    expect(r.failureOrNull, isA<ContentMissingFailure>());
    final home = (await repo.home('u')).valueOrNull!;
    expect(home.hasText, isFalse);
  });

  group('with synthetic data', () {
    late AssetBibleRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      repo = AssetBibleRepository(
        LocalStorage(await SharedPreferences.getInstance()),
        bundle: _Bundle({
          'assets/content/bible/bible_canon.json': jsonEncode([
            {'code': 'TST', 'nameAr': 'تجريبي', 'nameEn': 'Test', 'chapters': 2, 'testament': 'OT', 'order': 1},
            {'code': '1CO', 'nameAr': 'كورنثوس الأولى', 'nameEn': '1 Corinthians', 'chapters': 1, 'testament': 'NT', 'order': 2},
          ]),
          'assets/content/bible/TST.json': jsonEncode({
            'chapters': [
              ['كلمة ٱللهُ أولى', 'ثانية نص', 'ثالثة'],
              ['فصل ثان'],
            ],
          }),
          'assets/content/bible/1CO.json': jsonEncode({
            'chapters': [
              ['اولى', 'ثانية'],
            ],
          }),
        }),
      );
    });

    test('normalizeArabic maps alef wasla so search for الله matches ٱللهُ', () {
      expect(normalizeArabic('ٱللهُ'), normalizeArabic('الله'));
    });

    test('parseVerseReference understands Arabic, English, digits and code', () {
      const books = [
        BibleBook(code: 'TST', nameAr: 'تجريبي', nameEn: 'Test', chapters: 2, isOldTestament: true, order: 1),
        BibleBook(code: '1CO', nameAr: 'كورنثوس الأولى', nameEn: '1 Corinthians', chapters: 13, isOldTestament: false, order: 2),
      ];
      expect(parseVerseReference('تجريبي 2:1', books), const VerseRef('TST', 2, 1));
      expect(parseVerseReference('تجريبي ٢:١', books), const VerseRef('TST', 2, 1));
      expect(parseVerseReference('test 1 3', books), const VerseRef('TST', 1, 3));
      expect(parseVerseReference('1 Corinthians 13:4', books), const VerseRef('1CO', 13, 4));
      expect(parseVerseReference('1CO 13', books), const VerseRef('1CO', 13, 1));
      expect(parseVerseReference('تجريبي 9:1', books), isNull, reason: 'chapter out of range');
      expect(parseVerseReference('كلمة عادية', books), isNull);
    });

    test('word search finds diacritic variants; reference search jumps to the verse', () async {
      final words = (await repo.search('الله')).valueOrNull!;
      expect(words.single.ref, const VerseRef('TST', 1, 1));
      final ref = (await repo.search('تجريبي 1:2')).valueOrNull!;
      expect(ref.single.text, 'ثانية نص');
      expect((await repo.search('تجريبي 1:9')).failureOrNull, isNotNull);
      expect((await repo.search('ا')).valueOrNull, isEmpty);
    });

    test('highlights persist, can be changed and removed, and reject bad colours', () async {
      const ref = VerseRef('TST', 1, 2);
      await repo.setHighlight('u', ref, 3);
      expect((await repo.highlights('u', 'TST', 1)).valueOrNull, {2: 3});
      expect((await repo.highlights('u', 'TST', 2)).valueOrNull, isEmpty);
      await repo.setHighlight('u', ref, 1);
      expect((await repo.highlights('u', 'TST', 1)).valueOrNull, {2: 1});
      expect((await repo.setHighlight('u', ref, 99)).failureOrNull, isNotNull);
      await repo.setHighlight('u', ref, null);
      expect((await repo.highlights('u', 'TST', 1)).valueOrNull, isEmpty);
    });

    test('bookmarks toggle and are read in one batch', () async {
      await repo.toggleBookmark('u', const VerseRef('TST', 1, 1));
      await repo.toggleBookmark('u', const VerseRef('TST', 1, 3));
      expect((await repo.bookmarkedVerses('u', 'TST', 1)).valueOrNull, {1, 3});
      await repo.toggleBookmark('u', const VerseRef('TST', 1, 1));
      expect((await repo.bookmarkedVerses('u', 'TST', 1)).valueOrNull, {3});
      expect((await repo.bookmarks('u')).valueOrNull!.single.text, 'ثالثة');
    });

    test('font size persists, clamps and resets', () async {
      expect((await repo.readingPrefs('u')).isDefault, isTrue);
      var p = const ReadingPrefs();
      for (var i = 0; i < 50; i++) {
        p = p.increased();
      }
      expect(p.fontSize, ReadingPrefs.maxFontSize);
      expect(p.canIncrease, isFalse);
      await repo.saveReadingPrefs('u', p);
      expect((await repo.readingPrefs('u')).fontSize, ReadingPrefs.maxFontSize);
      for (var i = 0; i < 50; i++) {
        p = p.decreased();
      }
      expect(p.fontSize, ReadingPrefs.minFontSize);
      await repo.saveReadingPrefs('u', const ReadingPrefs());
      expect((await repo.readingPrefs('u')).isDefault, isTrue);
    });

    test('canon metadata is never listed as an available book', () async {
      final home = (await repo.home('u')).valueOrNull!;
      expect(home.available, {'TST', '1CO'});
    });

    test('reading position keeps the verse for "continue reading"', () async {
      await repo.saveVerse('u', const VerseRef('TST', 1, 3));
      final home = (await repo.home('u')).valueOrNull!;
      expect(home.lastRead, const VerseRef('TST', 1, 3));
    });
  });

  test('bundled Van Dyck text is complete and Genesis 1 has 31 verses', () {
    final dir = Directory('assets/content/bible');
    final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.json') && !f.path.endsWith('bible_canon.json')).toList();
    expect(files.length, 66);
    expect(File('assets/content/bible/bible_canon.json').existsSync(), isTrue);
    final gen = jsonDecode(File('assets/content/bible/GEN.json').readAsStringSync()) as Map<String, dynamic>;
    final ch1 = (gen['chapters'] as List<dynamic>).first as List<dynamic>;
    expect(ch1.length, 31);
    expect(normalizeArabic(ch1.first as String), contains('فی البدء'.replaceAll('ی', 'ي')));
  });
}
