import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/clipboard/clipboard_service.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/bible/domain/bible_domain.dart';
import 'package:saleeb_app/features/bible/presentation/cubit/bible_cubit.dart';

BibleRepository get _repo => sl<BibleRepository>();

String _refLabel(
  BuildContext context,
  VerseRef r,
  Map<String, BibleBook> byCode,
) {
  final name = byCode[r.bookCode]?.name(context.isArabic) ?? r.bookCode;
  return '$name ${context.l10n.number(r.chapter)}:${context.l10n.number(r.verse)}';
}

// ───────────────────────── Bible-only theme ─────────────────────────

/// Colours of the Bible screens. Independent from the app theme: the light
/// palette is the design system's own, the dark one is used only here.
class BiblePalette {
  const BiblePalette._({
    required this.dark,
    required this.background,
    required this.surface,
    required this.text,
    required this.muted,
    required this.border,
    required this.number,
    required this.selected,
    required this.accent,
  });

  factory BiblePalette.of({required bool dark}) => dark
      ? BiblePalette._(
          dark: true,
          background: AppColors.readerBg,
          surface: AppColors.readerSurface,
          text: AppColors.readerText,
          muted: AppColors.readerMuted,
          border: AppColors.readerBorder,
          number: AppColors.readerAccent,
          selected: AppColors.readerAccent,
          accent: AppColors.readerAccent,
        )
      : BiblePalette._(
          dark: false,
          background: Colors.transparent, // keep the app's own light background
          surface: AppColors.card,
          text: AppColors.textDark,
          muted: AppColors.textMuted,
          border: AppColors.lavender.withValues(alpha: 0.6),
          number: AppColors.wine,
          selected: AppColors.gold,
          accent: AppColors.gold,
        );

  final bool dark;
  final Color background;
  final Color surface;
  final Color text;
  final Color muted;
  final Color border;
  final Color number;
  final Color selected;
  final Color accent;

  static BiblePalette watch(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PaletteScope>()?.palette ??
      BiblePalette.of(dark: false);
}

class _PaletteScope extends InheritedWidget {
  const _PaletteScope({required this.palette, required super.child});

  final BiblePalette palette;

  @override
  bool updateShouldNotify(_PaletteScope old) =>
      old.palette.dark != palette.dark;
}

/// Shared by all Bible screens: provides the persisted reading preferences and
/// the palette. Nothing here touches the app's global theme.
class _BibleScope extends StatelessWidget {
  const _BibleScope({required this.builder, this.providers = const []});

  final WidgetBuilder builder;
  final List<BlocProvider<dynamic>> providers;

  @override
  Widget build(BuildContext context) {
    final prefs = ReadingPrefsCubit.shared(userId: context.me.id, repo: _repo);
    return MultiBlocProvider(
      providers: [
        BlocProvider<ReadingPrefsCubit>.value(value: prefs),
        ...providers,
      ],
      child: BlocBuilder<ReadingPrefsCubit, ReadingPrefs>(
        buildWhen: (a, b) => a.dark != b.dark,
        builder: (context, p) => _PaletteScope(
          palette: BiblePalette.of(dark: p.dark),
          child: Builder(builder: builder),
        ),
      ),
    );
  }
}

/// Page body painted with the Bible background (transparent in light mode).
class _BibleBody extends StatelessWidget {
  const _BibleBody({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: BiblePalette.watch(context).background, child: child);
}

class _ThemeToggle extends StatelessWidget {
  const _ThemeToggle();

  @override
  Widget build(BuildContext context) {
    final dark = context.select((ReadingPrefsCubit c) => c.state.dark);
    return IconButton(
      tooltip: context.t(dark ? 'bible.lightMode' : 'bible.darkMode'),
      visualDensity: VisualDensity.compact,
      onPressed: context.read<ReadingPrefsCubit>().toggleDark,
      icon: Icon(
        dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        color: AppColors.gold,
      ),
    );
  }
}

/// Card that follows the Bible palette (the design-system card in light mode).
class _BCard extends StatelessWidget {
  const _BCard({
    required this.child,
    this.onTap,
    this.margin = EdgeInsets.zero,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = BiblePalette.watch(context);
    return SaleebCard(
      margin: margin,
      padding: padding,
      onTap: onTap,
      gradient: p.dark ? LinearGradient(colors: [p.surface, p.surface]) : null,
      borderColor: p.dark ? p.border : null,
      child: child,
    );
  }
}

/// Loading / error / empty / data for a cubit, drawn with the Bible palette.
class _BibleAsync<C extends AsyncCubit<T>, T> extends StatelessWidget {
  const _BibleAsync({required this.builder, this.isEmpty, this.emptyTitle});

