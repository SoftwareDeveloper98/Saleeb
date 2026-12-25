import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/media/media_models.dart';
import 'package:saleeb_app/core/media/media_selector.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/management/domain/management_domain.dart';
import 'package:saleeb_app/features/management/presentation/management_frame.dart';

/// Events management. One screen for the web dashboard (`embedded`) and the
/// phone; every button is shown only when the user holds the matching
/// `events.*` action, and the repository checks it again.
class EventsManagementPage extends StatefulWidget {
  const EventsManagementPage({this.embedded = false, super.key});

  final bool embedded;

  @override
  State<EventsManagementPage> createState() => _EventsManagementPageState();
}

class _EventsManagementPageState extends State<EventsManagementPage> {
  final _repo = sl<EventAdminRepository>();
  final _authz = sl<AuthorizationService>();
  List<ManagedEvent> _events = const [];
  bool _loading = true;
  bool _failed = false;
  String _filter = 'all';

  AppUser get _me => context.me;
  bool _can(String a) => _authz.can(_me, 'events', a);

  @override
  void initState() {
    super.initState();
    _authz.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _authz.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    final r = await _repo.events(_me);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failed = r.isErr;
      _events = r.valueOrNull ?? const [];
    });
  }

  Future<void> _do(Future<dynamic> Function() action, {String? ok}) async {
    final res = await action();
    if (!mounted) return;
    final f = (res as dynamic).failureOrNull;
    if (f != null) {
      await AppDialogs.failure(context, f);
    } else if (ok != null) {
      showAppSnack(context, context.t(ok));
    }
    await _load();
  }

  Future<void> _edit([ManagedEvent? e]) async {
    final draft = await showDialog<EventDraft>(context: context, builder: (_) => _EventForm(existing: e));
    if (draft == null || !mounted) return;
    await _do(() => _repo.save(_me, draft), ok: 'evm.saved');
  }

  Future<void> _registrations(ManagedEvent e) async {
    await showDialog<void>(context: context, builder: (_) => _RegistrationsDialog(event: e, repo: _repo, me: _me));
    await _load();
  }

  Future<void> _announce(ManagedEvent e) async {
    final c = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('evm.announce')),
        content: TextField(controller: c, maxLines: 4, decoration: InputDecoration(labelText: ctx.t('evm.message'), helperText: ctx.t('evm.announceHint'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('common.cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(ctx.t('evm.send'))),
        ],
      ),
    );
    if (text == null || !mounted) return;
    await _do(() => _repo.announce(_me, e.id, text), ok: 'evm.announced');
  }

  Future<void> _history(ManagedEvent e) async {
    final r = await _repo.history(_me, e.id);
    if (!mounted) return;
    final log = r.valueOrNull ?? const [];
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('evm.history')),
        content: SizedBox(
          width: 480,
          child: log.isEmpty
              ? Text(ctx.t('evm.noHistory'))
              : ListView(
                  shrinkWrap: true,
                  children: [
                    for (final h in log)
                      ListTile(dense: true, title: Text('${ctx.t('evm.log.${h.action}')}${h.detail.isEmpty ? '' : ' · ${h.detail}'}'), subtitle: Text('${h.actorName} · ${formatWhen(ctx, h.at)}')),
                  ],
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('common.close')))],
      ),
    );
  }

  Future<void> _delete(ManagedEvent e) async {
    final ok = await AppDialogs.confirm(context, destructive: true, message: context.t('evm.deleteQ'), confirmLabel: context.t('common.delete'));
    if (ok && mounted) await _do(() => _repo.delete(_me, e.id));
  }

  Color _statusColor(String s) => switch (s) { 'published' => AppColors.success, 'archived' => AppColors.neutral, _ => AppColors.warning };

  Widget _card(BuildContext context, ManagedEvent e) {
    Widget btn(IconData i, String tip, VoidCallback f) => IconButton(tooltip: tip, onPressed: f, icon: Icon(i, size: 20));
    return SaleebCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (e.image != null && e.image!.isNotEmpty) ...[
                ClipRRect(borderRadius: BorderRadius.circular(12), child: AppImage(e.image!, width: 64, height: 64)),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.displayTitle, style: AppText.h3, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text(formatWhen(context, e.startsAt), style: AppText.caption),
                    if (e.displayLocation.isNotEmpty) Text(e.displayLocation, style: AppText.caption),
                  ],
                ),
              ),
              StatusChip(context.t('evm.status.${e.status}'), _statusColor(e.status)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${context.t('evm.registered')}: ${context.l10n.number(e.registered.length)}${e.capacity > 0 ? ' / ${context.l10n.number(e.capacity)}' : ''}  ·  ${context.t('evm.attended')}: ${context.l10n.number(e.attended.length)}',
            style: AppText.caption,
          ),
          Wrap(
            children: [
              if (_can('publish') && !e.archived)
                TextButton.icon(
                  onPressed: () => _do(() => _repo.setPublished(_me, e.id, !e.published)),
                  icon: Icon(e.published ? Icons.visibility_off_outlined : Icons.public, size: 18),
                  label: Text(context.t(e.published ? 'evm.unpublish' : 'evm.publish')),
                ),
              if (_can('edit')) btn(Icons.edit_outlined, context.t('common.edit'), () => _edit(e)),
              if (_can('manage_registrations') || _can('track_attendance')) btn(Icons.groups_outlined, context.t('evm.registrations'), () => _registrations(e)),
              if (_can('announce')) btn(Icons.campaign_outlined, context.t('evm.announce'), () => _announce(e)),
              if (_can('view')) btn(Icons.history, context.t('evm.history'), () => _history(e)),
              if (_can('delete'))
                btn(e.archived ? Icons.unarchive_outlined : Icons.archive_outlined, context.t(e.archived ? 'evm.restore' : 'evm.archive'), () => _do(() => _repo.setArchived(_me, e.id, !e.archived))),
              if (_can('delete')) btn(Icons.delete_outline, context.t('common.delete'), () => _delete(e)),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = [for (final e in _events) if (_filter == 'all' || e.status == _filter) e];
    return ManagementFrame(
      title: context.t('dash.m.events'),
      embedded: widget.embedded,
      actions: [if (_can('create')) PrimaryButton(label: context.t('evm.new'), icon: Icons.add, dense: true, onPressed: _edit)],
      child: _loading
          ? const SkeletonScreen()
          : _failed
          ? ErrorState(onRetry: _load)
          : ListView(
              padding: widget.embedded ? EdgeInsets.zero : const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                if (!widget.embedded && _can('create')) ...[PrimaryButton(label: context.t('evm.new'), icon: Icons.add, onPressed: _edit), const SizedBox(height: 10)],
                Wrap(
                  spacing: 8,
                  children: [
                    for (final f in const ['all', 'published', 'draft', 'archived'])
                      ChoiceChip(label: Text(context.t('evm.filter.$f')), selected: _filter == f, onSelected: (_) => setState(() => _filter = f)),
                  ],
                ),
                const SizedBox(height: 10),
                if (shown.isEmpty) ConstrainedBox(constraints: const BoxConstraints(minHeight: 180), child: EmptyState(title: context.t('evm.empty'))) else for (final e in shown) _card(context, e),
              ],
            ),
    );
  }
}

