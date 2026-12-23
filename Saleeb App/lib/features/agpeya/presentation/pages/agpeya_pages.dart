import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/performance/lifecycle_timer.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_background.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/agpeya/domain/agpeya_domain.dart';
import 'package:saleeb_app/features/agpeya/presentation/cubit/agpeya_reading_cubit.dart';

/// Source of "now" for the smart header (UTC). Tests replace it.
DateTime Function() agpeyaNow = () => DateTime.now().toUtc();

/// Hours + the configurable day plan, loaded together.
class AgpeyaHome {
  const AgpeyaHome(this.hours, this.schedule);

  final List<AgpeyaHour> hours;
  final AgpeyaSchedule schedule;
}

class HoursCubit extends AsyncCubit<AgpeyaHome> {
  HoursCubit(this.repo);

  final AgpeyaRepository repo;

  @override
  Future<Result<AgpeyaHome>> fetch() async {
    final h = await repo.hours();
    final list = h.valueOrNull;
    if (list == null) return Result.err(h.failureOrNull!);
    final s = (await repo.schedule()).valueOrNull ?? AgpeyaSchedule.standard();
    return Result.ok(AgpeyaHome(list, s));
  }
}

class PrayerCubit extends AsyncCubit<AgpeyaPrayer> {
  PrayerCubit(this.repo, this.hourId);

  final AgpeyaRepository repo;
  final String hourId;

  @override
  Future<Result<AgpeyaPrayer>> fetch() => repo.prayer(hourId);
}

IconData _icon(String id) => switch (id) {
  'prime' => Icons.wb_twilight_rounded,
  'terce' => Icons.wb_sunny_outlined,
  'sext' => Icons.light_mode_rounded,
  'none' => Icons.wb_sunny_rounded,
  'vespers' => Icons.wb_twilight,
  'compline' => Icons.bedtime_outlined,
  'midnight' => Icons.nightlight_round,
  'veil' => Icons.church_outlined,
  _ => Icons.access_time_rounded,
};

/// Suggested hour id for "now" in Cairo.
String? _suggested(AgpeyaSchedule s) {
  final t = cairoWallClock(agpeyaNow());
  return s.suggestedHourId(t.hour, t.minute);
}

// ───────────────────────── shared look ─────────────────────────
//
// The Agpeya uses the same pieces as every other inner screen: the curved wine
// header (SaleebHeader), the season gradient (AppBackground) and the cream
// SaleebCard. Content never grows wider than [_kMaxWidth].

const double _kMaxWidth = 760;
const double _kHomeMaxWidth = 880;

/// Centers [child] and limits its width on tablets and the web.
class _Centered extends StatelessWidget {
  const _Centered({required this.child, this.maxWidth = _kMaxWidth});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

// ───────────────────────── home ─────────────────────────

class AgpeyaPage extends StatefulWidget {
  const AgpeyaPage({super.key});

  @override
  State<AgpeyaPage> createState() => _AgpeyaPageState();
}

class _AgpeyaPageState extends State<AgpeyaPage> {
  LifecyclePeriodicTimer? _tick;

  @override
  void initState() {
    super.initState();
    // Re-evaluate the suggested hour while the page stays open (hour boundaries).
    _tick = LifecyclePeriodicTimer(
      interval: const Duration(seconds: 60),
      onTick: () {
        if (mounted) setState(() {});
      },
    );
  }