  final Widget Function(BuildContext context, T data) builder;
  final bool Function(T data)? isEmpty;
  final String? emptyTitle;

  @override
  Widget build(BuildContext context) {
    final p = BiblePalette.watch(context);
    return BlocBuilder<C, AsyncState<T>>(
      builder: (context, state) {
        switch (state.status) {
          case LoadStatus.initial:
          case LoadStatus.loading:
            return const SkeletonScreen();
          case LoadStatus.failure:
            return _message(
              context,
              p,
              _failureKeys(state.failure),
              retry: () => context.read<C>().load(),
            );
          case LoadStatus.success:
            final data = state.data as T;
            if (isEmpty?.call(data) ?? false) {
              return _message(context, p, (
                Icons.inbox_outlined,
                emptyTitle ?? context.t('state.empty'),
                null,
              ));
            }
            return builder(context, data);
        }
      },
    );
  }

  (IconData, String, String?) _failureKeys(Failure? f) => switch (f) {
    NetworkFailure() => (
      Icons.wifi_off_rounded,
      'state.offline',
      'state.offlineMsg',
    ),
    NotFoundFailure() => (
      Icons.search_off_rounded,
      'state.notFound',
      'state.notFoundMsg',
    ),
    ContentMissingFailure(:final what) => (
      Icons.menu_book_outlined,
      'content.missing',
      'content.missing.$what',
    ),
    _ => (Icons.cloud_off_outlined, 'state.error', 'state.errorMsg'),
  };

