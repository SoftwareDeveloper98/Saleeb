import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/bible/domain/bible_domain.dart';

class BibleHomeCubit extends AsyncCubit<BibleHome> {
  BibleHomeCubit({required this.userId, required this.repo});

  final String userId;
  final BibleRepository repo;

  @override
  Future<Result<BibleHome>> fetch() => repo.home(userId);
}

class ChapterData extends Equatable {
  const ChapterData({required this.chapter, required this.bookmarked, this.highlights = const {}});

  final BibleChapter chapter;
  final Set<int> bookmarked;

  /// `verse -> colour index`.
  final Map<int, int> highlights;

  @override
  List<Object?> get props => [chapter, bookmarked, highlights];
}

class ChapterCubit extends AsyncCubit<ChapterData> {
  ChapterCubit({required this.userId, required this.repo, required this.book, required this.chapterNo});

  final String userId;
  final BibleRepository repo;
  final String book;
  final int chapterNo;

  @override
  Future<Result<ChapterData>> fetch() async {
    final ch = await repo.chapter(book, chapterNo);
    final c = ch.valueOrNull;
    if (c == null) return Result.err(ch.failureOrNull ?? const UnexpectedFailure());
    final marks = (await repo.bookmarkedVerses(userId, book, chapterNo)).valueOrNull ?? const <int>{};
    final hl = (await repo.highlights(userId, book, chapterNo)).valueOrNull ?? const <int, int>{};
    return Result.ok(ChapterData(chapter: c, bookmarked: marks, highlights: hl));
  }

  /// Remembers the verse the user is reading (called when scrolling stops).
  Future<void> rememberVerse(int verse) async {
    await repo.saveVerse(userId, VerseRef(book, chapterNo, verse));
  }

  Future<Failure?> toggleBookmark(int verse) =>
      mutate(() => repo.toggleBookmark(userId, VerseRef(book, chapterNo, verse)));

  /// Highlights a verse with [color] (`0..4`), or removes the highlight with `null`.
  Future<Failure?> setHighlight(int verse, int? color) => setHighlights([verse], color);

  /// Highlights (or clears, with `null`) every verse in [verses], then reloads once.
  Future<Failure?> setHighlights(Iterable<int> verses, int? color) => mutate(() async {
    final list = verses.toList();
    Result<void> last = const Result.ok(null);
    for (final v in list) {
      last = await repo.setHighlight(userId, VerseRef(book, chapterNo, v), color);
      if (last.failureOrNull != null) break;
    }
    return last;
  });
}

/// Font size and other reading preferences, persisted per user.
class ReadingPrefsCubit extends Cubit<ReadingPrefs> {
  ReadingPrefsCubit({required this.userId, required this.repo}) : super(const ReadingPrefs()) {
    repo.readingPrefs(userId).then((p) {
      if (!isClosed && !_changed) emit(p); // a change made before the load finished wins
    });
  }

  /// One instance per user, shared by every Bible screen, so a theme or font
  /// change on one screen is seen by the screens underneath it and by the next
  /// ones opened (no flash of the other theme). Never closed: it is tiny.
  static final Map<String, ReadingPrefsCubit> _shared = {};

  static ReadingPrefsCubit shared({required String userId, required BibleRepository repo}) =>
      _shared[userId] ??= ReadingPrefsCubit(userId: userId, repo: repo);

  final String userId;
  final BibleRepository repo;

  bool _changed = false;

  void _set(ReadingPrefs p) {
    if (p == state) return;
    _changed = true;
    emit(p);
    repo.saveReadingPrefs(userId, p);
  }

  void increase() => _set(state.increased());

  void decrease() => _set(state.decreased());

  void reset() => _set(state.withFontReset());

  void setDark({required bool value}) => _set(state.withDark(value: value));

  void toggleDark() => setDark(value: !state.dark);
}

class BookmarksCubit extends AsyncCubit<List<Bookmark>> {
  BookmarksCubit({required this.userId, required this.repo});

  final String userId;
  final BibleRepository repo;

  @override
  Future<Result<List<Bookmark>>> fetch() => repo.bookmarks(userId);

  Future<Failure?> remove(VerseRef ref) => mutate(() => repo.toggleBookmark(userId, ref));
}

class SearchState extends Equatable {
  const SearchState({this.query = '', this.loading = false, this.hits = const [], this.failure});

  final String query;
  final bool loading;
  final List<SearchHit> hits;
  final Failure? failure;

  @override
  List<Object?> get props => [query, loading, hits, failure];
}

class BibleSearchCubit extends Cubit<SearchState> {
  BibleSearchCubit(this.repo) : super(const SearchState());

  final BibleRepository repo;
  int _request = 0;

  Future<void> search(String q) async {
    final query = q.trim();
    if (query == state.query && (state.loading || state.failure == null && state.hits.isNotEmpty)) return;
    final id = ++_request;
    if (query.isEmpty) {
      emit(const SearchState());
      return;
    }
    emit(SearchState(query: query, loading: true));
    final r = await repo.search(query);
    if (isClosed || id != _request) return; // a newer search replaced this one
    r.fold(
      onFailure: (f) => emit(SearchState(query: query, failure: f)),
      onSuccess: (h) => emit(SearchState(query: query, hits: h)),
    );
  }
}