class _EventForm extends StatefulWidget {
  const _EventForm({this.existing});

  final ManagedEvent? existing;

  @override
  State<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<_EventForm> {
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _titleEn = TextEditingController(text: widget.existing?.titleEn);
  late final _desc = TextEditingController(text: widget.existing?.description);
  late final _descEn = TextEditingController(text: widget.existing?.descriptionEn);
  late final _loc = TextEditingController(text: widget.existing?.location);
  late final _locEn = TextEditingController(text: widget.existing?.locationEn);
  late final _cap = TextEditingController(text: '${widget.existing?.capacity ?? 0}');
  late DateTime _when = widget.existing?.startsAt ?? DateTime.now().add(const Duration(days: 7));
  late String? _image = widget.existing?.image;

  @override
  void dispose() {
    _title.dispose();
    _titleEn.dispose();
    _desc.dispose();
    _descEn.dispose();
    _loc.dispose();
    _locEn.dispose();
    _cap.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(context: context, initialDate: _when, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_when));
    setState(() => _when = DateTime(d.year, d.month, d.day, t?.hour ?? _when.hour, t?.minute ?? _when.minute));
  }

  Future<void> _pickImage() async {
    final ref = await pickManagedImage(context, const MediaFieldSpec(feature: 'event', category: MediaCategory.events, aspect: 1.8));
    if (ref != null && mounted) setState(() => _image = ref);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.t(widget.existing == null ? 'evm.new' : 'evm.edit')),
    content: SizedBox(
      width: 460,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _title, decoration: InputDecoration(labelText: context.t('events.fieldTitle'))),
            TextField(controller: _titleEn, decoration: InputDecoration(labelText: context.t('events.fieldTitleEn'))),
            TextField(controller: _desc, maxLines: 3, decoration: InputDecoration(labelText: context.t('events.fieldDescription'))),
            TextField(controller: _descEn, maxLines: 3, decoration: InputDecoration(labelText: context.t('events.fieldDescriptionEn'))),
            TextField(controller: _loc, decoration: InputDecoration(labelText: context.t('events.fieldLocation'))),
            TextField(controller: _locEn, decoration: InputDecoration(labelText: context.t('events.fieldLocationEn'))),
            TextField(controller: _cap, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.t('events.fieldCapacity'), helperText: context.t('evm.capacityHint'))),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(onPressed: _pickDate, icon: const Icon(Icons.event), label: Text(formatWhen(context, _when))),
                OutlinedButton.icon(onPressed: _pickImage, icon: const Icon(Icons.image_outlined), label: Text(context.t(_image == null ? 'evm.addImage' : 'evm.changeImage'))),
                if (_image != null) TextButton(onPressed: () => setState(() => _image = null), child: Text(context.t('evm.removeImage'))),
              ],
            ),
            if (_image != null) Padding(padding: const EdgeInsets.only(top: 8), child: ClipRRect(borderRadius: BorderRadius.circular(12), child: AppImage(_image!, height: 120, width: 220))),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
      TextButton(
        onPressed: () => Navigator.pop(
          context,
          EventDraft(
            id: widget.existing?.id,
            type: widget.existing?.type ?? 'event',
            title: _title.text,
            titleEn: _titleEn.text,
            description: _desc.text,
            descriptionEn: _descEn.text,
            location: _loc.text,
            locationEn: _locEn.text,
            startsAt: _when,
            capacity: int.tryParse(_cap.text.trim()) ?? 0,
            image: _image,
          ),
        ),
        child: Text(context.t('common.save')),
      ),
    ],
  );
}

