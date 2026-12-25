import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/media/media_models.dart';
import 'package:saleeb_app/core/media/media_selector.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';
import 'package:saleeb_app/features/family_content/domain/content_access.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart' show CairoTime;
import 'package:saleeb_app/features/home_config/domain/home_routes.dart';
import 'package:saleeb_app/features/home_config/presentation/promo_carousel.dart';
import 'package:saleeb_app/features/seasons/domain/season_repository.dart';
import 'package:saleeb_app/features/shop/domain/shop_core.dart' show ShopOffer;
import 'package:saleeb_app/features/shop/domain/shop_repository.dart';
import 'package:saleeb_app/features/home_config/domain/home_config.dart';
import 'package:saleeb_app/features/family_content/domain/daily_verse.dart';
import 'package:saleeb_app/features/home/domain/entities/student_home.dart';
import 'package:saleeb_app/features/home_config/domain/home_config_repository.dart';
import 'package:saleeb_app/features/home_config/presentation/home_config_cubit.dart';
import 'package:saleeb_app/features/home_config/presentation/home_presets.dart';
import 'package:saleeb_app/features/home_config/presentation/home_sections_view.dart';

const _typeIcons = <HomeSectionType, IconData>{
  HomeSectionType.verse: Icons.menu_book_outlined,
  HomeSectionType.nextMeeting: Icons.calendar_month_outlined,
  HomeSectionType.announcements: Icons.campaign_outlined,
  HomeSectionType.shortcuts: Icons.apps_rounded,
  HomeSectionType.banner: Icons.panorama_outlined,
  HomeSectionType.promoCards: Icons.view_carousel_outlined,
  HomeSectionType.featured: Icons.star_outline_rounded,
  HomeSectionType.custom: Icons.dashboard_customize_outlined,
  HomeSectionType.offers: Icons.local_offer_outlined,
  HomeSectionType.events: Icons.event_outlined,
  HomeSectionType.competitions: Icons.emoji_events_outlined,
  HomeSectionType.wheel: Icons.casino_outlined,
  HomeSectionType.bibleReading: Icons.menu_book_outlined,
  HomeSectionType.agpeya: Icons.volunteer_activism_outlined,
  HomeSectionType.community: Icons.groups_outlined,
  HomeSectionType.products: Icons.shopping_bag_outlined,
  HomeSectionType.seasonBanner: Icons.auto_awesome_rounded,
};

bool _hasItems(HomeSectionType t) => homeItemTypes.contains(t);

const _audiences = ['student', 'servant', 'assistant_secretary', 'secretary', 'admin'];

/// Admin: manage the sections of the home page (order, visibility, content),
/// preview the result and publish it.
class DashHomePage extends StatefulWidget {
  const DashHomePage({super.key, required this.familyId, this.types});

  /// The family whose layout is edited. Every repository call is scoped to it.
  final String familyId;

  /// Show only these section types (Announcements / Featured screens). The
  /// layout is still saved whole; reordering is left to the Layout screen.
  final Set<HomeSectionType>? types;

  @override
  State<DashHomePage> createState() => _DashHomePageState();
}

class _DashHomePageState extends State<DashHomePage> {
  final _repo = sl<HomeConfigRepository>();
  HomeConfig? _cfg;
  bool _changes = false;
  bool _busy = false;
  Failure? _loadErr;

  /// Hiding a control is only convenience: the repository re-checks every save.
  bool _can(String action) => sl<FamilyContentAccess>().can(context.me, homeModule, action, widget.familyId);

  bool _canEditSection(HomeSection s) => switch (s.type) {
    HomeSectionType.banner => _can('manage_banners') || _can('manage_campaigns') || _can('edit') || _can('schedule'),
    HomeSectionType.offers => _can('manage_offers') || _can('schedule'),
    _ => _can('edit') || _can('schedule'),
  };