  @override
  void dispose() {
    _tick?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HoursCubit(sl<AgpeyaRepository>())..load(),
      child: SaleebPage(
        title: context.t('agpeya.title'),
        subtitle: context.t('agpeya.subtitle'),
        onBack: context.backOrHome,
        child: BlocBuilder<HoursCubit, AsyncState<AgpeyaHome>>(
          builder: (context, state) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: [
                _Centered(
                  maxWidth: _kHomeMaxWidth,
                  child: switch (state.status) {
                    LoadStatus.success => _HomeBody(
                      home: state.data!,
                      suggestedId: _suggested(state.data!.schedule),
                    ),
                    LoadStatus.failure => _Message(
                      text: context.t('state.errorMsg'),
                      action: context.t('common.retry'),
                      onAction: () => context.read<HoursCubit>().load(),
                    ),
                    _ => const SkeletonScreen(),
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: AppColors.textDark),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            child: Text(action!, style: TextStyle(color: AppColors.wine)),
          ),
      ],
    ),
  );
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({required this.home, required this.suggestedId});

  final AgpeyaHome home;
  final String? suggestedId;

  @override
  Widget build(BuildContext context) {
    final hours = home.hours;
    final grid = hours
        .where((h) => h.id != 'midnight' && h.id != 'veil')
        .toList();
    final midnight = hours.where((h) => h.id == 'midnight').firstOrNull;
    final others = hours.where((h) => h.id == 'veil').toList();
    final suggested = hours.where((h) => h.id == suggestedId).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (suggested != null) ...[
          _SuggestedHeader(hour: suggested),
          const SizedBox(height: 16),
        ],
        LayoutBuilder(
          builder: (context, c) {
            // 2 columns on phones, 3 on tablets / web: every card has the same size.
            final cols = c.maxWidth >= 540 ? 3 : 2;
            const gap = 12.0;
            final w = (c.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(
              alignment: WrapAlignment.center,
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final h in grid)
                  SizedBox(
                    width: w,
                    height: _kCardHeight,
                    child: _HourCard(hour: h, suggested: h.id == suggestedId),
                  ),
              ],
            );
          },
        ),
        if (midnight != null) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: _kWideCardHeight,
            child: _HourCard(
              hour: midnight,
              suggested: midnight.id == suggestedId,
              wide: true,
            ),
          ),
        ],
        if (others.isNotEmpty) ...[
          const SizedBox(height: 22),
          Text(
            context.t('agpeya.otherPrayers'),
            textAlign: TextAlign.center,
            style: AppText.h3.copyWith(color: AppColors.textDark),
          ),
          const SizedBox(height: 10),
          for (final h in others)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SizedBox(
                height: _kWideCardHeight,
                child: _HourCard(hour: h, suggested: false, wide: true),
              ),
            ),
          const _OtherPrayersEntry(),
        ],
        if (!hours.any((h) => h.hasText)) ...[
          const SizedBox(height: 16),
          SaleebCard(
            borderColor: AppColors.warning,
            child: Text(
              context.t('content.missing.agpeya'),
              style: AppText.body.copyWith(color: AppColors.textDark),
            ),
          ),
        ],
      ],
    );
  }
}

const double _kCardHeight = 152;
const double _kWideCardHeight = 92;

class _OtherPrayersEntry extends StatelessWidget {
  const _OtherPrayersEntry();

  @override
  Widget build(BuildContext context) => SaleebCard(
    borderColor: AppColors.gold,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    onTap: () => context.push(AppRoutes.agpeyaOtherPrayers),
    child: Row(
      children: [
        const _IconBadge(hourId: 'veil', size: 48),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.t('agpeya.otherPrayers.browse'),
                style: AppText.h3.copyWith(color: AppColors.textDark),
              ),
              const SizedBox(height: 3),
              Text(
                context.t('agpeya.otherPrayers.count'),
                style: AppText.caption.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        DirectionalIcon(Icons.chevron_right, color: AppColors.wine),
      ],
    ),
  );
}

/// Round badge with the hour's icon: the same size and position on every card.
class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.hourId, this.size = 56});

  final String hourId;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.blush,
      border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
    ),
    child: Icon(_icon(hourId), size: size * 0.52, color: AppColors.wine),
  );
}

/// Hour title and its traditional time, in the app language only.
class _Names extends StatelessWidget {
  const _Names({required this.hour});

  final AgpeyaHour hour;

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final time = clockLabel(hour.time, arabic: ar);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            hour.title(ar),
            textAlign: TextAlign.center,
            style: AppText.h3.copyWith(color: AppColors.textDark),
          ),
        ),
        if (time.isNotEmpty) ...[
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              time,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: AppColors.textMuted),
            ),
          ),
        ],
      ],
    );
  }
}

/// "Time for the X" card, in the app language only; the suggestion never blocks
/// opening another hour.
class _SuggestedHeader extends StatelessWidget {
  const _SuggestedHeader({required this.hour});

