import 'package:flutter/material.dart';
import 'package:saleeb_app/core/media/media_models.dart';
import 'package:saleeb_app/core/media/media_selector.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/dashboard/presentation/pages/dash_home_page.dart' show pickCairoDateTime;
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/features/gamification/domain/gami_core.dart';
import 'package:saleeb_app/features/gamification/domain/gami_repository.dart';
import 'package:saleeb_app/features/gamification/presentation/gami_async.dart';
import 'package:saleeb_app/features/gamification/presentation/gami_ui.dart';

GamiRepository get _repo => sl<GamiRepository>();

String _newId(String p) => '$p-${DateTime.now().microsecondsSinceEpoch}';

/// A scrollable dialog frame shared by the editors.
class _Frame extends StatelessWidget {
  const _Frame({required this.title, required this.children, required this.actions});

  final String title;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: AppColors.ivory,
    insetPadding: const EdgeInsets.all(16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720, maxHeight: 760),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 16, 12, 4), child: Row(children: [Expanded(child: Text(title, style: AppText.h2)), IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close))])),
          Flexible(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children))),
          Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 14), child: Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: actions)),
        ],
      ),
    ),
  );
}

Widget _field(TextEditingController c, String label, {int lines = 1, TextInputType? type, int? max}) => Padding(
  padding: const EdgeInsets.only(bottom: 10),
  child: TextField(controller: c, maxLines: lines, keyboardType: type, maxLength: max, decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true, counterText: '')),
);

Widget _two(Widget a, Widget b) => LayoutBuilder(builder: (c, cts) => cts.maxWidth < 520 ? Column(children: [a, b]) : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 10), Expanded(child: b)]));

int _int(TextEditingController c) => int.tryParse(c.text.trim().replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

class _DateButton extends StatelessWidget {
  const _DateButton({required this.label, required this.value, required this.onChanged});

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: OutlinedButton.icon(
      icon: const Icon(Icons.event, size: 18),
      label: Align(alignment: AlignmentDirectional.centerStart, child: Text('$label: ${CairoTime.format(value)}')),
      onPressed: () async {
        final d = await pickCairoDateTime(context, value);
        if (d != null) onChanged(d);
      },
    ),
  );
}

Widget _cover(BuildContext context, String? value, ValueChanged<String?> set) => Padding(
  padding: const EdgeInsets.only(bottom: 10),
  child: Row(children: [
    if (value != null && value.isNotEmpty) ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 64, height: 44, child: AppImage(value, fit: BoxFit.cover))),
    const SizedBox(width: 8),
    OutlinedButton.icon(
      icon: const Icon(Icons.image_outlined, size: 18),
      label: Text(context.t('gami.pickCover')),
      onPressed: () async {
        final p = await pickManagedImage(context, const MediaFieldSpec(feature: 'gamification', category: MediaCategory.competitions, aspect: 1.8));
        if (p != null) set(p);
      },
    ),
    if (value != null && value.isNotEmpty) IconButton(onPressed: () => set(null), icon: const Icon(Icons.close, size: 18)),
  ]),
);

// ═════════════════════════════════════════════════ competition

/// Create / edit a competition. [scope] holds the groups this manager may
/// target. A competition always belongs to ONE family ([familyId]).
Future<bool> editCompetition(BuildContext context, {required AppUser actor, required String familyId, Competition? initial, required ManagerScope scope, required List<Achievement> achievements}) async {
  final ok = await showDialog<bool>(context: context, builder: (_) => _CompetitionDialog(actor: actor, familyId: familyId, initial: initial, scope: scope, achievements: achievements));
  return ok == true;
}

class _CompetitionDialog extends StatefulWidget {
  const _CompetitionDialog({required this.actor, required this.familyId, required this.initial, required this.scope, required this.achievements});

  final AppUser actor;
  final String familyId;
  final Competition? initial;
  final ManagerScope scope;
  final List<Achievement> achievements;

  @override
  State<_CompetitionDialog> createState() => _CompetitionDialogState();
}