  bool get _canPublish => _can('publish') || _can('publish_banners');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await _repo.draft(context.me, widget.familyId);
    if (!mounted) return;
    setState(() {
      _cfg = r.valueOrNull?.config;
      _changes = r.valueOrNull?.hasChanges ?? false;
      _loadErr = r.failureOrNull;
    });
  }

  Future<void> _apply(HomeConfig next) async {
    final before = _cfg;
    setState(() {
      _cfg = next;
      _busy = true;
    });
    final r = await _repo.saveDraft(context.me, widget.familyId, next);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) {
      setState(() {
        _cfg = before;
        _busy = false;
      });
      await AppDialogs.failure(context, f);
      return;
    }
    final d = await _repo.draft(context.me, widget.familyId);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _changes = d.valueOrNull?.hasChanges ?? true;
    });
  }

  Future<void> _publish() async {
    if (!await AppDialogs.confirm(context, message: context.t('home.publishConfirm'), confirmLabel: context.t('home.publish'))) return;
    if (!mounted) return;
    final r = await _repo.publish(context.me, widget.familyId);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) {
      await AppDialogs.failure(context, f);
      return;
    }
    await sl<HomeConfigCubit>().load(context.me);
    if (!mounted) return;
    await _load();
    if (!mounted) return;
    await AppDialogs.success(context, message: context.t('home.published'));
  }

  Future<void> _history() async {
    final r = await _repo.history(context.me, widget.familyId);
    if (!mounted) return;
    final list = r.valueOrNull ?? const <HomePublication>[];
    final pick = await showDialog<HomePublication>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(ctx.t('home.history')),
        children: [
          if (list.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text(ctx.t('home.noHistory'), style: AppText.bodyMuted)),
          for (final p in list) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, p), child: ListTile(dense: true, leading: const Icon(Icons.restore_rounded), title: Text(CairoTime.format(p.at)), subtitle: Text(ctx.t('home.historyItem', {'n': '${p.config.sections.length}'})))),
        ],
      ),
    );
    if (pick == null || !mounted) return;
    final f = (await _repo.restoreToDraft(context.me, widget.familyId, pick.id)).failureOrNull;
    if (!mounted) return;
    if (f != null) return AppDialogs.failure(context, f);
    await _load();
  }

  Future<void> _discard() async {
    if (!await AppDialogs.confirm(context, destructive: true, message: context.t('home.discardConfirm'))) return;
    if (!mounted) return;
    final f = (await _repo.discardDraft(context.me, widget.familyId)).failureOrNull;
    if (!mounted) return;
    if (f != null) return AppDialogs.failure(context, f);
    await _load();
  }

  Future<void> _reset() async {
    if (!await AppDialogs.confirm(context, destructive: true, message: context.t('home.resetConfirm'))) return;
    if (!mounted) return;
    final f = (await _repo.resetToDefault(context.me, widget.familyId)).failureOrNull;
    if (!mounted) return;
    if (f != null) return AppDialogs.failure(context, f);
    await _load();
  }

  Future<void> _add() async {
    final type = await showDialog<HomeSectionType>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(ctx.t('home.pickType')),
        children: [
          for (final t in HomeSectionType.values.where((t) => widget.types == null || widget.types!.contains(t)))
            SimpleDialogOption(onPressed: () => Navigator.pop(ctx, t), child: ListTile(dense: true, leading: Icon(_typeIcons[t]), title: Text(ctx.t('home.type.${t.name}')), subtitle: Text(ctx.t('home.typeHint.${t.name}')))),
        ],
      ),
    );
    if (type == null || !mounted) return;
    final cfg = _cfg!;
    final fresh = HomeSection(id: cfg.newId(type.name), type: type, titleAr: '', titleEn: '');
    final saved = await showDialog<HomeSection>(context: context, builder: (_) => _SectionDialog(section: fresh, isNew: true, familyId: widget.familyId, can: _can));
    if (saved != null && mounted) await _apply(cfg.add(saved));
  }

  Future<void> _edit(HomeSection s) async {
    final saved = await showDialog<HomeSection>(context: context, builder: (_) => _SectionDialog(section: s, familyId: widget.familyId, can: _can));
    if (saved != null && mounted) await _apply(_cfg!.withSection(saved));
  }

  Future<void> _delete(HomeSection s) async {
    if (!await AppDialogs.confirm(context, destructive: true, message: context.t('home.deleteConfirm'), confirmLabel: context.t('common.delete'))) return;
    if (mounted) await _apply(_cfg!.remove(s.id));
  }

  Future<void> _preview() async {
    final me = context.me;
    final res = (await sl<DailyVerseRepository>().current(me, familyId: widget.familyId)).valueOrNull;
    if (!mounted) return;
    await showDialog<void>(context: context, builder: (_) => _PreviewDialog(config: _cfg!, data: homePreviewData(verse: res?.verse)));
  }

  String _name(HomeSection s) {
    final t = s.title(context.isArabic);
    return t.isEmpty ? context.t('home.type.${s.type.name}') : t;
  }

  Widget _tile(HomeConfig cfg, HomeSection s, int i, {bool reorder = true}) {
    final canMove = reorder && _can('reorder');
    return Container(
      key: ValueKey(s.id),
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(color: s.enabled ? AppColors.white : AppColors.lavender.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.lavender)),
      child: ListTile(
        leading: canMove ? ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_indicator_rounded)) : Icon(_typeIcons[s.type]),
        title: Text(_name(s), maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text([context.t('home.type.${s.type.name}'), if (_hasItems(s.type)) context.t('home.itemsCount', {'n': '${s.items.length}'}),
          if (s.type == HomeSectionType.offers) context.t('home.offersSummary', {'n': '${s.num_(HomeSettings.maxItems, 6)}'}), if (s.audience.isNotEmpty) s.audience.map((a) => context.t('role.$a')).join(context.t('common.listSeparator')), if (s.startsAt != null || s.endsAt != null) context.t('home.scheduled')].join(' · '), maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (canMove) IconButton(tooltip: context.t('home.moveUp'), icon: const Icon(Icons.arrow_upward_rounded, size: 20), onPressed: i == 0 ? null : () => _apply(cfg.move(i, i - 1))),
            if (canMove) IconButton(tooltip: context.t('home.moveDown'), icon: const Icon(Icons.arrow_downward_rounded, size: 20), onPressed: i == cfg.sections.length - 1 ? null : () => _apply(cfg.move(i, i + 1))),
            Switch(value: s.enabled, onChanged: _can('toggle') ? (v) => _apply(cfg.withSection(s.copyWith(enabled: v))) : null),
            if (_canEditSection(s)) IconButton(tooltip: context.t('common.edit'), icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(s)),
            if (_can('delete') && s.type != HomeSectionType.competitions) IconButton(tooltip: context.t('common.delete'), icon: const Icon(Icons.delete_outline), onPressed: () => _delete(s)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cfg = _cfg;
    final filter = widget.types;
    if (cfg == null) {
      if (_loadErr == null) return const SkeletonScreen();
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(AppDialogs.failureMessage(context, _loadErr!)), const SizedBox(height: 10), PrimaryButton(label: context.t('common.retry'), onPressed: _load)]));
    }
    return ListView(
      children: [
        Text(context.t('dash.m.home'), style: AppText.h1),
        Text(context.t('home.hint'), style: AppText.bodyMuted),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Pill(context.t(_changes ? 'home.unpublished' : 'home.upToDate'), color: _changes ? AppColors.gold : AppColors.success),
            if (_canPublish) PrimaryButton(label: context.t('home.publish'), icon: Icons.cloud_upload_outlined, dense: true, onPressed: _changes && !_busy ? _publish : null),
            if (_can('preview')) SecondaryButton(label: context.t('home.preview'), icon: Icons.visibility_outlined, onPressed: _preview),
            if (_can('add')) SecondaryButton(label: context.t('home.addSection'), icon: Icons.add_rounded, onPressed: _add),
            if (_changes && _can('edit')) SecondaryButton(label: context.t('home.discard'), icon: Icons.undo_rounded, onPressed: _discard),
            if (_can('manage_layout') && _can('edit')) SecondaryButton(label: context.t('home.history'), icon: Icons.history_rounded, onPressed: _history),
            if (_can('manage_layout') && _can('edit')) SecondaryButton(label: context.t('home.reset'), icon: Icons.restore_rounded, onPressed: _reset),
          ],
        ),
        const SizedBox(height: 14),
        Panel(
          title: '${context.t('home.sections')} (${cfg.sections.length})',
          padding: const EdgeInsets.all(8),
          child: cfg.sections.isEmpty
              ? Padding(padding: const EdgeInsets.all(16), child: Text(context.t('home.noSections'), style: AppText.bodyMuted))
              : filter != null
              ? Column(
                  children: [
                    for (final s in cfg.sections.where((s) => filter.contains(s.type))) _tile(cfg, s, cfg.sections.indexOf(s), reorder: false),
                  ],
                )
              : !_can('reorder')
              ? Column(children: [for (var i = 0; i < cfg.sections.length; i++) _tile(cfg, cfg.sections[i], i)])
              : ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  itemCount: cfg.sections.length,
                  onReorder: (a, b) => _apply(cfg.move(a, b > a ? b - 1 : b)),
                  itemBuilder: (context, i) => _tile(cfg, cfg.sections[i], i),
                ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _PreviewDialog extends StatefulWidget {
  const _PreviewDialog({required this.config, required this.data});

  final HomeConfig config;
  final StudentHomeData data;

  @override
  State<_PreviewDialog> createState() => _PreviewDialogState();
}

class _PreviewDialogState extends State<_PreviewDialog> {
  String _role = 'student';

  @override
  Widget build(BuildContext context) => Dialog(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 430, maxHeight: 760),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
            child: Row(
              children: [
                Expanded(child: Text(context.t('home.preview'), style: AppText.h2)),
                DropdownButton<String>(
                  value: _role,
                  items: [for (final a in _audiences) DropdownMenuItem(value: a, child: Text(context.t('role.$a')))],
                  onChanged: (v) => setState(() => _role = v ?? _role),
                ),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
          ),
          Expanded(
            child: Container(
              color: AppColors.cream,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: HomeSectionsView(config: widget.config, data: widget.data, roleId: _role, onNavigate: (_) {}),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

// ───────────────────────────── section editor ─────────────────────────────

class _SectionDialog extends StatefulWidget {
  const _SectionDialog({required this.section, required this.familyId, required this.can, this.isNew = false});

  final HomeSection section;
  final bool isNew;
  final String familyId;

  /// Whether the signed-in manager holds a home-page action in this family.
  final bool Function(String action) can;

  @override
  State<_SectionDialog> createState() => _SectionDialogState();
}

class _SectionDialogState extends State<_SectionDialog> {
  late HomeSection _s = widget.section;
  late final _tAr = TextEditingController(text: _s.titleAr);
  late final _tEn = TextEditingController(text: _s.titleEn);
  late final _dAr = TextEditingController(text: _s.descAr);
  late final _dEn = TextEditingController(text: _s.descEn);
  List<ShopOffer> _offers = const [];

  @override
  void initState() {
    super.initState();
    if (_s.type == HomeSectionType.offers && widget.can('manage_offers')) {
      // The Shop stays the source of truth: the picker lists the family's own offers.
      sl<ShopRepository>().offers(context.me, widget.familyId).then((r) {
        if (mounted) setState(() => _offers = r.valueOrNull ?? const []);
      });
    }
  }

  /// May the manager change this section's own content (not its schedule)?
  bool get _canBody => switch (_s.type) {
    HomeSectionType.banner => widget.can('manage_banners') || widget.can('manage_campaigns'),
    HomeSectionType.offers => widget.can('manage_offers'),
    _ => widget.can('edit'),
  };

  @override
  void dispose() {
    _tAr.dispose();
    _tEn.dispose();
    _dAr.dispose();
    _dEn.dispose();
    super.dispose();
  }

  HomeSection get _result => _s.copyWith(titleAr: _tAr.text.trim(), titleEn: _tEn.text.trim(), descAr: _dAr.text.trim(), descEn: _dEn.text.trim());

  Future<DateTime?> _pickDate(DateTime? initial) => pickCairoDateTime(context, initial);

  String _fmt(DateTime? d) => d == null ? context.t('home.noDate') : CairoTime.format(d);

  Future<void> _editItem([HomeItem? item]) async {
    final fresh = item ?? HomeItem(id: 'i${DateTime.now().microsecondsSinceEpoch}');
    final saved = await showDialog<HomeItem>(context: context, builder: (_) => _ItemDialog(item: fresh, type: _s.type, source: _s.source, can: widget.can));
    if (saved == null || !mounted) return;
    setState(() => _s = _s.copyWith(items: item == null ? [..._s.items, saved] : [for (final i in _s.items) i.id == saved.id ? saved : i]));
  }

  void _moveItem(int from, int to) {
    if (to < 0 || to >= _s.items.length) return;
    final l = [..._s.items];
    l.insert(to, l.removeAt(from));
    setState(() => _s = _s.copyWith(items: l));
  }

  Widget _carouselSettings(BuildContext context) {
    final iv = _s.num_(HomeSettings.intervalSec, 5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Text(context.t('home.carousel'), style: AppText.h3),
        SwitchListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(context.t('home.autoSlide')), value: _s.flag(HomeSettings.autoSlide, true), onChanged: (v) => setState(() => _s = _s.withSetting(HomeSettings.autoSlide, v))),
        Row(children: [
          Expanded(flex: 2, child: Text('${context.t('home.interval')}: ${context.l10n.number(iv)}s')),
          Expanded(flex: 3, child: Slider(min: 2, max: 15, divisions: 13, value: iv.toDouble().clamp(2, 15), onChanged: _s.flag(HomeSettings.autoSlide, true) ? (v) => setState(() => _s = _s.withSetting(HomeSettings.intervalSec, v.round())) : null)),
        ]),
        SwitchListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(context.t('home.dots')), value: _s.flag(HomeSettings.dots, true), onChanged: (v) => setState(() => _s = _s.withSetting(HomeSettings.dots, v))),
        SwitchListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(context.t('home.arrows')), value: _s.flag(HomeSettings.arrows, true), onChanged: (v) => setState(() => _s = _s.withSetting(HomeSettings.arrows, v))),
        DropdownButtonFormField<String>(
          initialValue: _s.str(HomeSettings.aspect, 'wide'),
          decoration: InputDecoration(labelText: context.t('home.aspect'), isDense: true, border: const OutlineInputBorder()),
          items: [for (final a in const ['wide', 'banner', 'card']) DropdownMenuItem(value: a, child: Text(context.t('home.aspect.$a')))],
          onChanged: (v) => setState(() => _s = _s.withSetting(HomeSettings.aspect, v)),
        ),
      ],
    );
  }

  Widget _offersSettings(BuildContext context) {
    final picked = _s.list(HomeSettings.featuredIds);
    final ar = context.isArabic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Text(context.t('home.offersSection'), style: AppText.h3),
        Text(context.t('home.offersHint'), style: AppText.caption),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 200,
              child: DropdownButtonFormField<int>(
                initialValue: _s.num_(HomeSettings.maxItems, 6).clamp(1, 12),
                decoration: InputDecoration(labelText: context.t('home.maxItems'), isDense: true, border: const OutlineInputBorder()),
                items: [for (var n = 1; n <= 12; n++) DropdownMenuItem(value: n, child: Text(context.l10n.number(n)))],
                onChanged: (v) => setState(() => _s = _s.withSetting(HomeSettings.maxItems, v)),
              ),
            ),
            SizedBox(
              width: 220,
              child: DropdownButtonFormField<String>(
                initialValue: _s.str(HomeSettings.layout, 'carousel'),
                decoration: InputDecoration(labelText: context.t('home.layout'), isDense: true, border: const OutlineInputBorder()),
                items: [for (final l in const ['carousel', 'list']) DropdownMenuItem(value: l, child: Text(context.t('home.layout.$l')))],
                onChanged: (v) => setState(() => _s = _s.withSetting(HomeSettings.layout, v)),
              ),
            ),
          ],
        ),
        SwitchListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(context.t('home.countdown')), value: _s.flag(HomeSettings.countdown, true), onChanged: (v) => setState(() => _s = _s.withSetting(HomeSettings.countdown, v))),
        SwitchListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(context.t('home.viewAllBtn')), value: _s.flag(HomeSettings.viewAll, false), onChanged: (v) => setState(() => _s = _s.withSetting(HomeSettings.viewAll, v))),
        Text(context.t('home.featuredOffers'), style: AppText.caption),
        if (_offers.isEmpty) Text(context.t('home.noOffers'), style: AppText.bodyMuted),
        Wrap(
          spacing: 6,
          children: [
            for (final o in _offers)
              FilterChip(
                label: Text(o.title(ar)),
                selected: picked.contains(o.id),
                onSelected: (v) => setState(() => _s = _s.withSetting(HomeSettings.featuredIds, v ? [...picked, o.id] : [for (final x in picked) if (x != o.id) x])),
              ),
          ],
        ),
        Text(context.t('home.allWhenNone'), style: AppText.caption),
      ],
    );
  }

  Widget _seasonSettings(BuildContext context) {
    final kinds = _s.settings.containsKey(HomeSettings.linkKinds) ? _s.list(HomeSettings.linkKinds) : HomeSettings.allLinkKinds;
    Widget sw(String key, String label) => SwitchListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(context.t(label)), value: _s.flag(key, true), onChanged: (v) => setState(() => _s = _s.withSetting(key, v)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Text(context.t('home.seasonBanner'), style: AppText.h3),
        Text(context.t('home.seasonHint'), style: AppText.caption),
        sw(HomeSettings.showName, 'home.season.name'),
        sw(HomeSettings.showGreeting, 'home.season.greeting'),
        sw(HomeSettings.showTitle, 'home.season.title'),
        sw(HomeSettings.showBody, 'home.season.body'),
        sw(HomeSettings.showImage, 'home.season.image'),
        sw(HomeSettings.showLinks, 'home.season.links'),
        if (_s.flag(HomeSettings.showLinks, true)) ...[
          Wrap(
            spacing: 6,
            children: [
              for (final k in HomeSettings.allLinkKinds)
                FilterChip(
                  label: Text(context.t('home.season.kind.$k')),
                  selected: kinds.contains(k),
                  onSelected: (v) => setState(() => _s = _s.withSetting(HomeSettings.linkKinds, v ? [...kinds, k] : [for (final x in kinds) if (x != k) x])),
                ),
            ],
          ),
          Row(children: [
            Expanded(flex: 2, child: Text('${context.t('home.maxItems')}: ${context.l10n.number(_s.num_(HomeSettings.maxItems, 8))}')),
            Expanded(flex: 3, child: Slider(min: 1, max: 12, divisions: 11, value: _s.num_(HomeSettings.maxItems, 8).toDouble().clamp(1, 12), onChanged: (v) => setState(() => _s = _s.withSetting(HomeSettings.maxItems, v.round())))),
          ]),
        ],
        Text(context.t('home.season.overrideHint'), style: AppText.caption),
      ],
    );
  }

  Widget _moduleSettings(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: DropdownButtonFormField<String>(
      initialValue: homeRoutePresets.containsKey(_s.str(HomeSettings.route, homeModuleRoute[_s.type] ?? 'shop')) ? _s.str(HomeSettings.route, homeModuleRoute[_s.type] ?? 'shop') : null,
      decoration: InputDecoration(labelText: context.t('home.route'), isDense: true, border: const OutlineInputBorder()),
      items: [for (final k in homeRoutePresets.keys) DropdownMenuItem(value: k, child: Text(context.t('home.route.$k')))],
      onChanged: (v) => setState(() => _s = _s.withSetting(HomeSettings.route, v)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final showImage = _s.type == HomeSectionType.verse;
    return AlertDialog(
      title: Text(context.t(widget.isNew ? 'home.newSection' : 'home.editSection', {'type': context.t('home.type.${_s.type.name}')})),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SizedBox(width: 260, child: TextField(enabled: _canBody, controller: _tAr, decoration: InputDecoration(labelText: context.t('home.titleAr'), isDense: true, border: const OutlineInputBorder()))),
                  SizedBox(width: 260, child: TextField(enabled: _canBody, controller: _tEn, decoration: InputDecoration(labelText: context.t('home.titleEn'), isDense: true, border: const OutlineInputBorder()))),
                  SizedBox(width: 260, child: TextField(enabled: _canBody, controller: _dAr, decoration: InputDecoration(labelText: context.t('home.descAr'), isDense: true, border: const OutlineInputBorder()))),
                  SizedBox(width: 260, child: TextField(enabled: _canBody, controller: _dEn, decoration: InputDecoration(labelText: context.t('home.descEn'), isDense: true, border: const OutlineInputBorder()))),
                  SizedBox(
                    width: 260,
                    child: DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: _s.icon,
                      decoration: InputDecoration(labelText: context.t('home.icon'), isDense: true, border: const OutlineInputBorder()),
                      items: [
                        DropdownMenuItem<String?>(value: null, child: Text(context.t('dash.dlg.auto'))),
                        for (final e in homeIcons.entries) DropdownMenuItem<String?>(value: e.key, child: Text(e.key)),
                      ],
                      onChanged: (v) => setState(() => _s = v == null ? _s.copyWith(clearIcon: true) : _s.copyWith(icon: v)),
                    ),
                  ),
                  if (_s.type == HomeSectionType.featured)
                    SizedBox(
                      width: 260,
                      child: DropdownButtonFormField<FeaturedSource>(
                        isExpanded: true,
                        initialValue: _s.source,
                        decoration: InputDecoration(labelText: context.t('home.source'), isDense: true, border: const OutlineInputBorder()),
                        items: [for (final f in FeaturedSource.values) DropdownMenuItem(value: f, child: Text(context.t('home.source.${f.name}')))],
                        // Items of another kind would point at the wrong things.
                        onChanged: (v) => setState(() => _s = _s.copyWith(source: v, items: v == _s.source ? null : const [])),
                      ),
                    ),
                ],
              ),
              if (showImage) ...[
                const SizedBox(height: 10),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 6,
                  children: [
                    if (_s.image != null) ClipRRect(borderRadius: BorderRadius.circular(8), child: AppImage(_s.image!, width: 64, height: 40)),
                    SecondaryButton(
                      label: context.t('home.pickImage'),
                      icon: Icons.image_outlined,
                      onPressed: () async {
                        final p = await pickManagedImage(context, MediaFieldSpec(feature: 'home', category: MediaCategory.home, aspect: 2, familyId: widget.familyId));
                        if (p != null && mounted) setState(() => _s = _s.copyWith(image: p));
                      },
                    ),
                    if (_s.image != null) TextButton(onPressed: () => setState(() => _s = _s.copyWith(clearImage: true)), child: Text(context.t('home.removeImage'))),
                  ],
                ),
              ],
              if (_s.type == HomeSectionType.banner && _canBody) _carouselSettings(context),
              if (_s.type == HomeSectionType.offers && _canBody) _offersSettings(context),
              if (homeModuleTypes.contains(_s.type) && _canBody) _moduleSettings(context),
              if (_s.type == HomeSectionType.seasonBanner && _canBody) _seasonSettings(context),
              const SizedBox(height: 14),
              Text(context.t('home.audience'), style: AppText.h3),
              Text(context.t('home.audienceHint'), style: AppText.caption),
              Wrap(
                spacing: 6,
                children: [
                  for (final a in _audiences)
                    FilterChip(
                      label: Text(context.t('role.$a')),
                      selected: _s.audience.contains(a),
                      onSelected: (v) => setState(() => _s = _s.copyWith(audience: v ? [..._s.audience, a] : [for (final x in _s.audience) if (x != a) x])),
                    ),
                ],
              ),
              if (widget.can('schedule')) ...[
              const SizedBox(height: 10),
              Text(context.t('home.schedule'), style: AppText.h3),
              Text(context.t('home.cairoNote'), style: AppText.caption),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.event_available_outlined, size: 18),
                    label: Text('${context.t('home.from')}: ${_fmt(_s.startsAt)}'),
                    onPressed: () async {
                      final d = await _pickDate(_s.startsAt);
                      if (d != null && mounted) setState(() => _s = _s.copyWith(startsAt: d));
                    },
                  ),
                  if (_s.startsAt != null) IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() => _s = _s.copyWith(clearStart: true))),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.event_busy_outlined, size: 18),
                    label: Text('${context.t('home.to')}: ${_fmt(_s.endsAt)}'),
                    onPressed: () async {
                      final d = await _pickDate(_s.endsAt);
                      if (d != null && mounted) setState(() => _s = _s.copyWith(endsAt: d));
                    },
                  ),
                  if (_s.endsAt != null) IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() => _s = _s.copyWith(clearEnd: true))),
                ],
              ),
              ],
              if (_hasItems(_s.type)) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: Text('${context.t('home.items')} (${_s.items.length})', style: AppText.h3)),
                    if (_canBody || widget.can('schedule')) SecondaryButton(label: context.t('home.addItem'), icon: Icons.add_rounded, onPressed: () => _editItem()),
                  ],
                ),
                if (_s.items.isEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(context.t('home.noItems'), style: AppText.bodyMuted)),
                for (var i = 0; i < _s.items.length; i++)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(homeIcon(_s.items[i].icon, _s.type == HomeSectionType.featured ? Icons.link : Icons.widgets_outlined)),
                    title: Text(_s.items[i].title(ar).isEmpty ? (_s.items[i].refId ?? '—') : _s.items[i].title(ar), maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(_s.items[i].route == null ? (_s.items[i].refId ?? '') : _s.items[i].route!, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        IconButton(icon: const Icon(Icons.arrow_upward_rounded, size: 18), onPressed: i == 0 ? null : () => _moveItem(i, i - 1)),
                        IconButton(icon: const Icon(Icons.arrow_downward_rounded, size: 18), onPressed: i == _s.items.length - 1 ? null : () => _moveItem(i, i + 1)),
                        Switch(value: _s.items[i].enabled, onChanged: (v) => setState(() => _s = _s.copyWith(items: [for (final x in _s.items) x.id == _s.items[i].id ? x.copyWith(enabled: v) : x]))),
                        IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _editItem(_s.items[i])),
                        IconButton(icon: const Icon(Icons.delete_outline, size: 18), onPressed: () => setState(() => _s = _s.copyWith(items: [for (final x in _s.items) if (x.id != _s.items[i].id) x]))),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
        FilledButton(onPressed: () => Navigator.pop(context, _result), child: Text(context.t('common.save'))),
      ],
    );
  }
}