  final AgpeyaHour hour;

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final phrase = context.t('agpeya.timeFor', {'hour': hour.title(ar)});
    final time = clockLabel(hour.time, arabic: ar);
    return Semantics(
      container: true,
      label: phrase,
      child: SaleebCard(
        borderColor: AppColors.gold,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        onTap: () => context.push(AppRoutes.agpeyaHour(hour.id)),
        child: Row(
          children: [
            _IconBadge(hourId: hour.id, size: 60),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                children: [
                  Text(
                    phrase,
                    textAlign: TextAlign.center,
                    style: AppText.h3.copyWith(color: AppColors.textDark),
                  ),
                  if (time.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 16,
                            color: AppColors.wine,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              time,
                              style: AppText.caption.copyWith(
                                color: AppColors.textDark,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            DirectionalIcon(
              Icons.chevron_right,
              color: AppColors.wine,
            ),
          ],
        ),
      ),
    );
  }
}

class _HourCard extends StatelessWidget {
  const _HourCard({
    required this.hour,
    required this.suggested,
    this.wide = false,
  });

  final AgpeyaHour hour;
  final bool suggested;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final content = wide
        ? Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _IconBadge(hourId: hour.id, size: 48),
              const SizedBox(width: 14),
              Flexible(child: _Names(hour: hour)),
            ],
          )
        : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _IconBadge(hourId: hour.id),
              const SizedBox(height: 10),
              _Names(hour: hour),
            ],
          );
    return Semantics(
      button: true,
      selected: suggested,
      label: hour.title(context.isArabic),
      child: SaleebCard(
        padding: EdgeInsets.zero,
        borderColor: suggested ? AppColors.gold : null,
        onTap: () => context.push(AppRoutes.agpeyaHour(hour.id)),
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                child: Center(child: content),
              ),
            ),
            if (suggested)
              PositionedDirectional(
                top: 0,
                end: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppColors.goldGradient,
                    borderRadius: const BorderRadiusDirectional.only(
                      bottomStart: Radius.circular(14),
                      topEnd: Radius.circular(21),
                    ),
                  ),
                  child: Text(
                    context.t('agpeya.now'),
                    style: AppText.caption.copyWith(
                      color: AppColors.textDark,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── reader ─────────────────────────

class AgpeyaHourPage extends StatelessWidget {
  const AgpeyaHourPage({required this.hourId, super.key});

  final String hourId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<HoursCubit>(
          create: (_) => HoursCubit(sl<AgpeyaRepository>())..load(),
        ),
        BlocProvider<PrayerCubit>(
          create: (_) => PrayerCubit(sl<AgpeyaRepository>(), hourId)..load(),
        ),
        BlocProvider<AgpeyaReadingCubit>(
          create: (_) => AgpeyaReadingCubit(storage: sl<LocalStorage>()),
        ),
      ],
      child: _Reader(hourId: hourId, key: ValueKey(hourId)),
    );
  }
}

class _Reader extends StatefulWidget {
  const _Reader({required this.hourId, super.key});

  final String hourId;

  @override
  State<_Reader> createState() => _ReaderState();
}

/// One page of the reader: a prayer (a titled section plus the untitled parts that
/// continue it). Only the open page (and its neighbours) is ever built, so even
/// the 138-section Midnight hour opens and switches instantly.
class _Page {
  const _Page(this.start, this.end);

  final int start; // first section index
  final int end; // one past the last section index

  bool contains(int i) => i >= start && i < end;
}

List<_Page> _pagesOf(List<AgpeyaSection> sections, bool arabicUi) {
  final starts = <int>[];
  for (var i = 0; i < sections.length; i++) {
    if (sections[i].title.trim().isNotEmpty) starts.add(i);
  }
  if (starts.isEmpty) {
    return sections.isEmpty ? const [] : [_Page(0, sections.length)];
  }
  starts[0] = 0; // text before the first title belongs to the first prayer
  final pages = <_Page>[];
  for (var k = 0; k < starts.length; k++) {
    final end = k + 1 < starts.length ? starts[k + 1] : sections.length;
    final visible = [
      for (var i = starts[k]; i < end; i++) sections[i].textFor(arabicUi),
    ].any((t) => t != null);
    if (visible) pages.add(_Page(starts[k], end));
  }
  return pages;
}