class _CompetitionDialogState extends State<_CompetitionDialog> {
  late final _tAr = TextEditingController(text: widget.initial?.titleAr ?? '');
  late final _tEn = TextEditingController(text: widget.initial?.titleEn ?? '');
  late final _dAr = TextEditingController(text: widget.initial?.descAr ?? '');
  late final _dEn = TextEditingController(text: widget.initial?.descEn ?? '');
  late final _p1 = TextEditingController(text: _prize(0));
  late final _p2 = TextEditingController(text: _prize(1));
  late final _p3 = TextEditingController(text: _prize(2));
  late final _ms = TextEditingController(text: (widget.initial?.milestones ?? const [50, 100, 200, 300]).join(','));
  late CompScope _scope = widget.initial?.scope ?? (widget.scope.wholeFamily ? CompScope.family : CompScope.group);
  late final Set<String> _groups = {...?widget.initial?.groupIds};
  late final Set<String> _stages = {...?widget.initial?.stageIds};
  late DateTime _start = widget.initial?.start ?? gamiNow().add(const Duration(hours: 1));
  late DateTime _end = widget.initial?.end ?? gamiNow().add(const Duration(days: 14));
  late Scoring _scoring = widget.initial?.scoring ?? Scoring.linked;
  late bool _auto = widget.initial?.autoEnroll ?? true;
  late bool _show = widget.initial?.showLeaderboard ?? true;
  late String? _ach = widget.initial?.achievementId;
  late String? _cover0 = widget.initial?.cover;
  String? _err;
  bool _busy = false;

  String _prize(int i) => (widget.initial != null && widget.initial!.prizePoints.length > i) ? '${widget.initial!.prizePoints[i]}' : '';