class _ItemDialog extends StatefulWidget {
  const _ItemDialog({required this.item, required this.type, required this.source, required this.can});

  final bool Function(String action) can;
  final HomeItem item;
  final HomeSectionType type;
  final FeaturedSource source;

  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  late HomeItem _i = widget.item;
  late final _tAr = TextEditingController(text: _i.titleAr);
  late final _tEn = TextEditingController(text: _i.titleEn);
  late final _sAr = TextEditingController(text: _i.subtitleAr);
  late final _sEn = TextEditingController(text: _i.subtitleEn);
  late final _dAr = TextEditingController(text: _i.descAr);
  late final _dEn = TextEditingController(text: _i.descEn);
  late final _cAr = TextEditingController(text: _i.ctaAr);
  late final _cEn = TextEditingController(text: _i.ctaEn);
  late final _prio = TextEditingController(text: '${_i.priority}');
  Map<String, String> _themes = const {};
  late final _custom = TextEditingController(text: _i.route != null && !homeRoutePresets.containsKey(_i.route) ? _i.route : '');
  List<HomeRefOption>? _options;

  bool get _featured => widget.type == HomeSectionType.featured;

  @override
  void initState() {
    super.initState();
    if (widget.type == HomeSectionType.banner && sl.isRegistered<SeasonRepository>()) {
      sl<SeasonRepository>().load().then((r) {
        final cat = r.valueOrNull;
        if (mounted && cat != null) setState(() => _themes = {for (final t in cat.themes) if (t.enabled) t.id: t.nameAr});
      });
    }
    if (_featured) {
      sl<HomeConfigRepository>().options(context.me, widget.source).then((r) {
        if (mounted) setState(() => _options = r.valueOrNull ?? const []);
      });
    }
  }