  Widget _message(
    BuildContext context,
    BiblePalette p,
    (IconData, String, String?) k, {
    VoidCallback? retry,
  }) {
    // Failure keys are l10n keys; the empty title is already translated.
    final isKey = retry != null;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(k.$1, size: 48, color: p.muted),
            const SizedBox(height: 12),
            Text(
              isKey ? context.t(k.$2) : k.$2,
              style: AppText.h3.copyWith(color: p.text),
              textAlign: TextAlign.center,
            ),
            if (isKey && k.$3 != null) ...[
              const SizedBox(height: 6),
              Text(
                context.t(k.$3!),
                style: AppText.body.copyWith(color: p.muted),
                textAlign: TextAlign.center,
              ),
            ],
            if (retry != null)
              TextButton(
                onPressed: retry,
                child: Text(context.t('common.retry')),
              ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── Home / books / chapters ─────────────────────────

class BibleHomePage extends StatelessWidget {
  const BibleHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return _BibleScope(
      providers: [
        BlocProvider<BibleHomeCubit>(
          create: (c) => BibleHomeCubit(userId: c.me.id, repo: _repo)..load(),
        ),
      ],
      builder: (context) => SaleebPage(
        title: context.t('bible.title'),
        onBack: context.backOrHome,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _ThemeToggle(),
            IconButton(
              tooltip: context.t('bible.search'),
              visualDensity: VisualDensity.compact,
              onPressed: () => context.push(AppRoutes.bibleSearch),
              icon: Icon(Icons.search, color: AppColors.gold),
            ),
            IconButton(
              tooltip: context.t('bible.bookmarks'),
              visualDensity: VisualDensity.compact,
              onPressed: () => context.push(AppRoutes.bibleBookmarks),
              icon: Icon(Icons.bookmark_outline, color: AppColors.gold),
            ),
          ],
        ),
        child: _BibleBody(
          child: _BibleAsync<BibleHomeCubit, BibleHome>(
            builder: (context, h) {
              final p = BiblePalette.watch(context);
              final ar = context.isArabic;
              final ot = h.books.where((b) => b.isOldTestament).toList();
              final nt = h.books.where((b) => !b.isOldTestament).toList();
              final last = h.lastRead;
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (!h.hasText)
                    SaleebCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      borderColor: AppColors.warning,
                      child: Text(
                        context.t('content.missing.bible'),
                        style: AppText.body,
                      ),
                    ),
                  if (last != null)
                    _BCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      onTap: () => context.push(
                        AppRoutes.bibleChapter(
                          last.bookCode,
                          last.chapter,
                          verse: last.verse,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.play_arrow_rounded, color: p.accent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${context.t('bible.continue')} · ${_refLabel(context, last, {for (final b in h.books) b.code: b})}',
                              style: AppText.body.copyWith(color: p.text),
                            ),
                          ),
                        ],
                      ),
                    ),
                  _Testaments(
                    ot: ot,
                    nt: nt,
                    arabic: ar,
                    startOnNew:
                        last != null && nt.any((b) => b.code == last.bookCode),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Old / New Testament switch with a compact, responsive grid of that testament's books.
class _Testaments extends StatefulWidget {
  const _Testaments({
    required this.ot,
    required this.nt,
    required this.arabic,
    required this.startOnNew,
  });

  final List<BibleBook> ot;
  final List<BibleBook> nt;
  final bool arabic;
  final bool startOnNew;

  @override
  State<_Testaments> createState() => _TestamentsState();
}

class _TestamentsState extends State<_Testaments> {
  late bool _new = widget.startOnNew;

  @override
  Widget build(BuildContext context) {
    final p = BiblePalette.watch(context);
    final books = _new ? widget.nt : widget.ot;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TestamentSwitch(
              labels: [
                context.t('bible.oldTestament'),
                context.t('bible.newTestament'),
              ],
              counts: [widget.ot.length, widget.nt.length],
              selected: _new ? 1 : 0,
              onChanged: (i) => setState(() => _new = i == 1),
            ),
            const SizedBox(height: 14),
            GridView.builder(
              key: ValueKey(_new),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 104,
                mainAxisExtent: 52,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount: books.length,
              itemBuilder: (_, i) {
                final b = books[i];
                // "1 Samuel": keep the number with the name; shrink only very long single words
                final label = b
                    .name(widget.arabic)
                    .replaceFirstMapped(
                      RegExp(r'^(\d) '),
                      (m) => '${m[1]}\u00A0',
                    );
                return _BCard(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  onTap: () => context.push(AppRoutes.bibleBook(b.code)),
                  child: Center(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body.copyWith(
                        color: p.text,
                        fontWeight: FontWeight.w600,
                        fontSize: _bookFont(label),
                        height: 1.2,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Two big, easy-to-hit segments (selected = wine gradient, like the app's pill tabs).
class _TestamentSwitch extends StatelessWidget {
  const _TestamentSwitch({
    required this.labels,
    required this.counts,
    required this.selected,
    required this.onChanged,
  });

  final List<String> labels;
  final List<int> counts;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = BiblePalette.watch(context);
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              button: true,
              selected: i == selected,
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 48,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    gradient: i == selected
                        ? AppColors.wineGradient
                        : (p.dark
                              ? LinearGradient(colors: [p.surface, p.surface])
                              : AppColors.goldGradient),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: i == selected
                          ? AppColors.gold
                          : (p.dark
                                ? p.border
                                : AppColors.gold.withValues(alpha: 0.5)),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${labels[i]} · ${context.l10n.number(counts[i])}',
                      style: AppText.chip.copyWith(
                        color: i == selected
                            ? AppColors.onWineGradient
                            : (p.dark ? p.text : AppColors.onGoldGradient),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class BibleBookPage extends StatelessWidget {
  const BibleBookPage({required this.code, super.key});

  final String code;

  @override
  Widget build(BuildContext context) {
    return _BibleScope(
      providers: [
        BlocProvider<BibleHomeCubit>(
          create: (c) => BibleHomeCubit(userId: c.me.id, repo: _repo)..load(),
        ),
      ],
      builder: (context) => _BibleAsyncBook(code: code),
    );
  }
}

class _BibleAsyncBook extends StatelessWidget {
  const _BibleAsyncBook({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BibleHomeCubit>().state;
    final book = state.data?.books.where((b) => b.code == code).firstOrNull;
    final loaded = state.status == LoadStatus.success;
    return SaleebPage(
      title: book?.name(context.isArabic) ?? context.t('bible.title'),
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.bibleHome),
      trailing: const _ThemeToggle(),
      child: _BibleBody(
        child: loaded && book == null
            ? _BibleAsync<BibleHomeCubit, BibleHome>(
                builder: (_, _) => const SizedBox.shrink(),
                isEmpty: (_) => true,
                emptyTitle: context.t('state.notFound'),
              )
            : _BibleAsync<BibleHomeCubit, BibleHome>(
                builder: (context, h) {
                  final p = BiblePalette.watch(context);
                  final b = h.books.firstWhere((x) => x.code == code);
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 880),
                      child: GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 72,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                            ),
                        itemCount: b.chapters,
                        itemBuilder: (_, i) {
                          final n = i + 1;
                          return Material(
                            color: p.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: p.border),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () =>
                                  context.push(AppRoutes.bibleChapter(code, n)),
                              child: Center(
                                child: Text(
                                  context.l10n.number(n),
                                  style: AppText.h3.copyWith(color: p.text),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

// ───────────────────────── Chapter reader ─────────────────────────

/// Highlight palette (index = what is stored). Semi-transparent so it works on
/// light and dark backgrounds.
final _highlightColors = <Color>[
  AppColors.gold.withValues(alpha: 0.4), // yellow
  AppColors.success.withValues(alpha: 0.4), // green
  AppColors.info.withValues(alpha: 0.4), // blue
  AppColors.love.withValues(alpha: 0.4), // pink
  AppColors.warning.withValues(alpha: 0.4), // orange
];

/// Plain ASCII reference used when copying (`التكوين 1:1`), so it pastes cleanly anywhere.
String _copyRef(BibleBook book, int chapter, int verse, bool arabic) =>
    '${book.name(arabic)} $chapter:$verse';

class BibleChapterPage extends StatelessWidget {
  const BibleChapterPage({
    required this.code,
    required this.chapter,
    this.verse,
    super.key,
  });

  final String code;
  final int chapter;

  /// Verse to scroll to (search results, bookmarks, "continue reading").
  final int? verse;

  @override
  Widget build(BuildContext context) {
    return _BibleScope(
      providers: [
        BlocProvider<BibleHomeCubit>(
          create: (c) => BibleHomeCubit(userId: c.me.id, repo: _repo)..load(),
        ),
        BlocProvider<ChapterCubit>(
          create: (c) => ChapterCubit(
            userId: c.me.id,
            repo: _repo,
            book: code,
            chapterNo: chapter,
          )..load(),
        ),
      ],
      builder: (context) => SaleebPage(
        title: context.t('bible.chapterTitle', {
          'n': context.l10n.number(chapter),
        }),
        onBack: () => context.canPop()
            ? context.pop()
            : context.go(AppRoutes.bibleBook(code)),
        trailing: const _FontControls(),
        child: _BibleBody(
          child: _BibleAsync<ChapterCubit, ChapterData>(
            builder: (context, d) => _ChapterReader(
              key: ValueKey('$code/$chapter'),
              data: d,
              code: code,
              chapter: chapter,
              initialVerse: verse,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _pickBibleChapter(
  BuildContext context, {
  required String currentBook,
  required int currentChapter,
}) async {
  final home = await _repo.home(context.me.id);
  if (!context.mounted) return;
  final books = home.valueOrNull?.books ?? const <BibleBook>[];
  if (books.isEmpty) return;
  final ordered = [...books]
    ..sort((a, b) => a.order.compareTo(b.order));
  var selectedBook = ordered.any((b) => b.code == currentBook)
      ? currentBook
      : ordered.first.code;
  var selectedChapter = currentChapter;
  final destination = await showModalBottomSheet<(String, int)>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setSheetState) {
        final book = ordered.firstWhere((b) => b.code == selectedBook);
        if (selectedChapter > book.chapters) selectedChapter = 1;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(context.t('bible.jumpTo'), style: AppText.h3),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey('book-$selectedBook'),
                  initialValue: selectedBook,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: context.t('bible.book'),
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    for (final b in ordered)
                      DropdownMenuItem(
                        value: b.code,
                        child: Text(b.name(context.isArabic)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setSheetState(() {
                      selectedBook = value;
                      selectedChapter = 1;
                    });
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  key: ValueKey(selectedBook),
                  initialValue: selectedChapter,
                  decoration: InputDecoration(
                    labelText: context.t('bible.chapter'),
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    for (var n = 1; n <= book.chapters; n++)
                      DropdownMenuItem(
                        value: n,
                        child: Text(context.l10n.number(n)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setSheetState(() => selectedChapter = value);
                  },
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => Navigator.of(
                    sheetContext,
                  ).pop((selectedBook, selectedChapter)),
                  icon: const Icon(Icons.menu_book_outlined),
                  label: Text(context.t('bible.openChapter')),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
  if (destination != null && context.mounted) {
    context.pushReplacement(AppRoutes.bibleChapter(destination.$1, destination.$2));
  }
}

class _FontControls extends StatelessWidget {
  const _FontControls();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ReadingPrefsCubit, ReadingPrefs>(
      builder: (context, p) {
        final cubit = context.read<ReadingPrefsCubit>();
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _ThemeToggle(),
            IconButton(
              tooltip: context.t('bible.fontDecrease'),
              visualDensity: VisualDensity.compact,
              onPressed: p.canDecrease ? cubit.decrease : null,
              icon: Icon(
                Icons.text_decrease,
                color: p.canDecrease ? AppColors.gold : null,
              ),
            ),
            if (!p.isDefault)
              IconButton(
                tooltip: context.t('bible.fontReset'),
                visualDensity: VisualDensity.compact,
                onPressed: cubit.reset,
                icon: Icon(Icons.restart_alt, color: AppColors.gold),
              ),
            IconButton(
              tooltip: context.t('bible.fontIncrease'),
              visualDensity: VisualDensity.compact,
              onPressed: p.canIncrease ? cubit.increase : null,
              icon: Icon(
                Icons.text_increase,
                color: p.canIncrease ? AppColors.gold : null,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ChapterReader extends StatefulWidget {
  const _ChapterReader({
    required this.data,
    required this.code,
    required this.chapter,
    required this.initialVerse,
    super.key,
  });

  final ChapterData data;
  final String code;
  final int chapter;
  final int? initialVerse;

  @override
  State<_ChapterReader> createState() => _ChapterReaderState();
}

class _ChapterReaderState extends State<_ChapterReader> {
  final _viewKey = GlobalKey();
  final _keys = <int, GlobalKey>{};

  /// Selected verse numbers. Order of selection does not matter: copying always
  /// follows the chapter's verse order.
  final Set<int> _selected = {};

  int get _count => widget.data.chapter.verses.length;

  @override
  void initState() {
    super.initState();
    for (var v = 1; v <= _count; v++) {
      _keys[v] = GlobalKey();
    }
    final target = (widget.initialVerse ?? 1).clamp(
      1,
      _count == 0 ? 1 : _count,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ChapterCubit>().rememberVerse(target);
      if (widget.initialVerse != null) {
        final ctx = _keys[target]?.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            alignment: 0.12,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
          setState(() => _selected.add(target));
        }
      }
    });
  }

  /// First verse whose bottom edge is below the top of the visible area.
  void _rememberVisibleVerse() {
    final view = _viewKey.currentContext?.findRenderObject();
    if (view is! RenderBox || !view.attached) return;
    final top = view.localToGlobal(Offset.zero).dy;
    for (var v = 1; v <= _count; v++) {
      final box = _keys[v]?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached) continue;
      if (box.localToGlobal(Offset.zero).dy + box.size.height > top + 12) {
        context.read<ChapterCubit>().rememberVerse(v);
        return;
      }
    }
  }

  void _toggle(int v) => setState(
    () => _selected.contains(v) ? _selected.remove(v) : _selected.add(v),
  );

  void _clear() => setState(_selected.clear);

  Future<void> _copySelected() async {
    final ch = widget.data.chapter;
    final ar = context.isArabic;
    final sorted = _selected.toList()..sort();
    final text = sorted.length == 1
        ? '${ch.verses[sorted.first - 1]}\n— ${_copyRef(ch.book, widget.chapter, sorted.first, ar)}'
        : formatSelectedVerses(
            bookName: ch.book.name(ar),
            chapter: widget.chapter,
            verses: ch.verses,
            selected: _selected,
          );
    if (text.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    final copied = context.t('bible.copied');
    final failed = context.t('bible.copyFailed');
    final r = await sl<ClipboardService>().copy(text);
    messenger.showSnackBar(
      SnackBar(content: Text(r.failureOrNull == null ? copied : failed)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ch = widget.data.chapter;
    final p = BiblePalette.watch(context);
    final prefs = context.watch<ReadingPrefsCubit>().state;
    final cubit = context.read<ChapterCubit>();
    final ar = context.isArabic;
    final sorted = _selected.toList()..sort();
    final single = sorted.length == 1 ? sorted.first : null;
    final books =
        context.watch<BibleHomeCubit>().state.data?.books ?? [ch.book];
    final previousChapter = adjacentBibleChapter(
      books: books,
      bookCode: widget.code,
      chapter: widget.chapter,
      delta: -1,
    );
    final nextChapter = adjacentBibleChapter(
      books: books,
      bookCode: widget.code,
      chapter: widget.chapter,
      delta: 1,
    );
    final selectedColors = {for (final v in sorted) widget.data.highlights[v]};
    return PopScope(
      canPop: _selected.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _clear(); // back first leaves selection mode
      },
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): _clear},
        child: Focus(
          autofocus: true,
          child: Column(
            children: [
              Expanded(
                child: NotificationListener<ScrollEndNotification>(
                  onNotification: (_) {
                    _rememberVisibleVerse();
                    return false;
                  },
                  child: SingleChildScrollView(
                    key: _viewKey,
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    child: ReadableWidth(
                      maxWidth: 760,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                              child: TextButton(
                                onPressed: () => _pickBibleChapter(
                                  context,
                                  currentBook: widget.code,
                                  currentChapter: widget.chapter,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.menu_book_outlined,
                                      color: p.accent,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        '${ch.book.name(ar)} · ${context.t('bible.chapterTitle', {'n': context.l10n.number(widget.chapter)})}',
                                        style: AppText.h1.copyWith(color: p.text),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // Scripture is Arabic: always right-to-left, whatever the app language.
                            Directionality(
                              textDirection: TextDirection.rtl,
                              child: Column(
                                children: [
                                  for (var v = 1; v <= ch.verses.length; v++)
                                    _VerseTile(
                                      key: _keys[v],
                                      number: v,
                                      text: ch.verses[v - 1],
                                      fontSize: prefs.fontSize,
                                      palette: p,
                                      highlight: widget.data.highlights[v],
                                      bookmarked: widget.data.bookmarked
                                          .contains(v),
                                      selected: _selected.contains(v),
                                      onTap: () => _toggle(v),
                                      onLongPress: () => _toggle(v),
                                    ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: Text(
                                context.t('bible.source'),
                                style: AppText.caption.copyWith(color: p.muted),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                    ),
                  ),
                ),
              ),
              if (sorted.isNotEmpty)
                _VerseActions(
                  palette: p,
                  title: single != null
                      ? _copyRef(ch.book, widget.chapter, single, ar)
                      : '${context.t('bible.selectedCount', {'n': context.l10n.number(sorted.length)})} · ${ch.book.name(ar)} ${widget.chapter}:${verseRangeLabel(sorted)}',
                  highlight: selectedColors.length == 1
                      ? selectedColors.first
                      : null,
                  bookmarked:
                      single != null && widget.data.bookmarked.contains(single),
                  canBookmark: single != null,
                  onColor: (c) => cubit.setHighlights(sorted, c),
                  onBookmark: () => cubit.toggleBookmark(single!),
                  onCopy: _copySelected,
                  onClose: _clear,
                ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TextButton.icon(
                        onPressed: previousChapter == null
                            ? null
                            : () => context.pushReplacement(
                                AppRoutes.bibleChapter(
                                  previousChapter.bookCode,
                                  previousChapter.chapter,
                                ),
                              ),
                        icon: DirectionalIcon(
                          Icons.chevron_left,
                        ),
                        label: Text(context.t('bible.prev')),
                      ),
                      TextButton(
                        onPressed: nextChapter == null
                            ? null
                            : () => context.pushReplacement(
                                AppRoutes.bibleChapter(
                                  nextChapter.bookCode,
                                  nextChapter.chapter,
                                ),
                              ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(context.t('bible.next')),
                            const SizedBox(width: 4),
                            DirectionalIcon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VerseTile extends StatelessWidget {
  const _VerseTile({
    required this.number,
    required this.text,
    required this.fontSize,
    required this.palette,
    required this.highlight,
    required this.bookmarked,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
    super.key,
  });

  final int number;
  final String text;
  final double fontSize;
  final BiblePalette palette;
  final int? highlight;
  final bool bookmarked;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final numberSize = (fontSize * 0.62).clamp(12.0, 24.0);
    final hl = highlight == null
        ? null
        : _highlightColors[highlight!.clamp(0, _highlightColors.length - 1)];
    return Semantics(
      button: true,
      selected: selected,
      label: '${context.l10n.number(number)}. $text',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(vertical: 2),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              // Selection tint is drawn under the user's highlight colour.
              color:
                  hl ??
                  (selected
                      ? p.selected.withValues(alpha: 0.16)
                      : (p.dark ? p.surface : null)),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? p.selected : p.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: numberSize * 2.2,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: selected
                        ? Icon(
                            Icons.check_circle,
                            size: numberSize * 1.2,
                            color: p.selected,
                          )
                        : Text(
                            context.l10n.number(number),
                            style: AppText.caption.copyWith(
                              color: p.number,
                              fontWeight: FontWeight.bold,
                              fontSize: numberSize,
                            ),
                          ),
                  ),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: text),
                        if (bookmarked)
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: 6,
                              ),
                              child: Icon(
                                Icons.bookmark,
                                size: fontSize * 0.8,
                                color: p.accent,
                              ),
                            ),
                          ),
                      ],
                    ),
                    style: AppText.body.copyWith(
                      height: 1.9,
                      fontSize: fontSize,
                      color: p.text,
                    ),
                    softWrap: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VerseActions extends StatelessWidget {
  const _VerseActions({
    required this.palette,
    required this.title,
    required this.highlight,
    required this.bookmarked,
    required this.canBookmark,
    required this.onColor,
    required this.onBookmark,
    required this.onCopy,
    required this.onClose,
  });

  final BiblePalette palette;
  final String title;
  final int? highlight;
  final bool bookmarked;
  final bool canBookmark;
  final ValueChanged<int?> onColor;
  final VoidCallback onBookmark;
  final VoidCallback onCopy;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Material(
      elevation: 8,
      color: p.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: AppText.h3.copyWith(color: p.text),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: context.t('bible.clearSelection'),
                  visualDensity: VisualDensity.compact,
                  onPressed: onClose,
                  icon: Icon(Icons.close, color: p.text),
                ),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 4,
              children: [
                for (var i = 0; i < _highlightColors.length; i++)
                  Tooltip(
                    message:
                        '${context.t('bible.highlight')}: ${context.t('bible.color.$i')}',
                    child: InkResponse(
                      radius: 24,
                      onTap: () => onColor(highlight == i ? null : i),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: _highlightColors[i].withValues(alpha: 1),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: highlight == i ? p.text : p.border,
                            width: highlight == i ? 3 : 1,
                          ),
                        ),
                        child: highlight == i
                            ? const Icon(
                                Icons.check,
                                size: 18,
                                color: AppColors.black87,
                              )
                            : null,
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: context.t('bible.removeHighlight'),
                  onPressed: () => onColor(null),
                  icon: Icon(Icons.format_color_reset, color: p.text),
                ),
                const SizedBox(width: 8),
                if (canBookmark)
                  IconButton(
                    tooltip: context.t(
                      bookmarked ? 'bible.unsave' : 'bible.save',
                    ),
                    onPressed: onBookmark,
                    icon: Icon(
                      bookmarked ? Icons.bookmark : Icons.bookmark_outline,
                      color: p.accent,
                    ),
                  ),
                IconButton(
                  tooltip: context.t('bible.copy'),
                  onPressed: onCopy,
                  icon: Icon(Icons.copy_outlined, color: p.text),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── Search / bookmarks ─────────────────────────

class BibleSearchPage extends StatefulWidget {
  const BibleSearchPage({super.key});

  @override
  State<BibleSearchPage> createState() => _BibleSearchPageState();
}

class _BibleSearchPageState extends State<BibleSearchPage> {
  final _cubit = BibleSearchCubit(_repo);
  final _input = TextEditingController();
  Map<String, BibleBook> _books = {};

  @override
  void initState() {
    super.initState();
    _repo.home('_').then((r) {
      final h = r.valueOrNull;
      if (h != null && mounted) {
        setState(() => _books = {for (final b in h.books) b.code: b});
      }
    });
  }

  @override
  void dispose() {
    _cubit.close();
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _BibleScope(
      builder: (context) {
        final p = BiblePalette.watch(context);
        return SaleebPage(
          title: context.t('bible.search'),
          onBack: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.bibleHome),
          trailing: const _ThemeToggle(),
          child: _BibleBody(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: _input,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _cubit.search,
                    style: TextStyle(color: p.text),
                    decoration: InputDecoration(
                      hintText: context.t('bible.searchHintRef'),
                      hintStyle: TextStyle(color: p.muted),
                      prefixIcon: Icon(Icons.search, color: p.muted),
                      suffixIcon: IconButton(
                        tooltip: context.t('bible.search'),
                        onPressed: () => _cubit.search(_input.text),
                        icon: DirectionalIcon(Icons.arrow_forward, color: AppColors.gold),
                      ),
                      filled: true,
                      fillColor: p.dark ? p.surface : AppColors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: BlocBuilder<BibleSearchCubit, SearchState>(
                    bloc: _cubit,
                    builder: (context, s) {
                      if (s.loading) {
                        return Center(
                          child: const SkeletonScreen(),
                        );
                      }
                      if (s.failure != null) {
                        return failureView(
                          context,
                          s.failure,
                          () => _cubit.search(s.query),
                        );
                      }
                      if (s.query.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              context.t('bible.searchPrompt'),
                              style: AppText.bodyMuted.copyWith(color: p.muted),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        );
                      }
                      if (s.hits.isEmpty) {
                        return Center(
                          child: Text(
                            context.t('bible.noResults'),
                            style: AppText.bodyMuted.copyWith(color: p.muted),
                          ),
                        );
                      }
                      final capped =
                          s.hits.length >= maxBibleSearchHits;
                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: s.hits.length + (capped ? 1 : 0),
                        itemBuilder: (_, i) {
                          if (i == s.hits.length) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                context.t('bible.resultsCapped', {
                                  'n': context.l10n.number(s.hits.length),
                                }),
                                style: AppText.caption.copyWith(color: p.muted),
                                textAlign: TextAlign.center,
                              ),
                            );
                          }
                          final h = s.hits[i];
                          return _BCard(
                            margin: const EdgeInsets.only(bottom: 8),
                            onTap: () => context.push(
                              AppRoutes.bibleChapter(
                                h.ref.bookCode,
                                h.ref.chapter,
                                verse: h.ref.verse,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _refLabel(context, h.ref, _books),
                                  style: AppText.h3.copyWith(color: p.text),
                                ),
                                const SizedBox(height: 4),
                                Directionality(
                                  textDirection: TextDirection.rtl,
                                  child: Text(
                                    h.text,
                                    style: AppText.body.copyWith(
                                      height: 1.7,
                                      color: p.text,
                                    ),
                                    maxLines: 4,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class BibleBookmarksPage extends StatefulWidget {
  const BibleBookmarksPage({super.key});

  @override
  State<BibleBookmarksPage> createState() => _BibleBookmarksPageState();
}

class _BibleBookmarksPageState extends State<BibleBookmarksPage> {
  Map<String, BibleBook> _books = {};

  @override
  void initState() {
    super.initState();
    _repo.home('_').then((r) {
      final h = r.valueOrNull;
      if (h != null && mounted) {
        setState(() => _books = {for (final b in h.books) b.code: b});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return _BibleScope(
      providers: [
        BlocProvider<BookmarksCubit>(
          create: (c) => BookmarksCubit(userId: c.me.id, repo: _repo)..load(),
        ),
      ],
      builder: (context) {
        final p = BiblePalette.watch(context);
        return SaleebPage(
          title: context.t('bible.bookmarks'),
          onBack: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.bibleHome),
          trailing: const _ThemeToggle(),
          child: _BibleBody(
            child: _BibleAsync<BookmarksCubit, List<Bookmark>>(
              isEmpty: (d) => d.isEmpty,
              emptyTitle: context.t('bible.noBookmarks'),
              builder: (context, list) => ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final b = list[i];
                  return FadeSlideIn(
                    index: i,
                    child: _BCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      onTap: () => context.push(
                        AppRoutes.bibleChapter(
                          b.ref.bookCode,
                          b.ref.chapter,
                          verse: b.ref.verse,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _refLabel(context, b.ref, _books),
                                  style: AppText.h3.copyWith(color: p.text),
                                ),
                                if (b.text.isNotEmpty)
                                  Directionality(
                                    textDirection: TextDirection.rtl,
                                    child: Text(
                                      b.text,
                                      style: AppText.body.copyWith(
                                        height: 1.7,
                                        color: p.text,
                                      ),
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: context.t('common.delete'),
                            onPressed: () =>
                                context.read<BookmarksCubit>().remove(b.ref),
                            icon: Icon(
                              Icons.bookmark_remove_outlined,
                              color: p.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

double _bookFont(String label) {
  if (label.contains(' ')) return 14;
  if (label.length > 13) return 11;
  if (label.length > 9) return 12.5;
  return 14;
}