class _ReaderState extends State<_Reader> {
  int _service = 1;
  int _page = 0;
  final _pc = PageController();

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _go(String id) => context.pushReplacement(AppRoutes.agpeyaHour(id));

  void _setService(int s) {
    setState(() {
      _service = s;
      _page = 0;
    });
    if (_pc.hasClients) _pc.jumpToPage(0);
  }

  void _toPage(int i) {
    if (!_pc.hasClients || i == _page) return;
    if ((i - _page).abs() > 1) {
      _pc.jumpToPage(i); // far jump: no animation through dozens of pages
    } else {
      _pc.animateToPage(
        i,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HoursCubit>().state.data;
    final hours = home?.hours ?? const <AgpeyaHour>[];
    final hour = hours.where((h) => h.id == widget.hourId).firstOrNull;
    final suggestedId = home == null ? null : _suggested(home.schedule);
    final nb = neighbours(hours, widget.hourId);
    final ar = context.isArabic;
    final pstate = context.watch<PrayerCubit>().state;
    final prayer = pstate.status == LoadStatus.success ? pstate.data : null;

    final services = prayer?.hour.services ?? 1;
    final sections = prayer == null
        ? const <AgpeyaSection>[]
        : [
            for (final s in prayer.sections)
              if (s.service == null || services <= 1 || s.service == _service)
                s,
          ];
    final pages = _pagesOf(sections, ar);
    final page = pages.isEmpty ? 0 : _page.clamp(0, pages.length - 1);
    final menu = buildAgpeyaMenu(sections);
    final cur = pages.isEmpty ? null : pages[page];
    // the menu row of the open prayer
    final selected = cur == null
        ? null
        : menu
              .where((e) => e.index != null && cur.contains(e.index!))
              .firstOrNull
              ?.index;

    final Widget body = switch (pstate.status) {
      LoadStatus.success =>
        pages.isEmpty
            ? const SizedBox.shrink()
            : PageView.builder(
                controller: _pc,
                itemCount: pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => _PrayerPage(
                  sections: sections.sublist(pages[i].start, pages[i].end),
                  footer: i == pages.length - 1
                      ? _EndOfHour(
                          hasSource: prayer!.source.isNotEmpty,
                          previous: nb.previous,
                          next: nb.next,
                          onGo: _go,
                        )
                      : null,
                ),
              ),
      LoadStatus.failure => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _MissingCard(
            failure: pstate.failure,
            onRetry: () => context.read<PrayerCubit>().load(),
          ),
        ],
      ),
      _ => const SkeletonScreen(),
    };

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: AppBackground(
        child: Column(
          children: [
            _TopBar(
              title: hour?.title(ar) ?? context.t('agpeya.title'),
              onBack: () => context.canPop()
                  ? context.pop()
                  : context.go(AppRoutes.agpeya),
              trailing: const _PrayerFontControls(),
            ),
            if (hours.isNotEmpty)
              _Centered(
                child: _HourStrip(
                  hours: hours,
                  currentId: widget.hourId,
                  suggestedId: suggestedId,
                  onSelect: _go,
                ),
              ),
            if (services > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    for (var i = 1; i <= services; i++)
                      ChoiceChip(
                        selected: _service == i,
                        showCheckmark: false,
                        label: Text(
                          context.t('agpeya.service', {
                            'n': context.l10n.number(i),
                          }),
                        ),
                        selectedColor: AppColors.wine,
                        backgroundColor: AppColors.ivory,
                        side: BorderSide(
                          color: AppColors.gold.withValues(alpha: 0.5),
                        ),
                        labelStyle: AppText.caption.copyWith(
                          color: _service == i
                              ? AppColors.white
                              : AppColors.textDark,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: (_) => _setService(i),
                      ),
                  ],
                ),
              ),
            if (menu.isNotEmpty && selected != null)
              _NavMenu(
                menu: menu,
                sections: sections,
                selected: selected,
                onItem: (i) {
                  final k = pages.indexWhere((p) => p.contains(i));
                  if (k >= 0) _toPage(k);
                },
              ),
            Expanded(child: _Centered(child: body)),
            if (pages.length > 1)
              _PrayerArrows(
                hasPrevious: page > 0,
                hasNext: page < pages.length - 1,
                onPrevious: () => _toPage(page - 1),
                onNext: () => _toPage(page + 1),
              ),
          ],
        ),
      ),
    );
  }
}

