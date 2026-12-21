import 'package:flutter/material.dart';
import 'package:saleeb_app/core/media/media_models.dart';
import 'package:saleeb_app/core/media/media_selector.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/seasons/domain/season_content.dart';
import 'package:saleeb_app/features/seasons/presentation/admin/admin_common.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';

/// Edits the words and links of one season (greeting, banner, announcements,
/// readings, prayers, activities, featured posts and events). Independent of
/// the theme: any season can carry any content.
class SeasonContentPage extends StatefulWidget {
  const SeasonContentPage({required this.seasonId, super.key});

  final String seasonId;

  @override
  State<SeasonContentPage> createState() => _SeasonContentPageState();
}

class _SeasonContentPageState extends State<SeasonContentPage> {
  late SeasonContent _c;

  @override
  void initState() {
    super.initState();
    _c = context.read<SeasonCubit>().state.catalog.content[widget.seasonId] ?? SeasonContent(seasonId: widget.seasonId);
  }

  void _set(SeasonContent c) => setState(() => _c = c);

  Future<void> _save() async {
    final f = await context.read<SeasonCubit>().saveContent(context.me, _c);
    if (!mounted) return;
    if (reportFailure(context, f)) showAppSnack(context, context.t('season.done'));
  }

  /// A dialog with one text field per label; returns the entered values.
  Future<List<String>?> _ask(String title, List<(String, String)> fields) {
    final ctrls = [for (final f in fields) TextEditingController(text: f.$2)];
    return showDialog<List<String>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, f) in fields.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(controller: ctrls[i], decoration: InputDecoration(labelText: f.$1)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('common.cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, [for (final c in ctrls) c.text.trim()]), child: Text(ctx.t('common.save'))),
        ],
      ),
    );
  }

  Widget _list<T>(String title, List<T> items, String Function(T) label, Future<void> Function([int? i]) edit, void Function(int) remove) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminSection(title),
        SaleebCard(
          child: Column(
            children: [
              for (final (i, it) in items.indexed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(label(it), maxLines: 2, overflow: TextOverflow.ellipsis),
                  onTap: () => edit(i),
                  trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => remove(i)),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(onPressed: () => edit(), icon: const Icon(Icons.add), label: Text(context.t('season.add'))),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<T> _replace<T>(List<T> l, int? i, T v) => i == null ? [...l, v] : ([...l]..[i] = v);

  List<T> _without<T>(List<T> l, int i) => [...l]..removeAt(i);

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final season = context.read<SeasonCubit>().state.catalog.seasonById(widget.seasonId);
    final ar = context.isArabic;
    return SaleebPage(
      title: season == null ? context.t('season.content') : seasonName(context, season),
      subtitle: context.t('season.content'),
      onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.staffSeasonCalendar),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AdminField(label: context.t('season.greetingAr'), value: c.greetingAr, onChanged: (v) => _c = c.copyWith(greetingAr: v)),
          AdminField(label: context.t('season.greetingEn'), value: c.greetingEn, onChanged: (v) => _c = c.copyWith(greetingEn: v)),
          AdminField(label: context.t('season.bannerTitleAr'), value: c.bannerTitleAr, onChanged: (v) => _c = c.copyWith(bannerTitleAr: v)),
          AdminField(label: context.t('season.bannerTitleEn'), value: c.bannerTitleEn, onChanged: (v) => _c = c.copyWith(bannerTitleEn: v)),
          AdminField(label: context.t('season.bannerBodyAr'), value: c.bannerBodyAr, maxLines: 3, onChanged: (v) => _c = c.copyWith(bannerBodyAr: v)),
          AdminField(label: context.t('season.bannerBodyEn'), value: c.bannerBodyEn, maxLines: 3, onChanged: (v) => _c = c.copyWith(bannerBodyEn: v)),
          SaleebCard(
            child: Row(
              children: [
                if (c.bannerImage != null) SizedBox(width: 44, height: 44, child: AppImage(c.bannerImage!, fit: BoxFit.cover)) else const Icon(Icons.image_outlined),
                const SizedBox(width: 10),
                Expanded(child: Text(context.t('season.bannerImage'))),
                TextButton(
                  onPressed: () async {
                    final p = await pickManagedImage(context, const MediaFieldSpec(feature: 'season.content', category: MediaCategory.seasons, aspect: 2.2));
                    if (p != null) _set(c.copyWith(bannerImage: p));
                  },
                  child: Text(context.t('season.upload')),
                ),
                if (c.bannerImage != null) IconButton(icon: const Icon(Icons.close), onPressed: () => _set(c.copyWith(clearBannerImage: true))),
              ],
            ),
          ),
          _list<SeasonAnnouncement>(
            context.t('season.announcements'),
            c.announcements,
            (a) => pick(a.titleAr, a.titleEn, arabic: ar),
            ([i]) async {
              final old = i == null ? null : c.announcements[i];
              final v = await _ask(context.t('season.announcements'), [
                (context.t('season.titleAr'), old?.titleAr ?? ''),
                (context.t('season.titleEn'), old?.titleEn ?? ''),
                (context.t('season.bodyAr'), old?.bodyAr ?? ''),
                (context.t('season.bodyEn'), old?.bodyEn ?? ''),
                (context.t('season.route'), old?.route ?? ''),
              ]);
              if (v == null) return;
              _set(c.copyWith(
                announcements: _replace(
                  c.announcements,
                  i,
                  SeasonAnnouncement(id: old?.id ?? 'an_${DateTime.now().microsecondsSinceEpoch}', titleAr: v[0], titleEn: v[1], bodyAr: v[2], bodyEn: v[3], route: v[4].isEmpty ? null : v[4]),
                ),
              ));
            },
            (i) => _set(c.copyWith(announcements: _without(c.announcements, i))),
          ),
          _list<SeasonReading>(
            context.t('season.readings'),
            c.readings,
            (r) => pick(r.refAr, r.refEn, arabic: ar),
            ([i]) async {
              final old = i == null ? null : c.readings[i];
              final v = await _ask(context.t('season.readings'), [
                (context.t('season.refAr'), old?.refAr ?? ''),
                (context.t('season.refEn'), old?.refEn ?? ''),
                (context.t('season.noteAr'), old?.noteAr ?? ''),
                (context.t('season.noteEn'), old?.noteEn ?? ''),
                (context.t('season.route'), old?.route ?? ''),
              ]);
              if (v == null) return;
              _set(c.copyWith(readings: _replace(c.readings, i, SeasonReading(refAr: v[0], refEn: v[1], noteAr: v[2], noteEn: v[3], route: v[4].isEmpty ? null : v[4]))));
            },
            (i) => _set(c.copyWith(readings: _without(c.readings, i))),
          ),
          _linkList(context.t('season.prayers'), c.prayers, (l) => _set(c.copyWith(prayers: l))),
          _linkList(context.t('season.activities'), c.activities, (l) => _set(c.copyWith(activities: l))),
          _recordList(context.t('season.featured'), 'post', c.featured, (l) => _set(c.copyWith(featured: l))),
          _recordList(context.t('season.eventsTitle'), 'event', c.events, (l) => _set(c.copyWith(events: l))),
          const SizedBox(height: 16),
          PrimaryButton(label: context.t('common.save'), onPressed: _save),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _linkList(String title, List<SeasonLink> items, ValueChanged<List<SeasonLink>> onChanged) => _list<SeasonLink>(
    title,
    items,
    (l) => pick(l.titleAr, l.titleEn, arabic: context.isArabic),
    ([i]) async {
      final old = i == null ? null : items[i];
      final v = await _ask(title, [
        (context.t('season.titleAr'), old?.titleAr ?? ''),
        (context.t('season.titleEn'), old?.titleEn ?? ''),
        (context.t('season.route'), old?.route ?? ''),
      ]);
      if (v == null) return;
      onChanged(_replace(items, i, SeasonLink(titleAr: v[0], titleEn: v[1], route: v[2].isEmpty ? null : v[2])));
    },
    (i) => onChanged(_without(items, i)),
  );

  Widget _recordList(String title, String kind, List<SeasonRecordLink> items, ValueChanged<List<SeasonRecordLink>> onChanged) => _list<SeasonRecordLink>(
    title,
    items,
    (l) => pick(l.titleAr, l.titleEn, arabic: context.isArabic),
    ([i]) async {
      final old = i == null ? null : items[i];
      final v = await _ask(title, [
        (context.t('season.titleAr'), old?.titleAr ?? ''),
        (context.t('season.titleEn'), old?.titleEn ?? ''),
        (context.t('season.recordId'), old?.id ?? ''),
      ]);
      if (v == null || v[2].isEmpty) return;
      onChanged(_replace(items, i, SeasonRecordLink(titleAr: v[0], titleEn: v[1], kind: kind, id: v[2])));
    },
    (i) => onChanged(_without(items, i)),
  );
}