  @override
  void dispose() {
    for (final c in [_tAr, _tEn, _dAr, _dEn, _p1, _p2, _p3, _ms]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(bool publish) async {
    final prizes = [for (final c in [_p1, _p2, _p3]) if (_int(c) > 0) _int(c)];
    final ms = [for (final p in _ms.text.split(RegExp(r'[,،\s]+'))) if (int.tryParse(p) != null && int.parse(p) > 0) int.parse(p)];
    final old = widget.initial;
    final c = Competition(
      id: old?.id ?? _newId('GC'),
      familyId: widget.familyId,
      titleAr: _tAr.text,
      titleEn: _tEn.text,
      descAr: _dAr.text,
      descEn: _dEn.text,
      cover: _cover0,
      scope: _scope,
      groupIds: _scope == CompScope.group || _scope == CompScope.groups ? _groups.toList() : const [],
      stageIds: _scope == CompScope.family ? _stages.toList() : const [],
      familyIds: old?.familyIds ?? const [],
      managerIds: old?.managerIds ?? const [],
      start: _start,
      end: _end,
      status: publish ? GStatus.active : (old?.status ?? GStatus.draft),
      scoring: _scoring,
      autoEnroll: _auto,
      showLeaderboard: _show,
      prizePoints: prizes,
      achievementId: _ach,
      milestones: ms.isEmpty ? const [50, 100, 200, 300] : ms,
      createdBy: old?.createdBy ?? widget.actor.id,
      createdAt: old?.createdAt ?? gamiNow(),
      resultsPublishedAt: old?.resultsPublishedAt,
    );
    setState(() {
      _busy = true;
      _err = null;
    });
    final r = await _repo.saveCompetition(widget.actor, c);
    if (!mounted) return;
    if (r.failureOrNull != null) {
      setState(() {
        _busy = false;
        _err = gamiFail(context, r.failureOrNull!);
      });
    } else {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scopes = [if (widget.scope.wholeFamily) CompScope.family, CompScope.group, CompScope.groups, if (widget.initial?.scope == CompScope.crossFamily) CompScope.crossFamily];
    final stages = {for (final g in widget.scope.allGroups) g.stageId: g.stageName};
    final isDraft = widget.initial == null || widget.initial!.status == GStatus.draft;
    return _Frame(
      title: context.t(widget.initial == null ? 'gami.newCompetition' : 'gami.editCompetition'),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
        OutlinedButton(onPressed: _busy ? null : () => _save(false), child: Text(context.t(isDraft ? 'gami.saveDraft' : 'common.save'))),
        if (isDraft) FilledButton.icon(onPressed: _busy ? null : () => _save(true), icon: const Icon(Icons.rocket_launch_outlined, size: 18), label: Text(context.t('gami.publish'))),
      ],
      children: [
        if (_err != null) Container(width: double.infinity, margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppColors.dangerBg, borderRadius: BorderRadius.circular(10)), child: Text(_err!, style: AppText.body.copyWith(color: AppColors.danger))),
        _two(_field(_tAr, context.t('gami.titleAr'), max: 80), _field(_tEn, context.t('gami.titleEn'), max: 80)),
        _two(_field(_dAr, context.t('gami.descAr'), lines: 2), _field(_dEn, context.t('gami.descEn'), lines: 2)),
        _cover(context, _cover0, (v) => setState(() => _cover0 = v)),
        Text(context.t('gami.scope'), style: AppText.h3),
        const SizedBox(height: 6),
        Wrap(spacing: 6, children: [for (final s in scopes) ChoiceChip(label: Text(context.t(s.labelKey)), selected: _scope == s, onSelected: (_) => setState(() => _scope = s))]),
        const SizedBox(height: 8),
        if (_scope == CompScope.group || _scope == CompScope.groups) ...[
          Text(context.t(_scope == CompScope.group ? 'gami.pickOneGroup' : 'gami.pickGroups'), style: AppText.caption),
          Wrap(spacing: 6, runSpacing: 4, children: [
            for (final g in widget.scope.groups)
              FilterChip(
                label: Text('${g.stageName} · ${g.name}'),
                selected: _groups.contains(g.id),
                onSelected: (v) => setState(() {
                  if (_scope == CompScope.group) _groups.clear();
                  v ? _groups.add(g.id) : _groups.remove(g.id);
                }),
              ),
          ]),
        ],
        if (_scope == CompScope.family && stages.length > 1) ...[
          Text(context.t('gami.pickStages'), style: AppText.caption),
          Wrap(spacing: 6, runSpacing: 4, children: [for (final e in stages.entries) FilterChip(label: Text(e.value), selected: _stages.contains(e.key), onSelected: (v) => setState(() => v ? _stages.add(e.key) : _stages.remove(e.key)))]),
        ],
        const SizedBox(height: 10),
        _DateButton(label: context.t('gami.startsAt'), value: _start, onChanged: (d) => setState(() => _start = d)),
        _DateButton(label: context.t('gami.endsAt'), value: _end, onChanged: (d) => setState(() => _end = d)),
        Text(context.t('gami.scoring'), style: AppText.h3),
        Wrap(spacing: 6, children: [for (final s in Scoring.values) ChoiceChip(label: Text(context.t(s.labelKey)), selected: _scoring == s, onSelected: (_) => setState(() => _scoring = s))]),
        const SizedBox(height: 10),
        Text(context.t('gami.prizes'), style: AppText.h3),
        Row(children: [for (final c in [_p1, _p2, _p3]) Expanded(child: Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: _field(c, '#${[_p1, _p2, _p3].indexOf(c) + 1}', type: TextInputType.number)))]),
        Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DropdownButtonFormField<String?>(
              initialValue: widget.achievements.any((a) => a.id == _ach) ? _ach : null,
              decoration: InputDecoration(labelText: context.t('gami.winnerAchievement'), border: const OutlineInputBorder(), isDense: true),
              items: [DropdownMenuItem<String?>(value: null, child: Text(context.t('gami.none'))), for (final a in widget.achievements) DropdownMenuItem<String?>(value: a.id, child: Text(a.name(context.isArabic)))],
              onChanged: (v) => setState(() => _ach = v),
            ),
          ),
        _field(_ms, context.t('gami.milestones')),
        SwitchListTile(contentPadding: EdgeInsets.zero, dense: true, title: Text(context.t('gami.autoEnroll')), value: _auto, onChanged: (v) => setState(() => _auto = v)),
        SwitchListTile(contentPadding: EdgeInsets.zero, dense: true, title: Text(context.t('gami.showBoard')), value: _show, onChanged: (v) => setState(() => _show = v)),
      ],
    );
  }
}

// ═════════════════════════════════════════════════ challenge

Future<bool> editChallenge(BuildContext context, {required AppUser actor, required String familyId, Challenge? initial, required ManagerScope scope, required FamilyGamiConfig config, required List<Achievement> achievements, required List<Competition> competitions, required bool canShopPoints}) async {
  final ok = await showDialog<bool>(context: context, builder: (_) => _ChallengeDialog(actor: actor, familyId: familyId, initial: initial, scope: scope, config: config, achievements: achievements, competitions: competitions, canShopPoints: canShopPoints));
  return ok == true;
}