  @override
  void dispose() {
    _tAr.dispose();
    _tEn.dispose();
    _sAr.dispose();
    _sEn.dispose();
    _custom.dispose();
    _dAr.dispose();
    _dEn.dispose();
    _cAr.dispose();
    _cEn.dispose();
    _prio.dispose();
    super.dispose();
  }

  HomeItem get _result {
    var r = _i.copyWith(titleAr: _tAr.text.trim(), titleEn: _tEn.text.trim(), subtitleAr: _sAr.text.trim(), subtitleEn: _sEn.text.trim(), descAr: _dAr.text.trim(), descEn: _dEn.text.trim(), ctaAr: _cAr.text.trim(), ctaEn: _cEn.text.trim(), priority: int.tryParse(_prio.text.trim()) ?? 0);
    final c = _custom.text.trim();
    if (!_featured && c.isNotEmpty && !homeRoutePresets.containsKey(r.route)) r = r.copyWith(route: c);
    return r;
  }

  List<Widget> _bannerExtras(BuildContext context) => [
    TextField(controller: _dAr, minLines: 1, maxLines: 3, decoration: InputDecoration(labelText: context.t('home.descAr'))),
    TextField(controller: _dEn, minLines: 1, maxLines: 3, decoration: InputDecoration(labelText: context.t('home.descEn'))),
    TextField(controller: _cAr, decoration: InputDecoration(labelText: context.t('home.ctaAr'))),
    TextField(controller: _cEn, decoration: InputDecoration(labelText: context.t('home.ctaEn'))),
    Text(context.t('home.ctaHint'), style: AppText.caption),
    TextField(controller: _prio, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.t('home.priority'))),
    DropdownButtonFormField<String?>(
      isExpanded: true,
      initialValue: _i.occasion,
      decoration: InputDecoration(labelText: context.t('home.occasion')),
      items: [DropdownMenuItem<String?>(value: null, child: Text(context.t('home.occ.none'))), for (final o in homeOccasions) DropdownMenuItem<String?>(value: o, child: Text(context.t('home.occ.$o')))],
      onChanged: (v) => setState(() => _i = v == null ? _i.copyWith(clearOccasion: true) : _i.copyWith(occasion: v)),
    ),
    if (_themes.isNotEmpty)
      DropdownButtonFormField<String?>(
        isExpanded: true,
        initialValue: _themes.containsKey(_i.themeId) ? _i.themeId : null,
        decoration: InputDecoration(labelText: context.t('home.bannerTheme')),
        items: [DropdownMenuItem<String?>(value: null, child: Text(context.t('dash.dlg.auto'))), for (final e in _themes.entries) DropdownMenuItem<String?>(value: e.key, child: Text(e.value))],
        onChanged: (v) => setState(() => _i = v == null ? _i.copyWith(clearTheme: true) : _i.copyWith(themeId: v)),
      ),
    const SizedBox(height: 8),
    Align(alignment: AlignmentDirectional.centerStart, child: Text(context.t('home.audience'), style: AppText.h3)),
    Wrap(
      spacing: 6,
      children: [
        for (final a in _audiences)
          FilterChip(label: Text(context.t('role.$a')), selected: _i.audience.contains(a), onSelected: (v) => setState(() => _i = _i.copyWith(audience: v ? [..._i.audience, a] : [for (final x in _i.audience) if (x != a) x]))),
      ],
    ),
    if (widget.can('schedule')) ...[
      Text(context.t('home.cairoNote'), style: AppText.caption),
      Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.event_available_outlined, size: 18),
            label: Text('${context.t('home.from')}: ${_i.startsAt == null ? context.t('home.noDate') : CairoTime.format(_i.startsAt!)}'),
            onPressed: () async {
              final d = await pickCairoDateTime(context, _i.startsAt);
              if (d != null && mounted) setState(() => _i = _i.copyWith(startsAt: d));
            },
          ),
          if (_i.startsAt != null) IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() => _i = _i.copyWith(clearStart: true))),
          OutlinedButton.icon(
            icon: const Icon(Icons.event_busy_outlined, size: 18),
            label: Text('${context.t('home.to')}: ${_i.endsAt == null ? context.t('home.noDate') : CairoTime.format(_i.endsAt!)}'),
            onPressed: () async {
              final d = await pickCairoDateTime(context, _i.endsAt);
              if (d != null && mounted) setState(() => _i = _i.copyWith(endsAt: d));
            },
          ),
          if (_i.endsAt != null) IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() => _i = _i.copyWith(clearEnd: true))),
        ],
      ),
    ],
    const SizedBox(height: 10),
    Align(alignment: AlignmentDirectional.centerStart, child: Text(context.t('home.bannerPreview'), style: AppText.h3)),
    const SizedBox(height: 6),
    SizedBox(height: 150, child: BannerCard(item: _result, ar: context.isArabic, nav: (_) {})),
  ];

  @override
  Widget build(BuildContext context) {
    final presetValue = homeRoutePresets.containsKey(_i.route) ? _i.route : null;
    return AlertDialog(
      title: Text(context.t('home.item')),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_featured) ...[
                if (_options == null)
                  const SkeletonBox(width: 300, height: 44, radius: 12)
                else
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _options!.any((o) => o.id == _i.refId) ? _i.refId : null,
                    decoration: InputDecoration(labelText: context.t('home.pickTarget')),
                    items: [for (final o in _options!) DropdownMenuItem(value: o.id, child: Text(o.label.isEmpty ? o.id : o.label, overflow: TextOverflow.ellipsis))],
                    onChanged: (v) => setState(() => _i = _i.copyWith(refId: v)),
                  ),
                const SizedBox(height: 6),
                Align(alignment: AlignmentDirectional.centerStart, child: Text(context.t('home.overrideHint'), style: AppText.caption)),
              ],
              TextField(controller: _tAr, decoration: InputDecoration(labelText: context.t('home.titleAr'))),
              TextField(controller: _tEn, decoration: InputDecoration(labelText: context.t('home.titleEn'))),
              TextField(controller: _sAr, decoration: InputDecoration(labelText: context.t('home.subtitleAr'))),
              TextField(controller: _sEn, decoration: InputDecoration(labelText: context.t('home.subtitleEn'))),
              if (!_featured) ...[
                const SizedBox(height: 8),
                if (widget.type == HomeSectionType.shortcuts || widget.type == HomeSectionType.announcements)
                  DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _i.icon,
                    decoration: InputDecoration(labelText: context.t('home.icon')),
                    items: [
                      DropdownMenuItem<String?>(value: null, child: Text(context.t('dash.dlg.auto'))),
                      for (final e in homeIcons.entries) DropdownMenuItem<String?>(value: e.key, child: Text(e.key)),
                    ],
                    onChanged: (v) => setState(() => _i = v == null ? _i.copyWith(clearIcon: true) : _i.copyWith(icon: v)),
                  ),
                if (widget.type != HomeSectionType.announcements) ...[
                  DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: presetValue,
                    decoration: InputDecoration(labelText: context.t('home.route')),
                    items: [
                      DropdownMenuItem<String?>(value: null, child: Text(context.t('home.routeNone'))),
                      for (final k in homeRoutePresets.keys) DropdownMenuItem<String?>(value: k, child: Text(context.t('home.route.$k'))),
                    ],
                    onChanged: (v) => setState(() {
                      _i = v == null ? _i.copyWith(clearRoute: true) : _i.copyWith(route: v);
                      if (v != null) _custom.clear();
                    }),
                  ),
                  TextField(controller: _custom, decoration: InputDecoration(labelText: context.t('home.routeCustom'), hintText: '/shared/events')),
                ],
                if (widget.type == HomeSectionType.banner || widget.type == HomeSectionType.promoCards) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (_i.image != null) ClipRRect(borderRadius: BorderRadius.circular(8), child: AppImage(_i.image!, width: 64, height: 40)),
                      const SizedBox(width: 8),
                      SecondaryButton(
                        label: context.t('home.pickImage'),
                        icon: Icons.image_outlined,
                        onPressed: () async {
                          final p = await pickManagedImage(context, const MediaFieldSpec(feature: 'home', category: MediaCategory.home, aspect: 2));
                          if (p != null && mounted) setState(() => _i = _i.copyWith(image: p));
                        },
                      ),
                      if (_i.image != null) TextButton(onPressed: () => setState(() => _i = _i.copyWith(clearImage: true)), child: Text(context.t('home.removeImage'))),
                    ],
                  ),
                ],
                if (widget.type == HomeSectionType.banner) ..._bannerExtras(context),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
        FilledButton(
          onPressed: () {
            final r = _result;
            if (_featured && r.refId == null) {
              AppDialogs.warning(context, message: context.t('home.err.itemRef'));
              return;
            }
            final c = _custom.text.trim();
            if (!_featured && c.isNotEmpty && !homeRouteValid(c)) {
              AppDialogs.warning(context, message: context.t('home.err.route'));
              return;
            }
            Navigator.pop(context, r);
          },
          child: Text(context.t('common.save')),
        ),
      ],
    );
  }
}

/// Date + time picker whose result is an instant built from the Cairo wall
/// clock (so what is typed is what Cairo shows, whatever the device zone is).
Future<DateTime?> pickCairoDateTime(BuildContext context, DateTime? initial) async {
  final w = CairoTime.wall(initial ?? DateTime.now());
  final d = await showDatePicker(context: context, initialDate: DateTime(w.year, w.month, w.day), firstDate: DateTime(2020), lastDate: DateTime(2100));
  if (d == null || !context.mounted) return null;
  final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: w.hour, minute: w.minute));
  if (t == null) return null;
  return CairoTime.fromWall(d.year, d.month, d.day, t.hour, t.minute);
}
