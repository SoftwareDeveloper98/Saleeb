import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/bible/domain/bible_domain.dart';
import 'package:saleeb_app/features/bible/presentation/cubit/bible_cubit.dart';

import '../helpers/fake_repositories.dart';

class _MockBibleRepository extends Mock implements BibleRepository {}

const _book = BibleBook(
  code: 'JHN',
  nameAr: 'John AR',
  nameEn: 'John',
  chapters: 21,
  isOldTestament: false,
  order: 43,
);

const _chapter = BibleChapter(
  book: _book,
  chapter: 3,
  verses: ['For God so loved the world', 'Second verse', 'Third verse'],
);

const _ref = VerseRef('JHN', 3, 16);
const _ref2 = VerseRef('JHN', 3, 17);

Bookmark _bookmark(VerseRef ref, {String text = 'Verse text'}) => Bookmark(
  ref: ref,
  text: text,
  createdAt: DateTime.utc(2026, 12, 19, 10),
);

SearchHit _hit(VerseRef ref, {String text = 'Hit text'}) =>
    SearchHit(ref: ref, text: text);

void main() {
  late _MockBibleRepository repo;

  setUpAll(() {
    registerFallbackValue(const ReadingPrefs());
    registerFallbackValue(_ref);
  });

  setUp(() {
    repo = _MockBibleRepository();
  });

  // ------------------------------------------------------------ BibleHomeCubit

  group('BibleHomeCubit', () {
    BibleHomeCubit build() => BibleHomeCubit(userId: 'u-1', repo: repo);

    test('starts idle', () {
      final cubit = build();
      addTearDown(cubit.close);
      expect(cubit.state.status, LoadStatus.initial);
      expect(cubit.state.data, isNull);
    });

    test('load publishes the home payload', () async {
      const home = BibleHome(
        books: [_book],
        available: {'JHN'},
        lastRead: _ref,
      );
      when(() => repo.home('u-1')).thenAnswer((_) async => const Ok(home));
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.data, home);
      expect(cubit.state.data!.hasText, isTrue);
      verify(() => repo.home('u-1')).called(1);
    });

    test('load failure keeps the failure on the state', () async {
      when(() => repo.home('u-1')).thenAnswer(
        (_) async => const Result<BibleHome>.err(NetworkFailure()),
      );
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LoadStatus.failure);
      expect(cubit.state.failure, const NetworkFailure());
      expect(cubit.state.data, isNull);
    });

    test('closing while loading publishes no success', () async {
      final gate = Completer<Result<BibleHome>>();
      when(() => repo.home('u-1')).thenAnswer((_) => gate.future);
      final cubit = build();
      final seen = <AsyncState<BibleHome>>[];
      final sub = cubit.stream.listen(seen.add);

      final loading = cubit.load();
      await Future<void>.delayed(Duration.zero);
      await cubit.close();
      gate.complete(
        const Ok(BibleHome(books: [], available: {}, lastRead: null)),
      );
      await loading;
      await sub.cancel();

      expect(seen.any((s) => s.status == LoadStatus.success), isFalse);
    });
  });

  // -------------------------------------------------------------- ChapterCubit

  group('ChapterCubit', () {
    ChapterCubit build() => ChapterCubit(
      userId: 'u-1',
      repo: repo,
      book: 'JHN',
      chapterNo: 3,
    );

    void stubChapter({
      Set<int> marks = const {16},
      Map<int, int> highlights = const {16: 2},
    }) {
      when(() => repo.chapter('JHN', 3)).thenAnswer((_) async => const Ok(_chapter));
      when(() => repo.bookmarkedVerses('u-1', 'JHN', 3))
          .thenAnswer((_) async => Ok(marks));
      when(() => repo.highlights('u-1', 'JHN', 3))
          .thenAnswer((_) async => Ok(highlights));
    }

    test('fetch combines the chapter with bookmarks and highlights', () async {
      stubChapter();
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.data!.chapter, _chapter);
      expect(cubit.state.data!.bookmarked, {16});
      expect(cubit.state.data!.highlights, {16: 2});
      verify(() => repo.chapter('JHN', 3)).called(1);
      verify(() => repo.bookmarkedVerses('u-1', 'JHN', 3)).called(1);
      verify(() => repo.highlights('u-1', 'JHN', 3)).called(1);
    });

    test('chapter failure is returned without reading marks or highlights', () async {
      when(() => repo.chapter('JHN', 3)).thenAnswer(
        (_) async => const Result<BibleChapter>.err(ContentMissingFailure('chapter')),
      );
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LoadStatus.failure);
      expect(cubit.state.failure, const ContentMissingFailure('chapter'));
      verifyNever(() => repo.bookmarkedVerses(any(), any(), any()));
      verifyNever(() => repo.highlights(any(), any(), any()));
    });

    test('mark and highlight read failures fall back to empty collections', () async {
      when(() => repo.chapter('JHN', 3)).thenAnswer((_) async => const Ok(_chapter));
      when(() => repo.bookmarkedVerses('u-1', 'JHN', 3)).thenAnswer(
        (_) async => const Result<Set<int>>.err(NetworkFailure()),
      );
      when(() => repo.highlights('u-1', 'JHN', 3)).thenAnswer(
        (_) async => const Result<Map<int, int>>.err(NetworkFailure()),
      );
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.data!.bookmarked, isEmpty);
      expect(cubit.state.data!.highlights, isEmpty);
    });

    test('rememberVerse saves the reading position', () async {
      when(() => repo.saveVerse('u-1', any())).thenAnswer((_) async => okVoid);
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.rememberVerse(17);

      verify(() => repo.saveVerse('u-1', _ref2)).called(1);
    });

    test('toggleBookmark toggles the verse and reloads the chapter', () async {
      stubChapter();
      when(() => repo.toggleBookmark('u-1', _ref)).thenAnswer((_) async => okVoid);
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      final failure = await cubit.toggleBookmark(16);

      expect(failure, isNull);
      verify(() => repo.toggleBookmark('u-1', _ref)).called(1);
      verify(() => repo.chapter('JHN', 3)).called(2);
      expect(cubit.state.busy, isFalse);
      expect(cubit.state.data!.bookmarked, {16});
    });

    test('a failed toggleBookmark returns the failure and does not reload', () async {
      stubChapter();
      when(() => repo.toggleBookmark('u-1', _ref)).thenAnswer(
        (_) async => const Result<void>.err(NetworkFailure()),
      );
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      final failure = await cubit.toggleBookmark(16);

      expect(failure, const NetworkFailure());
      verify(() => repo.chapter('JHN', 3)).called(1);
      expect(cubit.state.busy, isFalse);
      expect(cubit.state.status, LoadStatus.success);
    });

    test('setHighlight colours a verse and reloads once', () async {
      stubChapter(highlights: {16: 3});
      when(() => repo.setHighlight('u-1', _ref, 3)).thenAnswer((_) async => okVoid);
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      final failure = await cubit.setHighlight(16, 3);

      expect(failure, isNull);
      verify(() => repo.setHighlight('u-1', _ref, 3)).called(1);
      verify(() => repo.chapter('JHN', 3)).called(2);
      expect(cubit.state.data!.highlights, {16: 3});
    });

    test('setHighlight with null removes the highlight', () async {
      stubChapter(highlights: const {});
      when(() => repo.setHighlight('u-1', _ref, null)).thenAnswer((_) async => okVoid);
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      final failure = await cubit.setHighlight(16, null);

      expect(failure, isNull);
      verify(() => repo.setHighlight('u-1', _ref, null)).called(1);
      expect(cubit.state.data!.highlights, isEmpty);
    });

    test('setHighlights applies every verse then reloads once', () async {
      stubChapter();
      when(() => repo.setHighlight('u-1', any(), 1)).thenAnswer((_) async => okVoid);
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      final failure = await cubit.setHighlights([16, 17], 1);

      expect(failure, isNull);
      verify(() => repo.setHighlight('u-1', _ref, 1)).called(1);
      verify(() => repo.setHighlight('u-1', _ref2, 1)).called(1);
      verify(() => repo.chapter('JHN', 3)).called(2);
    });

    test('setHighlights stops at the first failure and skips the reload', () async {
      stubChapter();
      var calls = 0;
      when(() => repo.setHighlight('u-1', any(), any())).thenAnswer((_) async {
        calls++;
        return calls == 1
            ? okVoid
            : const Result<void>.err(ValidationFailure('bad colour'));
      });
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      final failure = await cubit.setHighlights([16, 17, 18], 4);

      expect(failure, const ValidationFailure('bad colour'));
      verify(() => repo.setHighlight('u-1', _ref, 4)).called(1);
      verify(() => repo.setHighlight('u-1', _ref2, 4)).called(1);
      verifyNever(() => repo.setHighlight('u-1', const VerseRef('JHN', 3, 18), any()));
      verify(() => repo.chapter('JHN', 3)).called(1);
      expect(cubit.state.busy, isFalse);
    });

    test('empty setHighlights still reloads once', () async {
      stubChapter();
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      final failure = await cubit.setHighlights(const [], 2);

      expect(failure, isNull);
      verifyNever(() => repo.setHighlight(any(), any(), any()));
      verify(() => repo.chapter('JHN', 3)).called(2);
    });
  });

  // --------------------------------------------------------- ReadingPrefsCubit

  group('ReadingPrefsCubit', () {
    test('starts with defaults and emits the stored preferences', () async {
      when(() => repo.readingPrefs('u-1')).thenAnswer(
        (_) async => const ReadingPrefs(fontSize: 24, dark: true),
      );
      when(() => repo.saveReadingPrefs(any(), any())).thenAnswer((_) async {});
      final cubit = ReadingPrefsCubit(userId: 'u-1', repo: repo);
      addTearDown(cubit.close);
      expect(cubit.state, const ReadingPrefs());

      await Future<void>.delayed(Duration.zero);

      expect(cubit.state, const ReadingPrefs(fontSize: 24, dark: true));
    });

    test('increase, decrease and reset persist every change', () async {
      when(() => repo.readingPrefs('u-1')).thenAnswer((_) async => const ReadingPrefs());
      when(() => repo.saveReadingPrefs(any(), any())).thenAnswer((_) async {});
      final cubit = ReadingPrefsCubit(userId: 'u-1', repo: repo);
      addTearDown(cubit.close);
      await Future<void>.delayed(Duration.zero);

      cubit.increase();
      expect(cubit.state.fontSize, 22);
      verify(() => repo.saveReadingPrefs('u-1', const ReadingPrefs(fontSize: 22))).called(1);

      cubit.increase();
      expect(cubit.state.fontSize, 24);

      cubit.decrease();
      expect(cubit.state.fontSize, 22);
      verify(() => repo.saveReadingPrefs('u-1', const ReadingPrefs(fontSize: 22))).called(1);

      cubit.reset();
      expect(cubit.state, const ReadingPrefs());
      verify(() => repo.saveReadingPrefs('u-1', const ReadingPrefs())).called(1);
    });

    test('font size clamps at the maximum and minimum without saving again', () async {
      when(() => repo.readingPrefs('u-1')).thenAnswer((_) async => const ReadingPrefs());
      when(() => repo.saveReadingPrefs(any(), any())).thenAnswer((_) async {});
      final cubit = ReadingPrefsCubit(userId: 'u-1', repo: repo);
      addTearDown(cubit.close);
      await Future<void>.delayed(Duration.zero);

      for (var i = 0; i < 20; i++) {
        cubit.increase();
      }
      expect(cubit.state.fontSize, ReadingPrefs.maxFontSize);
      expect(cubit.state.canIncrease, isFalse);
      final savesAtMax = 8;
      verify(() => repo.saveReadingPrefs(any(), any())).called(savesAtMax);

      cubit.increase();
      expect(cubit.state.fontSize, ReadingPrefs.maxFontSize);
      verifyNever(() => repo.saveReadingPrefs(any(), any()));

      for (var i = 0; i < 30; i++) {
        cubit.decrease();
      }
      expect(cubit.state.fontSize, ReadingPrefs.minFontSize);
      expect(cubit.state.canDecrease, isFalse);
    });

    test('dark mode toggles and persists', () async {
      when(() => repo.readingPrefs('u-1')).thenAnswer((_) async => const ReadingPrefs());
      when(() => repo.saveReadingPrefs(any(), any())).thenAnswer((_) async {});
      final cubit = ReadingPrefsCubit(userId: 'u-1', repo: repo);
      addTearDown(cubit.close);
      await Future<void>.delayed(Duration.zero);

      cubit.setDark(value: false);
      expect(cubit.state.dark, isFalse);
      verifyNever(() => repo.saveReadingPrefs(any(), any()));

      cubit.toggleDark();
      expect(cubit.state.dark, isTrue);
      verify(() => repo.saveReadingPrefs('u-1', const ReadingPrefs(dark: true))).called(1);

      cubit.toggleDark();
      expect(cubit.state.dark, isFalse);
      verify(() => repo.saveReadingPrefs('u-1', const ReadingPrefs())).called(1);

      cubit.setDark(value: true);
      expect(cubit.state.dark, isTrue);
    });

    test('a change made before the stored preferences load wins', () async {
      final gate = Completer<ReadingPrefs>();
      when(() => repo.readingPrefs('u-1')).thenAnswer((_) => gate.future);
      when(() => repo.saveReadingPrefs(any(), any())).thenAnswer((_) async {});
      final cubit = ReadingPrefsCubit(userId: 'u-1', repo: repo);
      addTearDown(cubit.close);

      cubit.increase();
      expect(cubit.state.fontSize, 22);

      gate.complete(const ReadingPrefs(fontSize: 30, dark: true));
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.fontSize, 22);
      expect(cubit.state.dark, isFalse);
      verify(() => repo.saveReadingPrefs('u-1', const ReadingPrefs(fontSize: 22))).called(1);
    });

    test('shared returns the same instance per user and a different one per user', () {
      when(() => repo.readingPrefs(any())).thenAnswer((_) async => const ReadingPrefs());
      final a = ReadingPrefsCubit.shared(userId: 'shared-a', repo: repo);
      final b = ReadingPrefsCubit.shared(userId: 'shared-a', repo: repo);
      final c = ReadingPrefsCubit.shared(userId: 'shared-b', repo: repo);
      addTearDown(a.close);
      addTearDown(c.close);

      expect(identical(a, b), isTrue);
      expect(identical(a, c), isFalse);
    });
  });

  // ------------------------------------------------------------ BookmarksCubit

  group('BookmarksCubit', () {
    BookmarksCubit build() => BookmarksCubit(userId: 'u-1', repo: repo);

    test('load publishes the bookmarks', () async {
      final marks = [_bookmark(_ref), _bookmark(_ref2, text: 'Other')];
      when(() => repo.bookmarks('u-1')).thenAnswer((_) async => Ok(marks));
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LoadStatus.success);
      expect(cubit.state.data, marks);
      verify(() => repo.bookmarks('u-1')).called(1);
    });

    test('load failure is surfaced', () async {
      when(() => repo.bookmarks('u-1')).thenAnswer(
        (_) async => const Result<List<Bookmark>>.err(NetworkFailure()),
      );
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.load();

      expect(cubit.state.status, LoadStatus.failure);
      expect(cubit.state.failure, const NetworkFailure());
    });

    test('remove toggles the bookmark and reloads the list', () async {
      var calls = 0;
      when(() => repo.bookmarks('u-1')).thenAnswer(
        (_) async => Ok(calls++ == 0 ? [_bookmark(_ref)] : const <Bookmark>[]),
      );
      when(() => repo.toggleBookmark('u-1', _ref)).thenAnswer((_) async => okVoid);
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      final failure = await cubit.remove(_ref);

      expect(failure, isNull);
      verify(() => repo.toggleBookmark('u-1', _ref)).called(1);
      verify(() => repo.bookmarks('u-1')).called(2);
      expect(cubit.state.data, isEmpty);
      expect(cubit.state.busy, isFalse);
    });

    test('a failed remove returns the failure without reloading', () async {
      when(() => repo.bookmarks('u-1')).thenAnswer(
        (_) async => Ok([_bookmark(_ref)]),
      );
      when(() => repo.toggleBookmark('u-1', _ref)).thenAnswer(
        (_) async => const Result<void>.err(NetworkFailure()),
      );
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();

      final failure = await cubit.remove(_ref);

      expect(failure, const NetworkFailure());
      verify(() => repo.bookmarks('u-1')).called(1);
      expect(cubit.state.busy, isFalse);
      expect(cubit.state.data, hasLength(1));
    });
  });

  // --------------------------------------------------------- BibleSearchCubit

  group('BibleSearchCubit', () {
    BibleSearchCubit build() => BibleSearchCubit(repo);

    test('starts with an empty result', () {
      final cubit = build();
      addTearDown(cubit.close);
      expect(cubit.state, const SearchState());
    });

    test('an empty or blank query resets without calling the repository', () async {
      final cubit = build();
      addTearDown(cubit.close);
      final seen = <SearchState>[];
      final sub = cubit.stream.listen(seen.add);
      addTearDown(sub.cancel);

      await cubit.search('');
      await cubit.search('   ');
      await cubit.search('\t\n');
      await Future<void>.delayed(Duration.zero);

      expect(seen, everyElement(const SearchState()));
      verifyNever(() => repo.search(any()));
      expect(cubit.state, const SearchState());
    });

    test('a search trims the query, emits loading and then the hits', () async {
      final hits = [_hit(_ref, text: 'For God so loved')];
      when(() => repo.search('mercy')).thenAnswer((_) async => Ok(hits));
      final cubit = build();
      addTearDown(cubit.close);
      final seen = <SearchState>[];
      final sub = cubit.stream.listen(seen.add);
      addTearDown(sub.cancel);

      await cubit.search('  mercy  ');
      await Future<void>.delayed(Duration.zero);

      expect(seen, [
        const SearchState(query: 'mercy', loading: true),
        SearchState(query: 'mercy', hits: hits),
      ]);
      expect(cubit.state.query, 'mercy');
      expect(cubit.state.hits, hits);
      expect(cubit.state.loading, isFalse);
      verify(() => repo.search('mercy')).called(1);
    });

    test('a search failure keeps the query and exposes the failure', () async {
      when(() => repo.search('mercy')).thenAnswer(
        (_) async => const Result<List<SearchHit>>.err(NetworkFailure()),
      );
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.search('mercy');

      expect(cubit.state, const SearchState(query: 'mercy', failure: NetworkFailure()));
    });

    test('the same query is not repeated while loading or after hits arrive', () async {
      final gate = Completer<Result<List<SearchHit>>>();
      when(() => repo.search('mercy')).thenAnswer((_) => gate.future);
      final cubit = build();
      addTearDown(cubit.close);

      final first = cubit.search('mercy');
      await Future<void>.delayed(Duration.zero);
      await cubit.search('mercy');
      verify(() => repo.search('mercy')).called(1);

      gate.complete(Ok([_hit(_ref)]));
      await first;

      await cubit.search('mercy');
      verifyNever(() => repo.search('mercy'));
      expect(cubit.state.hits, hasLength(1));
    });

    test('the same query retries after a failure or an empty result', () async {
      var calls = 0;
      when(() => repo.search('mercy')).thenAnswer((_) async {
        calls++;
        if (calls == 1) return const Result<List<SearchHit>>.err(NetworkFailure());
        if (calls == 2) return const Ok(<SearchHit>[]);
        return Ok([_hit(_ref)]);
      });
      final cubit = build();
      addTearDown(cubit.close);

      await cubit.search('mercy');
      expect(cubit.state.failure, const NetworkFailure());

      await cubit.search('mercy');
      expect(cubit.state.hits, isEmpty);
      expect(cubit.state.failure, isNull);

      await cubit.search('mercy');
      expect(cubit.state.hits, hasLength(1));
      verify(() => repo.search('mercy')).called(3);
    });

    test('a stale response never overwrites a newer search', () async {
      final first = Completer<Result<List<SearchHit>>>();
      final second = Completer<Result<List<SearchHit>>>();
      when(() => repo.search('old')).thenAnswer((_) => first.future);
      when(() => repo.search('new')).thenAnswer((_) => second.future);
      final cubit = build();
      addTearDown(cubit.close);

      final oldSearch = cubit.search('old');
      await Future<void>.delayed(Duration.zero);
      final newSearch = cubit.search('new');
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state, const SearchState(query: 'new', loading: true));

      second.complete(Ok([_hit(_ref2, text: 'New hit')]));
      await newSearch;
      first.complete(Ok([_hit(_ref, text: 'Old hit')]));
      await oldSearch;
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.query, 'new');
      expect(cubit.state.hits.single.ref, _ref2);
    });

    test('clearing the query while a search is in flight discards its result', () async {
      final gate = Completer<Result<List<SearchHit>>>();
      when(() => repo.search('mercy')).thenAnswer((_) => gate.future);
      final cubit = build();
      addTearDown(cubit.close);

      final searching = cubit.search('mercy');
      await Future<void>.delayed(Duration.zero);
      await cubit.search('');
      expect(cubit.state, const SearchState());

      gate.complete(Ok([_hit(_ref)]));
      await searching;
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state, const SearchState());
    });

    test('closing during a search discards the response', () async {
      final gate = Completer<Result<List<SearchHit>>>();
      when(() => repo.search('mercy')).thenAnswer((_) => gate.future);
      final cubit = build();
      final seen = <SearchState>[];
      final sub = cubit.stream.listen(seen.add);

      final searching = cubit.search('mercy');
      await Future<void>.delayed(Duration.zero);
      await cubit.close();
      gate.complete(Ok([_hit(_ref)]));
      await searching;
      await sub.cancel();

      expect(seen, [const SearchState(query: 'mercy', loading: true)]);
    });
  });
}