class _ChallengeDialog extends StatefulWidget {
  const _ChallengeDialog({required this.actor, required this.familyId, required this.initial, required this.scope, required this.config, required this.achievements, required this.competitions, required this.canShopPoints});

  final AppUser actor;
  final String familyId;
  final Challenge? initial;
  final ManagerScope scope;
  final FamilyGamiConfig config;
  final List<Achievement> achievements;
  final List<Competition> competitions;
  final bool canShopPoints;

  @override
  State<_ChallengeDialog> createState() => _ChallengeDialogState();
}

class _ChallengeDialogState extends State<_ChallengeDialog> {
  late final _tAr = TextEditingController(text: widget.initial?.titleAr ?? '');
  late final _tEn = TextEditingController(text: widget.initial?.titleEn ?? '');
  late final _dAr = TextEditingController(text: widget.initial?.descAr ?? '');
  late final _dEn = TextEditingController(text: widget.initial?.descEn ?? '');
  late final _rAr = TextEditingController(text: widget.initial?.requirementsAr ?? '');
  late final _rEn = TextEditingController(text: widget.initial?.requirementsEn ?? '');
  late final _pts = TextEditingController(text: '${widget.initial?.points ?? 100}');
  late final _shop = TextEditingController(text: '${widget.initial?.shopPoints ?? 0}');
  late final _max = TextEditingController(text: '${widget.initial?.maxParticipants ?? 0}');
  late bool _whole = widget.initial == null ? widget.scope.wholeFamily : widget.initial!.groupIds.isEmpty;
  late final Set<String> _groups = {...?widget.initial?.groupIds};
  late DateTime _start = widget.initial?.start ?? gamiNow().add(const Duration(hours: 1));
  late DateTime _end = widget.initial?.end ?? gamiNow().add(const Duration(days: 7));
  late EvidenceKind _ev = widget.initial?.evidence ?? EvidenceKind.text;
  late bool _appr = widget.initial?.approvalRequired ?? true;
  late bool _resub = widget.initial?.allowResubmit ?? true;
  late String _cat = widget.initial?.categoryId ?? (widget.config.categories.isEmpty ? '' : widget.config.categories.first.id);
  late String? _ach = widget.initial?.achievementId;
  late String? _comp = widget.initial?.competitionId;
  late String? _cover0 = widget.initial?.cover;
  String? _err;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_tAr, _tEn, _dAr, _dEn, _rAr, _rEn, _pts, _shop, _max]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(bool publish) async {
    final old = widget.initial;
    final c = Challenge(
      id: old?.id ?? _newId('CH'),
      familyId: widget.familyId,
      titleAr: _tAr.text,
      titleEn: _tEn.text,
      descAr: _dAr.text,
      descEn: _dEn.text,
      cover: _cover0,
      categoryId: _cat,
      groupIds: _whole ? const [] : _groups.toList(),
      competitionId: _comp,
      start: _start,
      end: _end,
      requirementsAr: _rAr.text,
      requirementsEn: _rEn.text,
      evidence: _ev,
      points: _int(_pts),
      shopPoints: widget.canShopPoints ? _int(_shop) : (old?.shopPoints ?? 0),
      achievementId: _ach,
      maxParticipants: _int(_max),
      approvalRequired: _appr,
      allowResubmit: _resub,
      status: publish ? GStatus.active : (old?.status ?? GStatus.draft),
      createdBy: old?.createdBy ?? widget.actor.id,
      createdAt: old?.createdAt ?? gamiNow(),
    );
    setState(() {
      _busy = true;
      _err = null;
    });
    final r = await _repo.saveChallenge(widget.actor, c);
    if (!mounted) return;
    if (r.failureOrNull != null) {
      setState(() {
        _busy = false;
        _err = gamiFail(context, r.failureOrNull!);
      });
    } else {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final isDraft = widget.initial == null || widget.initial!.status == GStatus.draft;
    return _Frame(
      title: context.t(widget.initial == null ? 'gami.newChallenge' : 'gami.editChallenge'),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
        OutlinedButton(onPressed: _busy ? null : () => _save(false), child: Text(context.t(isDraft ? 'gami.saveDraft' : 'common.save'))),
        if (isDraft) FilledButton.icon(onPressed: _busy ? null : () => _save(true), icon: const Icon(Icons.rocket_launch_outlined, size: 18), label: Text(context.t('gami.publish'))),
      ],
      children: [
        if (_err != null) Container(width: double.infinity, margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppColors.dangerBg, borderRadius: BorderRadius.circular(10)), child: Text(_err!, style: AppText.body.copyWith(color: AppColors.danger))),
        _two(_field(_tAr, context.t('gami.titleAr'), max: 80), _field(_tEn, context.t('gami.titleEn'), max: 80)),
        _two(_field(_dAr, context.t('gami.descAr'), lines: 2), _field(_dEn, context.t('gami.descEn'), lines: 2)),
        _two(_field(_rAr, context.t('gami.reqAr'), lines: 2), _field(_rEn, context.t('gami.reqEn'), lines: 2)),
        _cover(context, _cover0, (v) => setState(() => _cover0 = v)),
        if (widget.config.categories.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DropdownButtonFormField<String>(
              initialValue: widget.config.category(_cat) == null ? null : _cat,
              decoration: InputDecoration(labelText: context.t('gami.category'), border: const OutlineInputBorder(), isDense: true),
              items: [for (final k in widget.config.categories) DropdownMenuItem(value: k.id, child: Text(k.name(ar)))],
              onChanged: (v) => setState(() => _cat = v ?? ''),
            ),
          ),
        Text(context.t('gami.audience'), style: AppText.h3),
        Wrap(spacing: 6, children: [
          if (widget.scope.wholeFamily) ChoiceChip(label: Text(context.t('gami.wholeFamily')), selected: _whole, onSelected: (_) => setState(() => _whole = true)),
          ChoiceChip(label: Text(context.t('gami.selectedGroups')), selected: !_whole, onSelected: (_) => setState(() => _whole = false)),
        ]),
        if (!_whole) Wrap(spacing: 6, runSpacing: 4, children: [for (final g in widget.scope.groups) FilterChip(label: Text('${g.stageName} · ${g.name}'), selected: _groups.contains(g.id), onSelected: (v) => setState(() => v ? _groups.add(g.id) : _groups.remove(g.id)))]),
        const SizedBox(height: 10),
        _DateButton(label: context.t('gami.startsAt'), value: _start, onChanged: (d) => setState(() => _start = d)),
        _DateButton(label: context.t('gami.endsAt'), value: _end, onChanged: (d) => setState(() => _end = d)),
        _two(_field(_pts, context.t('gami.pointsReward'), type: TextInputType.number), _field(_max, context.t('gami.maxParticipants'), type: TextInputType.number)),
        if (widget.canShopPoints) _field(_shop, context.t('gami.shopPoints'), type: TextInputType.number),
        Text(context.t('gami.evidence'), style: AppText.h3),
        Wrap(spacing: 6, children: [for (final e in EvidenceKind.values) ChoiceChip(label: Text(context.t(e.labelKey)), selected: _ev == e, onSelected: (_) => setState(() => _ev = e))]),
        const SizedBox(height: 8),
        DropdownButtonFormField<String?>(
          initialValue: widget.achievements.any((a) => a.id == _ach) ? _ach : null,
          decoration: InputDecoration(labelText: context.t('gami.achievement'), border: const OutlineInputBorder(), isDense: true),
          items: [DropdownMenuItem<String?>(value: null, child: Text(context.t('gami.none'))), for (final a in widget.achievements) DropdownMenuItem<String?>(value: a.id, child: Text(a.name(ar)))],
          onChanged: (v) => setState(() => _ach = v),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String?>(
          initialValue: widget.competitions.any((a) => a.id == _comp) ? _comp : null,
          decoration: InputDecoration(labelText: context.t('gami.linkedCompetition'), border: const OutlineInputBorder(), isDense: true),
          items: [DropdownMenuItem<String?>(value: null, child: Text(context.t('gami.none'))), for (final a in widget.competitions) DropdownMenuItem<String?>(value: a.id, child: Text(a.title(ar)))],
          onChanged: (v) => setState(() => _comp = v),
        ),
        SwitchListTile(contentPadding: EdgeInsets.zero, dense: true, title: Text(context.t('gami.approvalRequired')), value: _appr, onChanged: (v) => setState(() => _appr = v)),
        SwitchListTile(contentPadding: EdgeInsets.zero, dense: true, title: Text(context.t('gami.allowResubmit')), value: _resub, onChanged: (v) => setState(() => _resub = v)),
      ],
    );
  }
}