/// Compact top bar in the app's wine style (the full curved header would eat the screen).
class _PrayerFontControls extends StatelessWidget {
  const _PrayerFontControls();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<AgpeyaReadingCubit, double>(
        builder: (context, size) {
          final cubit = context.read<AgpeyaReadingCubit>();
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: context.t('agpeya.fontDecrease'),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 40,
                  height: 40,
                ),
                onPressed: size > AgpeyaReadingCubit.minFontSize
                    ? cubit.decrease
                    : null,
                icon: Icon(
                  Icons.text_decrease,
                  color: AppColors.gold,
                  size: 21,
                ),
              ),
              IconButton(
                tooltip: context.t('agpeya.fontIncrease'),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 40,
                  height: 40,
                ),
                onPressed: size < AgpeyaReadingCubit.maxFontSize
                    ? cubit.increase
                    : null,
                icon: Icon(
                  Icons.text_increase,
                  color: AppColors.gold,
                  size: 21,
                ),
              ),
            ],
          );
        },
      );
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.onBack, this.trailing});

  final String title;
  final VoidCallback onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.wineGradient,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top + 6,
        bottom: 10,
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Material(
            color: AppColors.ivory,
            shape: const CircleBorder(),
            elevation: 2,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onBack,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: DirectionalIcon(
                  Icons.arrow_back_rounded,
                  color: AppColors.wine,
                  size: 22,
                ),
              ),
            ),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.h2.copyWith(color: AppColors.white),
            ),
          ),
          SizedBox(
            width: 88,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: trailing ?? const SizedBox(width: 52),
            ),
          ),
        ],
      ),
    );
  }
}

/// Previous / next prayer: the quick way to read on without touching the menu.
class _PrayerArrows extends StatelessWidget {
  const _PrayerArrows({
    required this.hasPrevious,
    required this.hasNext,
    required this.onPrevious,
    required this.onNext,
  });

  final bool hasPrevious;
  final bool hasNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    Widget btn(String label, IconData icon, bool leading, VoidCallback? tap) =>
        Expanded(
          child: TextButton(
            onPressed: tap,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.wine,
              disabledForegroundColor: AppColors.textMuted.withValues(
                alpha: 0.4,
              ),
              minimumSize: const Size.fromHeight(48),
              textStyle: AppText.body.copyWith(fontWeight: FontWeight.bold),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading) DirectionalIcon(icon),
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
                if (!leading) DirectionalIcon(icon),
              ],
            ),
          ),
        );
    return SafeArea(
      top: false,
      child: _Centered(
        child: Row(
          children: [
            btn(
              context.t('agpeya.prevPrayer'),
              Icons.chevron_left,
              true,
              hasPrevious ? onPrevious : null,
            ),
            btn(
              context.t('agpeya.nextPrayer'),
              Icons.chevron_right,
              false,
              hasNext ? onNext : null,
            ),
          ],
        ),
      ),
    );
  }
}

String _groupLabel(BuildContext context, AgpeyaGroup g) =>
    context.t('agpeya.grp.${g.name}');

/// The ONE dropdown: every prayer of the hour in its own order, with headings and
/// indentation for runs of neighbours (the psalms...). The open prayer is marked.
class _NavMenu extends StatelessWidget {
  const _NavMenu({
    required this.menu,
    required this.sections,
    required this.selected,
    required this.onItem,
  });

  final List<AgpeyaMenuEntry> menu;
  final List<AgpeyaSection> sections;
  final int selected;
  final ValueChanged<int> onItem;

