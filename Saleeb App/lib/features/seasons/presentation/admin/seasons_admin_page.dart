import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/seasons/domain/coptic_calendar.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';
import 'package:saleeb_app/features/seasons/presentation/admin/admin_common.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';

/// Admin hub: what is active and why, auto on/off, manual override, schedules,
/// Easter correction, preview/testing entry points and reset.
class SeasonsAdminPage extends StatelessWidget {
  const SeasonsAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SaleebPage(
      title: context.t('season.admin'),
      onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.staffTools),
      child: BlocBuilder<SeasonCubit, SeasonState>(
        builder: (context, s) {
          final cubit = context.read<SeasonCubit>();
          final me = context.me;
          final settings = s.catalog.settings;
          final active = s.active;
          final real = cubit.resolveFor(DateTime.now());
          final cop = CopticCalendar.fromGregorian(DateTime.now());
          final seasons = [...s.catalog.seasons]..sort((a, b) => seasonName(context, a).compareTo(seasonName(context, b)));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SaleebCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('season.activeNow'), style: AppText.caption),
                    const SizedBox(height: 4),
                    Text(seasonName(context, real.season), style: AppText.h2),
                    const SizedBox(height: 4),
                    Text('${context.t('season.reason')}: ${context.t('season.src.${real.source.name}')}', style: AppText.body),
                    Text(
                      context.isArabic ? CopticCalendar.labelAr(cop) : cop.toString(),
                      style: AppText.bodyMuted,
                    ),
                    if (real.span != null)
                      Text('${fmtDay(real.span!.start)} ${context.l10n.inlineArrow} ${fmtDay(real.span!.end)}', style: AppText.bodyMuted),
                    if (s.isSimulating || s.isPreviewing) ...[
                      const SizedBox(height: 8),
                      Text(context.t('season.testingActive'), style: AppText.body.copyWith(color: AppColors.danger)),
                      if (active != null) Text(seasonName(context, s.season ?? active.season), style: AppText.bodyMuted),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SaleebCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile(
                      value: settings.autoEnabled,
                      activeColor: AppColors.wine,
                      title: Text(context.t('season.auto'), style: AppText.body),
                      subtitle: Text(context.t('season.autoHint'), style: AppText.caption),
                      onChanged: (v) async {
                        final r = await cubit.setAuto(me, v);
                        if (!context.mounted) return;
                        reportFailure(context, r);
                      },
                    ),
                    SwitchListTile(
                      value: settings.effectsEnabled,
                      activeColor: AppColors.wine,
                      title: Text(context.t('season.effects'), style: AppText.body),
                      subtitle: Text(context.t('season.effectsHint'), style: AppText.caption),
                      onChanged: (v) async {
                        final r = await cubit.saveSettings(me, settings.copyWith(effectsEnabled: v));
                        if (!context.mounted) return;
                        reportFailure(context, r);
                      },
                    ),
                  ],
                ),
              ),
              AdminSection(context.t('season.override')),
              _OverrideCard(seasons: seasons, current: settings.override),
              AdminSection(context.t('season.schedules')),
              _SchedulesCard(seasons: seasons, schedules: settings.schedules),
              AdminSection(context.t('season.easter')),
              _EasterCard(overrides: settings.easterOverrides),
              AdminSection(context.t('season.tools')),
              _NavTile(Icons.calendar_month_outlined, context.t('season.calendarTitle'), () => context.push(AppRoutes.staffSeasonCalendar)),
              _NavTile(Icons.palette_outlined, context.t('season.themes'), () => context.push(AppRoutes.staffSeasonThemes)),
              const SizedBox(height: 12),
              SecondaryButton(
                label: context.t('season.resetAll'),
                onPressed: () async {
                  if (!await confirmDialog(context, context.t('season.resetAllQ'), action: context.t('season.reset'))) return;
                  if (!context.mounted) return;
                  final r = await cubit.resetAll(me);
                  if (!context.mounted) return;
                  if (reportFailure(context, r)) showAppSnack(context, context.t('season.done'));
                },
              ),
              const SizedBox(height: 8),
              Text(context.t('season.iconNote'), style: AppText.caption),
            ],
          );
        },
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile(this.icon, this.title, this.onTap);

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SaleebCard(
    margin: const EdgeInsets.only(bottom: 10),
    onTap: onTap,
    child: Row(children: [Icon(icon, color: AppColors.wine), const SizedBox(width: 12), Expanded(child: Text(title, style: AppText.h3)), const DirectionalIcon(Icons.chevron_right)]),
  );
}

class _OverrideCard extends StatefulWidget {
  const _OverrideCard({required this.seasons, required this.current});

  final List<SeasonDefinition> seasons;
  final SeasonOverride? current;

  @override
  State<_OverrideCard> createState() => _OverrideCardState();
}