// ═════════════════════════════════════════════════ achievement

Future<bool> editAchievement(BuildContext context, {required AppUser actor, required String familyId, Achievement? initial}) async {
  final ok = await showDialog<bool>(context: context, builder: (_) => _AchievementDialog(actor: actor, familyId: familyId, initial: initial));
  return ok == true;
}

class _AchievementDialog extends StatefulWidget {
  const _AchievementDialog({required this.actor, required this.familyId, required this.initial});

  final AppUser actor;
  final String familyId;
  final Achievement? initial;

  @override
  State<_AchievementDialog> createState() => _AchievementDialogState();
}

class _AchievementDialogState extends State<_AchievementDialog> {
  late final _nAr = TextEditingController(text: widget.initial?.nameAr ?? '');
  late final _nEn = TextEditingController(text: widget.initial?.nameEn ?? '');
  late final _dAr = TextEditingController(text: widget.initial?.descAr ?? '');
  late final _dEn = TextEditingController(text: widget.initial?.descEn ?? '');
  late AchievementKind _kind = widget.initial?.kind ?? AchievementKind.badge;
  late String _icon = widget.initial?.icon ?? 'emoji_events';
  late int _color = widget.initial?.color ?? gamiPalette.first;
  late String? _image = widget.initial?.image;
  late bool _enabled = widget.initial?.enabled ?? true;
  String? _err;