  @override
  Widget build(BuildContext context) {
    final arabicUi = context.isArabic;
    // Rows are keyed by position in the menu (headings have no prayer index).
    final selectedRow = menu.indexWhere((e) => e.index == selected);
    String labelOf(AgpeyaMenuEntry e) => e.isHeading
        ? _groupLabel(context, e.kind)
        : sections[e.index!].titleFor(arabicUi);
    TextDirection dirOf(AgpeyaMenuEntry e) => e.isHeading
        ? Directionality.of(context)
        : (sections[e.index!].isArabic &&
                  (arabicUi || sections[e.index!].titleEn.isEmpty)
              ? TextDirection.rtl
              : TextDirection.ltr);

    final items = <DropdownMenuItem<int>>[
      for (var r = 0; r < menu.length; r++)
        DropdownMenuItem<int>(
          value: r,
          enabled: !menu[r].isHeading,
          child: menu[r].isHeading
              ? Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.blush,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    labelOf(menu[r]),
                    style: AppText.caption.copyWith(
                      color: AppColors.wine,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              : Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: menu[r].indented ? 18 : 0,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          labelOf(menu[r]),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textDirection: dirOf(menu[r]),
                          textAlign: TextAlign.start,
                          style: AppText.body.copyWith(
                            color: r == selectedRow
                                ? AppColors.wine
                                : AppColors.textDark,
                            fontWeight: r == selectedRow
                                ? FontWeight.w800
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                      if (r == selectedRow)
                        Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: AppColors.wine,
                        ),
                    ],
                  ),
                ),
        ),
    ];
    final radius = BorderRadius.circular(16);
    OutlineInputBorder border() => OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: AppColors.gold.withValues(alpha: 0.6)),
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: _Centered(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: SizedBox(
            height: 60,
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: context.t('agpeya.jumpTo'),
                labelStyle: AppText.caption.copyWith(
                  color: AppColors.wine,
                  fontWeight: FontWeight.bold,
                ),
                prefixIcon: Icon(
                  Icons.format_list_bulleted_rounded,
                  color: AppColors.wine,
                  size: 20,
                ),
                filled: true,
                fillColor: AppColors.ivory,
                contentPadding: const EdgeInsetsDirectional.fromSTEB(
                  0,
                  8,
                  12,
                  8,
                ),
                enabledBorder: border(),
                border: border(),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: selectedRow < 0 ? null : selectedRow,
                  isExpanded: true,
                  isDense: true,
                  itemHeight: null,
                  menuMaxHeight: MediaQuery.sizeOf(context).height * 0.6,
                  borderRadius: radius,
                  dropdownColor: AppColors.ivory,
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColors.wine,
                  ),
                  items: items,
                  selectedItemBuilder: (_) => [
                    for (final e in menu)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: e.isHeading
                            ? const SizedBox.shrink()
                            : Text(
                                labelOf(e),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textDirection: dirOf(e),
                                style: AppText.body.copyWith(
                                  color: AppColors.textDark,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                  ],
                  onChanged: (r) {
                    if (r != null && menu[r].index != null) {
                      onItem(menu[r].index!);
                    }
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.label,
    required this.hourName,
    required this.icon,
    required this.leading,
    required this.onTap,
  });

  final String label;
  final String? hourName;
  final IconData icon;
  final bool leading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = onTap == null
        ? AppColors.textMuted.withValues(alpha: 0.5)
        : AppColors.wine;
    return TextButton(
      onPressed: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading) Icon(icon, color: color),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(label, style: AppText.caption.copyWith(color: color)),
                  if (hourName != null)
                    Text(
                      hourName!,
                      style: AppText.body.copyWith(
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (!leading) Icon(icon, color: color),
        ],
      ),
    );
  }
}

/// Horizontal strip with every hour, so the reader can jump between hours
/// without going back home. Scrolls itself to the open hour.
class _HourStrip extends StatefulWidget {
  const _HourStrip({
    required this.hours,
    required this.currentId,
    required this.suggestedId,
    required this.onSelect,
  });

  final List<AgpeyaHour> hours;
  final String currentId;
  final String? suggestedId;
  final ValueChanged<String> onSelect;

  @override
  State<_HourStrip> createState() => _HourStripState();
}