class _OverrideCardState extends State<_OverrideCard> {
  String? _id;
  DateTime? _until;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SeasonCubit>();
    final me = context.me;
    final cur = widget.current;
    final id = _id ?? cur?.seasonId;
    return SaleebCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (cur != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '${context.t('season.overrideOn')}: ${seasonName(context, widget.seasons.firstWhere((e) => e.id == cur.seasonId, orElse: () => widget.seasons.first))}'
                '${cur.until == null ? '' : ' — ${context.t('season.until')} ${fmtDay(cur.until!)}'}',
                style: AppText.body.copyWith(color: AppColors.wine),
              ),
            ),
          DropdownButtonFormField<String>(
            value: widget.seasons.any((e) => e.id == id) ? id : null,
            isExpanded: true,
            decoration: InputDecoration(labelText: context.t('season.pick')),
            items: [for (final e in widget.seasons) DropdownMenuItem(value: e.id, child: Text(seasonName(context, e), overflow: TextOverflow.ellipsis))],
            onChanged: (v) => setState(() => _id = v),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text(_until == null ? context.t('season.noExpiry') : '${context.t('season.until')} ${fmtDay(_until!)}', style: AppText.body)),
              TextButton(
                onPressed: () async {
                  final d = await pickDay(context, initial: _until ?? cur?.until);
                  if (d != null) setState(() => _until = d);
                },
                child: Text(context.t('season.setExpiry')),
              ),
              if (_until != null) IconButton(onPressed: () => setState(() => _until = null), icon: const Icon(Icons.close)),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: context.t('season.apply'),
                  onPressed: id == null
                      ? null
                      : () async {
                          final r = await cubit.setOverride(me, id, until: _until ?? cur?.until);
                          if (!context.mounted) return;
                          if (reportFailure(context, r)) showAppSnack(context, context.t('season.done'));
                        },
                ),
              ),
              if (cur != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: SecondaryButton(
                    label: context.t('season.restoreAuto'),
                    onPressed: () async {
                      setState(() {
                        _id = null;
                        _until = null;
                      });
                      final r = await cubit.clearOverride(me);
                      if (!context.mounted) return;
                      reportFailure(context, r);
                    },
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SchedulesCard extends StatelessWidget {
  const _SchedulesCard({required this.seasons, required this.schedules});

  final List<SeasonDefinition> seasons;
  final List<SeasonSchedule> schedules;

  Future<void> _add(BuildContext context) async {
    final cubit = context.read<SeasonCubit>();
    final me = context.me;
    final settings = cubit.state.catalog.settings;
    String? id;
    DateTime? start;
    DateTime? end;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(ctx.t('season.addSchedule')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                isExpanded: true,
                decoration: InputDecoration(labelText: ctx.t('season.pick')),
                items: [for (final e in seasons) DropdownMenuItem(value: e.id, child: Text(seasonName(ctx, e), overflow: TextOverflow.ellipsis))],
                onChanged: (v) => set(() => id = v),
              ),
              ListTile(
                title: Text(start == null ? ctx.t('season.startDate') : fmtDay(start!)),
                trailing: const Icon(Icons.event),
                onTap: () async {
                  final d = await pickDay(ctx);
                  if (d != null) set(() => start = d);
                },
              ),
              ListTile(
                title: Text(end == null ? ctx.t('season.endDate') : fmtDay(end!)),
                trailing: const Icon(Icons.event),
                onTap: () async {
                  final d = await pickDay(ctx, initial: start);
                  if (d != null) set(() => end = d);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))),
            TextButton(onPressed: id != null && start != null && end != null ? () => Navigator.pop(ctx, true) : null, child: Text(ctx.t('common.save'))),
          ],
        ),
      ),
    );
    if (ok != true || id == null || start == null || end == null || !context.mounted) return;
    final sc = SeasonSchedule(id: 'sch_${DateTime.now().microsecondsSinceEpoch}', seasonId: id!, start: start!, end: end!);
    final r = await cubit.saveSettings(me, settings.copyWith(schedules: [...settings.schedules, sc]));
    if (!context.mounted) return;
    reportFailure(context, r);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SeasonCubit>();
    final me = context.me;
    final settings = cubit.state.catalog.settings;
    return SaleebCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (schedules.isEmpty) Text(context.t('season.noSchedules'), style: AppText.bodyMuted),
          for (final sc in schedules)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(seasonName(context, seasons.firstWhere((e) => e.id == sc.seasonId, orElse: () => seasons.first)), style: AppText.body),
              subtitle: Text('${fmtDay(sc.start)} ${context.l10n.inlineArrow} ${fmtDay(sc.end)}', style: AppText.caption),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final r = await cubit.saveSettings(me, settings.copyWith(schedules: settings.schedules.where((e) => e.id != sc.id).toList()));
                  if (!context.mounted) return;
                  reportFailure(context, r);
                },
              ),
            ),
          const SizedBox(height: 6),
          SecondaryButton(label: context.t('season.addSchedule'), onPressed: () => _add(context)),
        ],
      ),
    );
  }
}

class _EasterCard extends StatelessWidget {
  const _EasterCard({required this.overrides});

  final Map<int, DateTime> overrides;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SeasonCubit>();
    final me = context.me;
    final settings = cubit.state.catalog.settings;
    final years = {for (var y = DateTime.now().year; y <= DateTime.now().year + 2; y++) y};
    return SaleebCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.t('season.easterHint'), style: AppText.caption),
          for (final y in years)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${ar(y)}: ${fmtDay(overrides[y] ?? CopticCalendar.orthodoxEaster(y))}', style: AppText.body),
              subtitle: Text(overrides.containsKey(y) ? context.t('season.corrected') : context.t('season.computed'), style: AppText.caption),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_calendar_outlined),
                    onPressed: () async {
                      final d = await pickDay(context, initial: overrides[y] ?? CopticCalendar.orthodoxEaster(y));
                      if (d == null || !context.mounted) return;
                      if (d.weekday != DateTime.sunday) {
                        showAppSnack(context, context.t('season.easterSunday'), error: true);
                        return;
                      }
                      final r = await cubit.saveSettings(me, settings.copyWith(easterOverrides: {...overrides, y: dateOnly(d)}));
                      if (!context.mounted) return;
                      reportFailure(context, r);
                    },
                  ),
                  if (overrides.containsKey(y))
                    IconButton(
                      icon: const Icon(Icons.restore),
                      onPressed: () async {
                        final r = await cubit.saveSettings(me, settings.copyWith(easterOverrides: {...overrides}..remove(y)));
                        if (!context.mounted) return;
                        reportFailure(context, r);
                      },
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
