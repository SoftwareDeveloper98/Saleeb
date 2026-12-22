import 'package:flutter/material.dart';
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
import 'package:saleeb_app/features/seasons/domain/season_resolver.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';
import 'package:saleeb_app/features/seasons/presentation/admin/admin_common.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';

/// Calendar tools: date simulation (testing mode), a one-year timeline of what
/// would be active when, and the list of season definitions.
class SeasonsCalendarPage extends StatefulWidget {
  const SeasonsCalendarPage({super.key});

  @override
  State<SeasonsCalendarPage> createState() => _SeasonsCalendarPageState();
}

class _SeasonsCalendarPageState extends State<SeasonsCalendarPage> {
  List<_Run>? _timeline;
  Object? _timelineKey;

  /// Consecutive days with the same season collapse into one row.
  List<_Run> _build(SeasonCubit cubit) {
    final runs = <_Run>[];
    final today = dateOnly(DateTime.now());
    final resolver = cubit.state.catalog.resolver();
    for (var i = 0; i < 366; i++) {
      final d = addDays(today, i);
      final a = resolver.resolve(d);
      if (runs.isNotEmpty && runs.last.season.id == a.season.id) {
        runs.last.end = d;
      } else {
        runs.add(_Run(a.season, a.source, d, d));
      }
    }
    return runs;
  }

  Future<void> _editSeason(BuildContext context, SeasonDefinition? existing) async {
    final cubit = context.read<SeasonCubit>();
    final me = context.me;
    final result = await showModalBottomSheet<SeasonDefinition>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivory,
      showDragHandle: true,
      builder: (_) => _SeasonForm(existing: existing, themes: cubit.state.catalog.themes),
    );
    if (result == null || !context.mounted) return;
    final r = await cubit.saveSeason(me, result);
    if (!context.mounted) return;
    reportFailure(context, r);
  }

  @override
  Widget build(BuildContext context) {
    return SaleebPage(
      title: context.t('season.calendarTitle'),
      onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.staffSeasons),
      child: BlocBuilder<SeasonCubit, SeasonState>(
        buildWhen: (a, b) => a.catalog != b.catalog || a.simulatedDate != b.simulatedDate || a.previewSeasonId != b.previewSeasonId,
        builder: (context, s) {
          final cubit = context.read<SeasonCubit>();
          final me = context.me;
          if (_timeline == null || !identical(_timelineKey, s.catalog)) {
            _timeline = _build(cubit);
            _timelineKey = s.catalog;
          }
          final sim = s.simulatedDate;
          final simActive = sim == null ? null : cubit.resolveFor(sim);
          final seasons = [...s.catalog.seasons]..sort((a, b) => b.priority.compareTo(a.priority));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SaleebCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('season.testMode'), style: AppText.h3),
                    const SizedBox(height: 4),
                    Text(context.t('season.testModeHint'), style: AppText.caption),
                    const SizedBox(height: 8),
                    if (sim != null && simActive != null) ...[
                      Text(
                        '${fmtDay(sim)} · ${context.isArabic ? CopticCalendar.labelAr(CopticCalendar.fromGregorian(sim)) : CopticCalendar.fromGregorian(sim)}',
                        style: AppText.body,
                      ),
                      Text('${seasonName(context, simActive.season)} — ${context.t('season.src.${simActive.source.name}')}', style: AppText.body.copyWith(color: AppColors.wine)),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: PrimaryButton(
                            label: context.t('season.pickDate'),
                            icon: Icons.event,
                            onPressed: () async {
                              final d = await pickDay(context, initial: sim);
                              if (d != null) cubit.simulate(d);
                            },
                          ),
                        ),
                        if (sim != null) ...[
                          const SizedBox(width: 8),
                          Expanded(child: SecondaryButton(label: context.t('season.stopTest'), onPressed: () => cubit.simulate(null))),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              AdminSection(context.t('season.timeline')),
              SaleebCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final r in _timeline!)
                      ListTile(
                        dense: true,
                        title: Text(seasonName(context, r.season), style: AppText.body),
                        subtitle: Text('${fmtDay(r.start)} ${context.l10n.inlineArrow} ${fmtDay(r.end)}', style: AppText.caption),
                        trailing: const Icon(Icons.science_outlined, size: 18),
                        onTap: () => cubit.simulate(r.start),
                      ),
                  ],
                ),
              ),
              AdminSection(context.t('season.definitions')),
              for (final e in seasons)
                SaleebCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(seasonName(context, e), style: AppText.h3)),
                          Switch(
                            value: e.enabled,
                            activeColor: AppColors.wine,
                            onChanged: (v) async {
                              final r = await cubit.saveSeason(me, e.copyWith(enabled: v));
                              if (!context.mounted) return;
                              reportFailure(context, r);
                            },
                          ),
                        ],
                      ),
                      Text('${context.t('season.priority')}: ${ar(e.priority)} · ${context.t('season.theme')}: ${_themeName(context, s, e.themeId)}', style: AppText.caption),
                      Wrap(
                        spacing: 4,
                        children: [
                          TextButton.icon(
                            onPressed: () {
                              cubit.preview(e.id);
                              showAppSnack(context, context.t('season.previewing'));
                            },
                            icon: const Icon(Icons.visibility_outlined, size: 18),
                            label: Text(context.t('season.preview')),
                          ),
                          TextButton.icon(
                            onPressed: () => _editSeason(context, e),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: Text(context.t('common.edit')),
                          ),
                          TextButton.icon(
                            onPressed: () => context.push(AppRoutes.staffSeasonContent(e.id)),
                            icon: const Icon(Icons.article_outlined, size: 18),
                            label: Text(context.t('season.content')),
                          ),
                          if (!e.builtIn)
                            TextButton.icon(
                              onPressed: () async {
                                if (!await confirmDialog(context, context.t('season.deleteQ'))) return;
                                final r = await cubit.deleteSeason(me, e.id);
                                if (!context.mounted) return;
                                reportFailure(context, r);
                              },
                              icon: const Icon(Icons.delete_outline, size: 18),
                              label: Text(context.t('common.delete')),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              if (s.isPreviewing)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: SecondaryButton(label: context.t('season.stopPreview'), onPressed: cubit.stopPreview),
                ),
              const SizedBox(height: 8),
              PrimaryButton(label: context.t('season.addSeason'), icon: Icons.add, onPressed: () => _editSeason(context, null)),
            ],
          );
        },
      ),
    );
  }

  String _themeName(BuildContext context, SeasonState s, String id) {
    final t = s.catalog.themeById(id);
    return t == null ? '—' : pickName(context, t);
  }
}