class _RegistrationsDialog extends StatefulWidget {
  const _RegistrationsDialog({required this.event, required this.repo, required this.me});

  final ManagedEvent event;
  final EventAdminRepository repo;
  final AppUser me;

  @override
  State<_RegistrationsDialog> createState() => _RegistrationsDialogState();
}

class _RegistrationsDialogState extends State<_RegistrationsDialog> {
  List<EventRegistration> _list = const [];
  List<EventRegistration> _cands = const [];
  bool _loading = true;
  String? _add;

  AuthorizationService get _authz => sl<AuthorizationService>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await widget.repo.registrations(widget.me, widget.event.id);
    final c = _authz.can(widget.me, 'events', 'manage_registrations') ? await widget.repo.candidates(widget.me, widget.event.id) : null;
    if (!mounted) return;
    setState(() {
      _loading = false;
      _list = r.valueOrNull ?? const [];
      _cands = c?.valueOrNull ?? const [];
      _add = null;
    });
  }

  Future<void> _run(Future<dynamic> Function() f) async {
    final res = await f();
    final fail = (res as dynamic).failureOrNull;
    if (fail != null && mounted) await AppDialogs.failure(context, fail);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final canManage = _authz.can(widget.me, 'events', 'manage_registrations');
    final canTrack = _authz.can(widget.me, 'events', 'track_attendance');
    return AlertDialog(
      title: Text('${context.t('evm.registrations')} · ${widget.event.displayTitle}'),
      content: SizedBox(
        width: 480,
        child: _loading
            ? const SkeletonScreen(count: 1, itemHeight: 56, padding: EdgeInsets.all(8))
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (canManage && _cands.isNotEmpty)
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: _add,
                            decoration: InputDecoration(labelText: context.t('evm.addParticipant')),
                            items: [for (final c in _cands) DropdownMenuItem(value: c.userId, child: Text(c.name, overflow: TextOverflow.ellipsis))],
                            onChanged: (v) => setState(() => _add = v),
                          ),
                        ),
                        IconButton(onPressed: _add == null ? null : () => _run(() => widget.repo.addRegistration(widget.me, widget.event.id, _add!)), icon: const Icon(Icons.person_add_alt_1)),
                      ],
                    ),
                  Flexible(
                    child: _list.isEmpty
                        ? Padding(padding: const EdgeInsets.all(16), child: Text(context.t('evm.noRegistrations')))
                        : ListView(
                            shrinkWrap: true,
                            children: [
                              for (final r in _list)
                                ListTile(
                                  dense: true,
                                  leading: canTrack
                                      ? Checkbox(value: r.attended, onChanged: (v) => _run(() => widget.repo.setAttended(widget.me, widget.event.id, r.userId, v ?? false)))
                                      : Icon(r.attended ? Icons.check_circle : Icons.circle_outlined, color: r.attended ? AppColors.success : null),
                                  title: Text(r.name),
                                  trailing: canManage ? IconButton(icon: const Icon(Icons.person_remove_outlined), onPressed: () => _run(() => widget.repo.removeRegistration(widget.me, widget.event.id, r.userId))) : null,
                                ),
                            ],
                          ),
                  ),
                ],
              ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.close')))],
    );
  }
}