  @override
  void dispose() {
    for (final c in [_nAr, _nEn, _dAr, _dEn]) {
      c.dispose();
    }
    super.dispose();
  }

  Achievement get _a => Achievement(id: widget.initial?.id ?? _newId('GA'), familyId: widget.familyId, nameAr: _nAr.text, nameEn: _nEn.text, descAr: _dAr.text, descEn: _dEn.text, kind: _kind, icon: _icon, image: _image, color: _color, enabled: _enabled);

  Future<void> _save() async {
    final r = await _repo.saveAchievement(widget.actor, _a);
    if (!mounted) return;
    if (r.failureOrNull != null) {
      setState(() => _err = gamiFail(context, r.failureOrNull!));
    } else {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) => _Frame(
    title: context.t(widget.initial == null ? 'gami.newAchievement' : 'gami.editAchievement'),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))), FilledButton(onPressed: _save, child: Text(context.t('common.save')))],
    children: [
      if (_err != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_err!, style: AppText.body.copyWith(color: AppColors.danger))),
      Center(child: Padding(padding: const EdgeInsets.only(bottom: 12), child: AchievementBadge(achievement: _a, size: 84))),
      _two(_field(_nAr, context.t('gami.nameAr'), max: 60), _field(_nEn, context.t('gami.nameEn'), max: 60)),
      _two(_field(_dAr, context.t('gami.descAr'), lines: 2), _field(_dEn, context.t('gami.descEn'), lines: 2)),
      Text(context.t('gami.kind'), style: AppText.h3),
      Wrap(spacing: 6, children: [for (final k in AchievementKind.values) ChoiceChip(label: Text(context.t(k.labelKey)), selected: _kind == k, onSelected: (_) => setState(() => _kind = k))]),
      if (_kind == AchievementKind.image) _cover(context, _image, (v) => setState(() => _image = v)),
      const SizedBox(height: 8),
      Text(context.t('gami.icon'), style: AppText.h3),
      Wrap(spacing: 4, children: [for (final e in gamiIcons.entries) IconButton(isSelected: _icon == e.key, style: IconButton.styleFrom(backgroundColor: _icon == e.key ? AppColors.blush : null), onPressed: () => setState(() => _icon = e.key), icon: Icon(e.value))]),
      Text(context.t('gami.color'), style: AppText.h3),
      Wrap(spacing: 8, children: [for (final c in gamiPalette) InkWell(onTap: () => setState(() => _color = c), child: Container(width: 30, height: 30, decoration: BoxDecoration(shape: BoxShape.circle, color: Color(c), border: Border.all(color: _color == c ? AppColors.textDark : Colors.transparent, width: 3))))]),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('gami.enabled')), value: _enabled, onChanged: (v) => setState(() => _enabled = v)),
    ],
  );
}