class _HourStripState extends State<_HourStrip> {
  final _currentKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _currentKey.currentContext;
      if (ctx != null && mounted) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.5,
          duration: const Duration(milliseconds: 250),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          for (final h in widget.hours)
            Padding(
              key: h.id == widget.currentId ? _currentKey : null,
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Semantics(
                button: true,
                selected: h.id == widget.currentId,
                label: h.title(ar),
                child: ChoiceChip(
                  selected: h.id == widget.currentId,
                  showCheckmark: false,
                  avatar: h.id == widget.suggestedId
                      ? Icon(Icons.circle, size: 10, color: AppColors.gold)
                      : null,
                  label: Text(
                    h.name(ar),
                    softWrap: false,
                    overflow: TextOverflow.visible,
                  ),
                  labelPadding: const EdgeInsets.symmetric(horizontal: 12),
                  labelStyle: AppText.caption.copyWith(
                    color: h.id == widget.currentId
                        ? AppColors.white
                        : AppColors.textDark,
                    fontWeight: FontWeight.bold,
                  ),
                  selectedColor: AppColors.wine,
                  backgroundColor: AppColors.ivory,
                  side: BorderSide(
                    color: AppColors.gold.withValues(alpha: 0.5),
                  ),
                  onSelected: (_) =>
                      h.id == widget.currentId ? null : widget.onSelect(h.id),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Shown while the authorised text has not been installed (never invents text).
class _MissingCard extends StatelessWidget {
  const _MissingCard({required this.failure, required this.onRetry});

  final Failure? failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final missing = failure is ContentMissingFailure;
    return SaleebCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Icon(Icons.menu_book_outlined, size: 40, color: AppColors.wine),
          const SizedBox(height: 10),
          Text(
            missing
                ? context.t('content.missing.agpeya')
                : context.t('state.errorMsg'),
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(
              color: AppColors.textDark,
              height: 1.7,
            ),
          ),
          if (!missing)
            TextButton(
              onPressed: onRetry,
              child: Text(context.t('common.retry')),
            ),
        ],
      ),
    );
  }
}

class _PrayerPage extends StatelessWidget {
  const _PrayerPage({required this.sections, this.footer});

  final List<AgpeyaSection> sections;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    // The text is exactly what the content file contains: shown as is, no rewriting.
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        for (final s in sections) _SectionCard(section: s),
        ?footer,
      ],
    );
  }
}

/// After the last prayer of an hour: the source line and the previous / next hour.
class _EndOfHour extends StatelessWidget {
  const _EndOfHour({
    required this.hasSource,
    required this.previous,
    required this.next,
    required this.onGo,
  });

  final bool hasSource;
  final AgpeyaHour? previous;
  final AgpeyaHour? next;
  final ValueChanged<String> onGo;

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    return Column(
      children: [
        if (hasSource)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Text(
              context.t('agpeya.source'),
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: AppColors.textMuted),
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: _NavButton(
                label: context.t('agpeya.prevHour'),
                hourName: previous?.name(ar),
                icon: Icons.chevron_left,
                leading: true,
                onTap: previous == null ? null : () => onGo(previous!.id),
              ),
            ),
            Flexible(
              child: _NavButton(
                label: context.t('agpeya.nextHour'),
                hourName: next?.name(ar),
                icon: Icons.chevron_right,
                leading: false,
                onTap: next == null ? null : () => onGo(next!.id),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.section});

  final AgpeyaSection section;

  @override
  Widget build(BuildContext context) {
    final s = section;
    final arabicUi = context.isArabic;
    final fontSize = context.select<AgpeyaReadingCubit, double>((c) => c.state);
    final paragraphs = s.textFor(arabicUi);
    if (paragraphs == null) return const SizedBox.shrink(); // fragment the source has no text for in this language
    final rtl = s.isRtlFor(arabicUi);
    final title = s.titleFor(arabicUi);
    // Arabic text is right-to-left, English left-to-right, whatever the language of the app chrome.
    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: SaleebCard(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title.isNotEmpty) ...[
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppText.h2.copyWith(color: AppColors.wine),
              ),
              Divider(color: AppColors.gold.withValues(alpha: 0.5), height: 24),
            ],
            for (final para in paragraphs)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: SelectableText(
                  para,
                  textAlign: TextAlign.start,
                  style: AppText.body.copyWith(
                    height: rtl ? 2.0 : 1.7,
                    fontSize: rtl ? fontSize : fontSize * 0.85,
                    color: AppColors.textDark,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