String pickName(BuildContext context, SeasonTheme t) => context.isArabic ? t.nameAr : t.nameEn;

class _Run {
  _Run(this.season, this.source, this.start, this.end);

  final SeasonDefinition season;
  final SeasonSource source;
  final DateTime start;
  DateTime end;
}

class _SeasonForm extends StatefulWidget {
  const _SeasonForm({required this.existing, required this.themes});

  final SeasonDefinition? existing;
  final List<SeasonTheme> themes;

  @override
  State<_SeasonForm> createState() => _SeasonFormState();
}

class _SeasonFormState extends State<_SeasonForm> {
  late String _nameAr = widget.existing?.nameAr ?? '';
  late String _nameEn = widget.existing?.nameEn ?? '';
  late int _priority = widget.existing?.priority ?? 20;
  late String _themeId = widget.existing?.themeId ?? 'default';
  late bool _enabled = widget.existing?.enabled ?? true;
  late DateTime? _start = widget.existing?.rule.start;
  late DateTime? _end = widget.existing?.rule.end;
  late Map<int, DateSpan> _years = {...?widget.existing?.yearOverrides};

  bool get _isRange => widget.existing == null || widget.existing!.rule.type == SeasonRuleType.range;

  Future<void> _addYear() async {
    final year = DateTime.now().year;
    final a = await pickDay(context, initial: DateTime(year));
    if (a == null || !mounted) return;
    final b = await pickDay(context, initial: a);
    if (b == null || b.isBefore(a)) return;
    setState(() => _years = {..._years, a.year: DateSpan(dateOnly(a), dateOnly(b))});
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.existing;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.viewInsetsOf(context).bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.t(e == null ? 'season.addSeason' : 'season.editSeason'), style: AppText.h2),
            const SizedBox(height: 12),
            AdminField(label: context.t('season.nameAr'), value: _nameAr, onChanged: (v) => _nameAr = v),
            AdminField(label: context.t('season.nameEn'), value: _nameEn, onChanged: (v) => _nameEn = v),
            AdminField(label: context.t('season.priority'), value: '$_priority', keyboard: TextInputType.number, onChanged: (v) => _priority = int.tryParse(v) ?? _priority),
            DropdownButtonFormField<String>(
              value: widget.themes.any((t) => t.id == _themeId) ? _themeId : null,
              isExpanded: true,
              decoration: InputDecoration(labelText: context.t('season.theme')),
              items: [for (final t in widget.themes) DropdownMenuItem(value: t.id, child: Text(pickName(context, t)))],
              onChanged: (v) => setState(() => _themeId = v ?? _themeId),
            ),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: _enabled, title: Text(context.t('season.enabled')), onChanged: (v) => setState(() => _enabled = v)),
            if (_isRange) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_start == null ? context.t('season.startDate') : fmtDay(_start!)),
                trailing: const Icon(Icons.event),
                onTap: () async {
                  final d = await pickDay(context, initial: _start);
                  if (d != null) setState(() => _start = dateOnly(d));
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_end == null ? context.t('season.endDate') : fmtDay(_end!)),
                trailing: const Icon(Icons.event),
                onTap: () async {
                  final d = await pickDay(context, initial: _end ?? _start);
                  if (d != null) setState(() => _end = dateOnly(d));
                },
              ),
            ] else ...[
              Text(context.t('season.yearOverrides'), style: AppText.h3),
              Text(context.t('season.yearOverridesHint'), style: AppText.caption),
              for (final y in _years.entries)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${ar(y.key)}: ${fmtDay(y.value.start)} ${context.l10n.inlineArrow} ${fmtDay(y.value.end)}'),
                  trailing: IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => _years = {..._years}..remove(y.key))),
                ),
              TextButton.icon(onPressed: _addYear, icon: const Icon(Icons.add), label: Text(context.t('season.addYearOverride'))),
            ],
            const SizedBox(height: 12),
            PrimaryButton(
              label: context.t('common.save'),
              onPressed: () {
                final named = _nameAr.trim().isNotEmpty || _nameEn.trim().isNotEmpty;
                final dated = !_isRange || (_start != null && _end != null && !_end!.isBefore(_start!));
                if (!named || !dated) {
                  showAppSnack(context, context.t('season.fillRequired'), error: true);
                  return;
                }
                final base = e ??
                    SeasonDefinition(
                      id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
                      nameAr: '',
                      nameEn: '',
                      kind: SeasonKind.custom,
                      builtIn: false,
                    );
                Navigator.pop(
                  context,
                  base.copyWith(
                    nameAr: _nameAr.trim(),
                    nameEn: _nameEn.trim(),
                    priority: _priority,
                    themeId: _themeId,
                    enabled: _enabled,
                    rule: _isRange && _start != null && _end != null
                        ? SeasonRule(type: SeasonRuleType.range, start: _start, end: _end)
                        : base.rule,
                    yearOverrides: _years,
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
