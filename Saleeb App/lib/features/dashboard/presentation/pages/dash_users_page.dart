import 'dart:convert';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/auth/rbac_store.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart';
import 'package:saleeb_app/features/dashboard/domain/user_admin.dart';
import 'package:saleeb_app/features/dashboard/presentation/widgets/dash_widgets.dart';

String roleLabel(BuildContext c, ManagedUser u) {
  final custom = u.customRoleId == null ? null : Rbac.customRole(u.customRoleId!);
  if (custom != null) return c.isArabic ? custom.nameAr : custom.nameEn;
  return c.t(u.role.labelKey);
}

class DashUsersPage extends StatefulWidget {
  const DashUsersPage({super.key});

  @override
  State<DashUsersPage> createState() => _DashUsersPageState();
}

class _DashUsersPageState extends State<DashUsersPage> {
  final _repo = sl<UserAdminRepository>();
  List<ManagedUser>? _users;
  List<PendingStudentRegistration> _pendingRegistrations = const [];
  UserLookups? _lookups;
  Object? _error;
  int _tab = 0;
  String? _grade;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final me = context.me;
    final r = await _repo.list(me);
    final l = await _repo.lookups();
    final pending = await _repo.pendingRegistrations(me);
    if (!mounted) return;
    setState(() {
      _users = r.valueOrNull;
      _error = r.failureOrNull;
      _lookups = l.valueOrNull;
      _pendingRegistrations = pending.valueOrNull ?? const [];
    });
  }

  bool _canManage(AppUser me, ManagedUser u) => u.isStudent
      ? Rbac.can(me, Permission.manageStudents, classId: u.classId, familyId: u.familyId, churchId: 'CH-001')
      : Rbac.has(me, Permission.manageUsers) && (u.role != UserRole.admin || me.role == UserRole.admin);

  Future<void> _edit({ManagedUser? user, required bool student}) async {
    final lookups = _lookups;
    if (lookups == null) return;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _UserDialog(repo: _repo, lookups: lookups, existing: user, student: student, actor: context.me),
    );
    if (saved == true && mounted) {
      showAppSnackSafe(context, context.t('users.saved'));
      await _load();
    }
  }

  Future<void> _run(Future<dynamic> Function() action, String doneKey) async {
    final r = await action();
    await sl<RbacStore>().save();
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) {
      showFailure(context, f);
    } else {
      showAppSnackSafe(context, context.t(doneKey));
    }
    await _load();
  }

  Future<void> _reviewPending(PendingStudentRegistration item, {required bool approve}) async {
    String? reason;
    if (approve) {
      if (!await AppDialogs.confirm(context, title: context.t('users.approveRegistration'), message: context.t('users.approveRegistrationConfirm', {'name': item.fullName}), confirmLabel: context.t('users.approve'))) return;
    } else {
      final controller = TextEditingController();
      reason = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(ctx.t('users.rejectRegistration')),
          content: TextField(controller: controller, autofocus: true, maxLength: 500, maxLines: 3, decoration: InputDecoration(labelText: ctx.t('users.rejectionReason'))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('common.cancel'))),
            FilledButton(onPressed: () { if (controller.text.trim().isNotEmpty) Navigator.pop(ctx, controller.text.trim()); }, child: Text(ctx.t('users.reject'))),
          ],
        ),
      );
      controller.dispose();
      if (reason == null || !mounted) return;
    }
    if (!mounted) return;
    final result = await _repo.reviewRegistration(context.me, item.id, approve: approve, rejectionReason: reason);
    if (!mounted) return;
    final failure = result.failureOrNull;
    if (failure != null) {
      showFailure(context, failure);
      return;
    }
    showAppSnackSafe(context, context.t(approve ? 'users.registrationApproved' : 'users.registrationRejected'));
    await _load();
  }

  Future<void> _resetPassword(ManagedUser u) async {
    final c = TextEditingController();
    final pw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('users.resetPw')),
        content: TextField(controller: c, obscureText: false, decoration: InputDecoration(labelText: ctx.t('users.newPassword'))),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('common.cancel'))), FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(ctx.t('common.save')))],
      ),
    );
    c.dispose();
    if (pw == null || !mounted) return;
    await _run(() => _repo.resetPassword(context.me, u.id, pw), 'users.saved');
  }

  Future<void> _delete(ManagedUser u) async {
    final ok = await AppDialogs.confirm(context, destructive: true, title: context.t('users.deleteTitle'), message: context.t('users.deleteBody', {'name': u.fullName}), confirmLabel: context.t('common.delete'));
    if (ok && mounted) await _run(() => _repo.delete(context.me, u.id), 'users.deleted');
  }

  Future<void> _downloadTemplate(String format) async {
    final result = await _repo.downloadImportTemplate(format);
    if (!mounted) return;
    final failure = result.failureOrNull;
    if (failure != null) return showFailure(context, failure);
    await _saveImportFile(
      result.valueOrNull ?? const [],
      'saleeb-users-template.$format',
      format == 'csv' ? 'text/csv' : 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
  }

  Future<void> _saveImportFile(List<int> bytes, String name, String mime) async {
    final data = Uint8List.fromList(bytes);
    final file = XFile.fromData(data, mimeType: mime, name: name);
    try {
      final location = await getSaveLocation(suggestedName: name);
      if (location == null) return;
      await file.saveTo(location.path);
      if (mounted) showAppSnackSafe(context, context.t('users.import.fileSaved'));
      return;
    } on Object {
      // Mobile platforms may not provide a save-location dialog; use their
      // native share sheet as a safe fallback instead of writing to a guessed path.
    }
    await SharePlus.instance.share(ShareParams(files: [file], subject: name));
  }

  Future<void> _pickImportFile() async {
    final file = await openFile(
      acceptedTypeGroups: [
        const XTypeGroup(label: 'User import files', extensions: ['csv', 'xlsx']),
      ],
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      showAppSnackSafe(context, context.t('users.import.fileSizeError'));
      return;
    }
    final previewResult = await _repo.previewImport(bytes, file.name);
    if (!mounted) return;
    final failure = previewResult.failureOrNull;
    if (failure != null) return showFailure(context, failure);
    final preview = previewResult.valueOrNull;
    if (preview == null) return;
    final outcome = await showDialog<UserImportOutcome>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _UserImportPreviewDialog(
        repo: _repo,
        bytes: bytes,
        fileName: file.name,
        preview: preview,
      ),
    );
    if (outcome == null || !mounted) return;
    await _load();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.t('users.import.complete')),
        content: Text(context.t('users.import.result', {
          'imported': context.l10n.number(outcome.imported),
          'failed': context.l10n.number(outcome.failed),
        })),
        actions: [
          if (outcome.errors.isNotEmpty)
            TextButton.icon(
              onPressed: () => _downloadImportErrors(outcome.errors),
              icon: const Icon(Icons.download_outlined),
              label: Text(context.t('users.import.errorReport')),
            ),
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(context.t('common.close'))),
        ],
      ),
    );
  }

  Future<void> _downloadImportErrors(List<UserImportFailure> errors) async {
    final buffer = StringBuffer('\uFEFFrow,fullName,role,phone,email,errors\r\n');
    String csv(String value) {
      final safe = value.trimLeft().startsWith(RegExp(r'[=+\-@]')) ? "'$value" : value;
      return '"${safe.replaceAll('"', '""')}"';
    }
    for (final row in errors) {
      buffer.writeln([
        row.rowNumber.toString(),
        row.fullName,
        row.role,
        row.phone,
        row.email ?? '',
        row.errors.join(' | '),
      ].map(csv).join(','));
    }
    await _saveImportFile(
      utf8.encode(buffer.toString()),
      'saleeb-user-import-errors.csv',
      'text/csv',
    );
  }

  Future<void> _exportRealUsers() async {
    final lookups = _lookups;
    if (lookups == null) {
      showAppSnackSafe(context, context.t('users.import.lookupsUnavailable'));
      return;
    }
    final request = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _UserExportDialog(lookups: lookups),
    );
    if (request == null || !mounted) return;
    final result = await _repo.exportRealUserData(request);
    if (!mounted) return;
    final failure = result.failureOrNull;
    if (failure != null) return showFailure(context, failure);
    final format = request['format'] as String? ?? 'csv';
    await _saveImportFile(
      result.valueOrNull ?? const [],
      'saleeb-user-export.$format',
      format == 'csv' ? 'text/csv' : 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    if (_users == null && _error == null) return const SkeletonScreen();
    if (_error != null) return Center(child: Text(context.t('state.unauthorizedMsg')));
    final all = _users!;
    final hasStaff = all.any((u) => !u.isStudent);
    final students = [for (final u in all) if (u.isStudent) u];
    final staff = [for (final u in all) if (!u.isStudent) u];
    final tab = hasStaff ? _tab : 0;
    final canCreateStudent = Rbac.has(me, Permission.manageStudents);
    final canCreateStaff = Rbac.has(me, Permission.manageUsers);
    final canImportUsers = canCreateStudent || canCreateStaff;
    final canExportRealData = me.role == UserRole.admin;
    final gradeName = {for (final g in _lookups?.grades ?? const <Option>[]) g.id: g.displayName};
    final className = {for (final g in _lookups?.classes ?? const <Option>[]) g.id: g.displayName};
    final shownStudents = _grade == null ? students : [for (final s in students) if (s.gradeId == _grade) s];

    Widget actions(ManagedUser u) {
      if (!_canManage(me, u)) return const SizedBox.shrink();
      return Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(tooltip: context.t('common.edit'), icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(user: u, student: u.isStudent)),
        PopupMenuButton<String>(
          onSelected: (v) {
            switch (v) {
              case 'active':
                _run(() => _repo.setActive(me, u.id, !u.active), 'users.saved');
              case 'pw':
                _resetPassword(u);
              case 'del':
                _delete(u);
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: 'active', child: Text(context.t(u.active ? 'users.deactivate' : 'users.activate'))),
            PopupMenuItem(value: 'pw', child: Text(context.t('users.resetPw'))),
            if (u.id != me.id) PopupMenuItem(value: 'del', child: Text(context.t('common.delete'))),
          ],
        ),
      ]);
    }

    Widget status(ManagedUser u) => Pill(context.t(u.active ? 'users.active' : 'users.inactive'), color: u.active ? AppColors.success : AppColors.textMuted);

    return ListView(
      children: [
        Row(children: [
          Expanded(child: Text(context.t('dash.m.users'), style: AppText.h1)),
          if (tab == 0 && canCreateStudent) PrimaryButton(icon: Icons.person_add_alt_1, label: context.t('users.newStudent'), onPressed: () => _edit(student: true)),
          if (tab == 1 && canCreateStaff) PrimaryButton(icon: Icons.badge_outlined, label: context.t('users.newStaff'), onPressed: () => _edit(student: false)),
        ]),
        Text(context.t('dash.scopeHint'), style: AppText.bodyMuted),
        if (canImportUsers || canExportRealData) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (canImportUsers) ...[
                OutlinedButton.icon(
                  onPressed: () => _downloadTemplate('csv'),
                  icon: const Icon(Icons.download_outlined),
                  label: Text(context.t('users.import.templateCsv')),
                ),
                OutlinedButton.icon(
                  onPressed: () => _downloadTemplate('xlsx'),
                  icon: const Icon(Icons.download_outlined),
                  label: Text(context.t('users.import.templateXlsx')),
                ),
                FilledButton.tonalIcon(
                  onPressed: _pickImportFile,
                  icon: const Icon(Icons.upload_file_rounded),
                  label: Text(context.t('users.import.importUsers')),
                ),
              ],
              if (canExportRealData)
                OutlinedButton.icon(
                  onPressed: _exportRealUsers,
                  icon: const Icon(Icons.admin_panel_settings_outlined),
                  label: Text(context.t('users.import.exportRealData')),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (hasStaff)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SegmentedButton<int>(
              segments: [ButtonSegment(value: 0, label: Text('${context.t('dash.s.students')} (${students.length})')), ButtonSegment(value: 1, label: Text('${context.t('dash.s.staff')} (${staff.length})'))],
              selected: {tab},
              onSelectionChanged: (v) => setState(() => _tab = v.first),
            ),
          ),
        if (tab == 0 && _pendingRegistrations.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${context.t('users.pendingRegistrations')} (${_pendingRegistrations.length})', style: AppText.h3),
                  const SizedBox(height: 8),
                  for (final p in _pendingRegistrations)
                    Card(
                      color: AppColors.cream,
                      child: ExpansionTile(
                        leading: const Icon(Icons.hourglass_top_rounded, color: AppColors.warning),
                        title: Text(p.fullName),
                        subtitle: Text('${p.phone} · ${p.displayFamilyName} · ${p.displayStageName} / ${p.displayGroupName}'),
                        childrenPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
                        children: [
                          for (final line in <String>[
                            if (p.nationalId != null) '${context.t('auth.nationalId')}: ${p.nationalId}',
                            if (p.guardianName?.isNotEmpty == true) '${context.t('users.guardianName')}: ${p.guardianName}',
                            if (p.guardianPhone?.isNotEmpty == true) '${context.t('users.guardianPhone')}: ${p.guardianPhone}',
                            if (p.fatherPhone?.isNotEmpty == true) '${context.t('auth.fatherPhone')}: ${p.fatherPhone}',
                            if (p.motherPhone?.isNotEmpty == true) '${context.t('auth.motherPhone')}: ${p.motherPhone}',
                            if (p.confessionFather?.isNotEmpty == true) '${context.t('auth.confessionFather')}: ${p.confessionFather}',
                            if (p.confessionChurch?.isNotEmpty == true) '${context.t('auth.confessionChurch')}: ${p.confessionChurch}',
                            '${context.t('auth.isDeacon')}: ${context.t(p.isDeacon ? 'common.yes' : 'common.no')}',
                            '${context.t('auth.outsideArea')}: ${context.t(p.outsideArea ? 'common.yes' : 'common.no')}',
                            if (p.whatsAppPhone?.isNotEmpty == true) '${context.t('auth.whatsAppPhone')}: ${p.whatsAppPhone}',
                            if (p.registrationNotes?.isNotEmpty == true) '${context.t('auth.registrationNotes')}: ${p.registrationNotes}',
                          ])
                            Align(alignment: AlignmentDirectional.centerStart, child: Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(line))),
                          const SizedBox(height: 10),
                          Wrap(spacing: 8, children: [
                            FilledButton.icon(onPressed: () => _reviewPending(p, approve: true), icon: const Icon(Icons.check_rounded), label: Text(context.t('users.approve'))),
                            OutlinedButton.icon(onPressed: () => _reviewPending(p, approve: false), icon: const Icon(Icons.close_rounded), label: Text(context.t('users.reject'))),
                          ]),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (tab == 0)
          PagedTable<ManagedUser>(
            rows: shownStudents,
            searchText: (r) => '${r.fullName} ${r.phone} ${gradeName[r.gradeId] ?? ''} ${className[r.classId] ?? ''}',
            onTap: (r) => context.push(AppRoutes.staffStudent(r.id)),
            actions: actions,
            toolbar: [
              DropdownButton<String?>(
                value: _grade,
                hint: Text(context.t('dash.allGrades')),
                items: [DropdownMenuItem<String?>(value: null, child: Text(context.t('dash.allGrades'))), for (final g in _lookups?.grades ?? const <Option>[]) DropdownMenuItem(value: g.id, child: Text(g.displayName))],
                onChanged: (v) => setState(() => _grade = v),
              ),
            ],
            cols: [
              TableCol(context.t('dash.c.name'), (r) => r.fullName, sort: (r) => r.fullName),
              TableCol(context.t('users.phone'), (r) => r.phone),
              TableCol(context.t('dash.c.grade'), (r) => gradeName[r.gradeId] ?? '—', sort: (r) => gradeName[r.gradeId] ?? ''),
              TableCol(context.t('dash.c.class'), (r) => className[r.classId] ?? '—', sort: (r) => className[r.classId] ?? ''),
              TableCol(context.t('wheel.a.status'), (r) => context.t(r.active ? 'users.active' : 'users.inactive'), cell: status),
            ],
          )
        else
          PagedTable<ManagedUser>(
            rows: staff,
            searchText: (r) => '${r.fullName} ${r.phone} ${roleLabel(context, r)}',
            actions: actions,
            cols: [
              TableCol(context.t('dash.c.name'), (r) => r.fullName, sort: (r) => r.fullName),
              TableCol(context.t('users.phone'), (r) => r.phone),
              TableCol(context.t('dash.c.role'), (r) => roleLabel(context, r), sort: (r) => roleLabel(context, r), cell: (r) => Pill(roleLabel(context, r))),
              TableCol(context.t('wheel.a.status'), (r) => context.t(r.active ? 'users.active' : 'users.inactive'), cell: status),
            ],
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}

void showAppSnackSafe(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

class _UserImportPreviewDialog extends StatefulWidget {
  const _UserImportPreviewDialog({
    required this.repo,
    required this.bytes,
    required this.fileName,
    required this.preview,
  });

  final UserAdminRepository repo;
  final List<int> bytes;
  final String fileName;
  final UserImportPreview preview;

  @override
  State<_UserImportPreviewDialog> createState() => _UserImportPreviewDialogState();
}

class _UserImportPreviewDialogState extends State<_UserImportPreviewDialog> {
  bool _busy = false;

  Future<void> _import() async {
    setState(() => _busy = true);
    final result = await widget.repo.importUsers(widget.bytes, widget.fileName);
    if (!mounted) return;
    setState(() => _busy = false);
    final failure = result.failureOrNull;
    if (failure != null) return showFailure(context, failure);
    final outcome = result.valueOrNull;
    if (outcome != null) Navigator.pop(context, outcome);
  }

  @override
  Widget build(BuildContext context) {
    final preview = widget.preview;
    final size = MediaQuery.sizeOf(context);
    return AlertDialog(
      title: Text(context.t('users.import.previewTitle')),
      content: SizedBox(
        width: size.width < 760 ? size.width - 56 : 680,
        height: size.height * 0.62,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.t('users.import.previewSummary', {
              'total': context.l10n.number(preview.totalRows),
              'valid': context.l10n.number(preview.validRows),
              'invalid': context.l10n.number(preview.invalidRows),
            }), style: AppText.body),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.separated(
                itemCount: preview.rows.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final row = preview.rows[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      row.isValid ? Icons.check_circle_outline : Icons.error_outline,
                      color: row.isValid ? AppColors.success : AppColors.danger,
                    ),
                    title: Text(
                      context.t('users.import.rowTitle', {
                        'row': context.l10n.number(row.rowNumber),
                        'name': row.fullName.isEmpty ? '—' : row.fullName,
                      }),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text([
                      '${row.role} · ${row.phone}',
                      if (row.errors.isNotEmpty) row.errors.join('\n'),
                    ].join('\n')),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(context.t('common.cancel')),
        ),
        FilledButton.icon(
          onPressed: _busy || preview.validRows == 0 ? null : _import,
          icon: _busy
              ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.person_add_alt_1),
          label: Text(context.t('users.import.confirm', {
            'count': context.l10n.number(preview.validRows),
          })),
        ),
      ],
    );
  }
}

class _UserExportDialog extends StatefulWidget {
  const _UserExportDialog({required this.lookups});

  final UserLookups lookups;

  @override
  State<_UserExportDialog> createState() => _UserExportDialogState();
}

class _UserExportDialogState extends State<_UserExportDialog> {
  static const _fields = <String>[
    'id', 'fullName', 'role', 'phone', 'email', 'accountId', 'status',
    'family', 'group', 'joinedAt', 'birthDate', 'nationalId',
  ];
  final Set<String> _selected = {'fullName', 'role', 'phone', 'email', 'status'};
  String _format = 'csv';
  String _familyId = '';
  String _stageId = '';
  String _groupId = '';
  String _role = '';
  String _status = '';

  Widget _filter(String label, String value, List<(String, String)> options, ValueChanged<String?> onChanged) =>
      DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label, isDense: true),
        items: [for (final option in options) DropdownMenuItem(value: option.$1, child: Text(option.$2, overflow: TextOverflow.ellipsis))],
        onChanged: onChanged,
      );

  @override
  Widget build(BuildContext context) {
    final familyOptions = <(String, String)>[
      ('', context.t('users.import.allFamilies')),
      for (final item in widget.lookups.families) (item.id, item.displayName),
    ];
    final stageOptions = <(String, String)>[
      ('', context.t('users.import.allYears')),
      for (final item in widget.lookups.grades) (item.id, item.displayName),
    ];
    final groupOptions = <(String, String)>[
      ('', context.t('users.import.allGroups')),
      for (final item in widget.lookups.classes) (item.id, item.displayName),
    ];
    final roleOptions = <(String, String)>[
      ('', context.t('users.import.allRoles')),
      for (final role in [UserRole.admin, UserRole.secretary, UserRole.assistantSecretary, UserRole.servant, UserRole.student])
        (role.id, context.t(role.labelKey)),
    ];
    final statusOptions = <(String, String)>[
      ('', context.t('users.import.allStatuses')),
      for (final value in ['active', 'inactive', 'pending', 'rejected', 'suspended'])
        (value, context.t('users.import.status.$value')),
    ];
    final screenWidth = MediaQuery.sizeOf(context).width;
    return AlertDialog(
      title: Text(context.t('users.import.exportRealData')),
      content: SizedBox(
        width: screenWidth < 680 ? screenWidth - 56 : 600,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.t('users.import.exportAdminOnly'), style: AppText.bodyMuted),
              const SizedBox(height: 12),
              Text(context.t('users.import.exportFields'), style: AppText.h3),
              Wrap(
                spacing: 4,
                runSpacing: 0,
                children: [
                  for (final field in _fields)
                    SizedBox(
                      width: 180,
                      child: CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: _selected.contains(field),
                        title: Text(context.t('users.import.field.$field')),
                        onChanged: (value) => setState(() {
                          if (value == true) {
                            _selected.add(field);
                          } else {
                            _selected.remove(field);
                          }
                        }),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              _filter(context.t('users.import.family'), _familyId, familyOptions, (v) => setState(() => _familyId = v ?? '')),
              const SizedBox(height: 8),
              _filter(context.t('users.import.academicYear'), _stageId, stageOptions, (v) => setState(() => _stageId = v ?? '')),
              const SizedBox(height: 8),
              _filter(context.t('users.import.group'), _groupId, groupOptions, (v) => setState(() => _groupId = v ?? '')),
              const SizedBox(height: 8),
              _filter(context.t('users.import.role'), _role, roleOptions, (v) => setState(() => _role = v ?? '')),
              const SizedBox(height: 8),
              _filter(context.t('users.import.status'), _status, statusOptions, (v) => setState(() => _status = v ?? '')),
              const SizedBox(height: 8),
              _filter(context.t('users.import.format'), _format, [
                ('csv', 'CSV'),
                ('xlsx', 'XLSX'),
              ], (v) => setState(() => _format = v ?? 'csv')),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
        FilledButton.icon(
          onPressed: _selected.isEmpty ? null : () => Navigator.pop(context, <String, Object?>{
            'fields': _selected.toList(),
            'format': _format,
            'familyId': _familyId.isEmpty ? null : _familyId,
            'stageId': _stageId.isEmpty ? null : _stageId,
            'groupId': _groupId.isEmpty ? null : _groupId,
            'role': _role.isEmpty ? null : _role,
            'status': _status.isEmpty ? null : _status,
          }),
          icon: const Icon(Icons.download_outlined),
          label: Text(context.t('users.import.export')),
        ),
      ],
    );
  }
}

class _UserDialog extends StatefulWidget {
  const _UserDialog({required this.repo, required this.lookups, required this.existing, required this.student, required this.actor});

  final UserAdminRepository repo;
  final UserLookups lookups;
  final ManagedUser? existing;
  final bool student;
  final AppUser actor;

  @override
  State<_UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends State<_UserDialog> {
  late final _full = TextEditingController(text: widget.existing?.fullName);
  late final _display = TextEditingController(text: widget.existing?.displayName);
  late final _phone = TextEditingController(text: widget.existing?.phone);
  final _password = TextEditingController();
  late final _gName = TextEditingController(text: widget.existing?.guardianName);
  late final _gPhone = TextEditingController(text: widget.existing?.guardianPhone);
  final _nationalId = TextEditingController();
  final _whatsApp = TextEditingController();
  final _confessionFather = TextEditingController();
  final _confessionChurch = TextEditingController();
  final _serviceClass = TextEditingController();
  final _serviceClassYear = TextEditingController();
  final _building = TextEditingController();
  final _street = TextEditingController();
  final _branches = TextEditingController();
  final _landmark = TextEditingController();
  final _floor = TextEditingController();
  final _apartment = TextEditingController();
  final _notes = TextEditingController();
  DateTime? _birthDate;
  bool _deacon = false;
  bool _outsideArea = false;
  late String? _grade = widget.existing?.gradeId;
  late String? _class = widget.existing?.classId;
  late String? _family = widget.existing?.familyId ?? (widget.lookups.families.isEmpty ? null : widget.lookups.families.first.id);
  late final Set<String> _classIds = {...?widget.existing?.classIds};
  late bool _active = widget.existing?.active ?? true;
  late String _roleKey = widget.existing == null ? 'servant' : (widget.existing!.customRoleId != null ? 'c:${widget.existing!.customRoleId}' : widget.existing!.role.id);
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_full, _display, _phone, _password, _gName, _gPhone, _nationalId, _whatsApp, _confessionFather, _confessionChurch, _serviceClass, _serviceClassYear, _building, _street, _branches, _landmark, _floor, _apartment, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  List<(String, String)> _roleChoices(BuildContext c) => [
    ('servant', c.t('role.servant')),
    ('assistant_secretary', c.t('role.assistant_secretary')),
    ('secretary', c.t('role.secretary')),
    if (widget.actor.role == UserRole.admin) ('admin', c.t('role.admin')),
    for (final r in Rbac.customRoles) ('c:${r.id}', c.isArabic ? r.nameAr : r.nameEn),
  ];

  Future<void> _save() async {
    final isCustom = _roleKey.startsWith('c:');
    final customId = isCustom ? _roleKey.substring(2) : null;
    final role = widget.student ? UserRole.student : (isCustom ? (Rbac.customRole(customId!)?.baseRole ?? UserRole.servant) : UserRole.fromId(_roleKey));
    final draft = UserDraft(
      role: role,
      fullName: _full.text,
      displayName: _display.text.trim().isEmpty ? _full.text.trim().split(RegExp(r'\s+')).first : _display.text,
      phone: _phone.text,
      password: _password.text,
      customRoleId: customId,
      gradeId: _grade,
      classId: _class,
      familyId: _family,
      classIds: _classIds.toList(),
      guardianName: _gName.text,
      guardianPhone: _gPhone.text,
      active: _active,
      birthDate: widget.student || role == UserRole.admin ? null : _birthDate,
      nationalId: _nationalId.text,
      whatsAppPhone: _whatsApp.text,
      confessionFather: _confessionFather.text,
      confessionChurch: _confessionChurch.text,
      isDeacon: _deacon,
      outsideArea: _outsideArea,
      registrationNotes: _notes.text,
      address: {'building': _building.text, 'street': _street.text, 'branchesFrom': _branches.text, 'landmark': _landmark.text, 'floor': _floor.text, 'apartment': _apartment.text},
      serviceClass: _serviceClass.text,
      serviceClassYear: _serviceClassYear.text,
    );
    setState(() => _busy = true);
    final r = widget.existing == null ? await widget.repo.create(widget.actor, draft) : await widget.repo.update(widget.actor, widget.existing!.id, draft);
    if (!mounted) return;
    setState(() => _busy = false);
    final f = r.failureOrNull;
    if (f != null) return showFailure(context, f);
    final saved = r.valueOrNull;
    if (!widget.student) {
      if (saved != null) Rbac.assignCustomRole(saved.id, customId);
      await sl<RbacStore>().save();
    }
    if (mounted) Navigator.pop(context, true);
  }

  Widget _drop(String label, String? value, List<Option> opts, void Function(String?) set) => SizedBox(
    width: 260,
    child: DropdownButtonFormField<String?>(
      initialValue: opts.any((o) => o.id == value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
      items: [for (final o in opts) DropdownMenuItem<String?>(value: o.id, child: Text(o.displayName, overflow: TextOverflow.ellipsis))],
      onChanged: set,
    ),
  );

  Widget _field(String label, TextEditingController c, {bool obscure = false, TextInputType? type}) => SizedBox(
    width: 260,
    child: TextField(controller: c, obscureText: obscure, keyboardType: type, decoration: InputDecoration(labelText: label, isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)))),
  );

  @override
  Widget build(BuildContext context) {
    final l = widget.lookups;
    final isEdit = widget.existing != null;
    final classesForGrade = widget.student && _grade != null ? [for (final c in l.classes) if (l.classGrade[c.id] == _grade) c] : l.classes;
    return AlertDialog(
      title: Text(context.t(isEdit ? (widget.student ? 'users.editStudent' : 'users.editStaff') : (widget.student ? 'users.newStudent' : 'users.newStaff'))),
      content: SizedBox(
        width: 580,
        child: SingleChildScrollView(
          child: Wrap(spacing: 12, runSpacing: 12, children: [
            _field(context.t('users.fullName'), _full),
            _field(context.t('users.displayName'), _display),
            _field(context.t('users.phone'), _phone, type: TextInputType.phone),
            _field(context.t(isEdit ? 'users.newPasswordOptional' : 'users.password'), _password),
            if (widget.student) ...[
              _drop(context.t('dash.c.grade'), _grade, l.grades, (v) => setState(() {
                _grade = v;
                if (_class != null && l.classGrade[_class] != v) _class = null;
              })),
              _drop(context.t('dash.c.class'), _class, classesForGrade, (v) => setState(() {
                _class = v;
                if (v != null) {
                  final f = l.classFamily[v];
                  if (f != null && f.isNotEmpty) _family = f;
                  final g = l.classGrade[v];
                  if (g != null && g.isNotEmpty) _grade = g;
                }
              })),
              _drop(context.t('wheel.a.family'), _family, l.families, (v) => setState(() => _family = v)),
              _field(context.t('users.guardianName'), _gName),
              _field(context.t('users.guardianPhone'), _gPhone, type: TextInputType.phone),
            ] else ...[
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<String>(
                  initialValue: _roleChoices(context).any((e) => e.$1 == _roleKey) ? _roleKey : 'servant',
                  isExpanded: true,
                  decoration: InputDecoration(labelText: context.t('dash.c.role'), isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                  items: [for (final r in _roleChoices(context)) DropdownMenuItem(value: r.$1, child: Text(r.$2))],
                  onChanged: (v) => setState(() => _roleKey = v ?? 'servant'),
                ),
              ),
              _drop(context.t('wheel.a.family'), _family, l.families, (v) => setState(() => _family = v)),
              if (_roleKey != UserRole.admin.id) ...[
                _field(context.t('prof.f.nationalId'), _nationalId, type: TextInputType.number),
                SizedBox(width: 260, child: ListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('prof.f.birthDate')), subtitle: Text(_birthDate == null ? context.t('acct.err.required') : context.l10n.date(_birthDate!)), onTap: () async { final d = await showDatePicker(context: context, initialDate: _birthDate ?? DateTime(2000), firstDate: DateTime(1900), lastDate: DateTime.now()); if (d != null) setState(() => _birthDate = d); })),
                _field(context.t('acct.whatsApp'), _whatsApp, type: TextInputType.phone),
                _field(context.t('prof.f.confessionFather'), _confessionFather),
                _field(context.t('prof.f.confessionChurch'), _confessionChurch),
                _field(context.t('acct.serviceClass'), _serviceClass),
                _field(context.t('acct.serviceClassYear'), _serviceClassYear),
                SizedBox(width: 260, child: SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('prof.f.deacon')), value: _deacon, onChanged: (v) => setState(() => _deacon = v))),
                SizedBox(width: 260, child: SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('acct.outsideArea')), value: _outsideArea, onChanged: (v) => setState(() => _outsideArea = v))),
                for (final item in <(String, TextEditingController)>[( 'prof.f.building', _building), ('prof.f.street', _street), ('prof.f.branchesFrom', _branches), ('prof.f.landmark', _landmark), ('prof.f.floor', _floor), ('prof.f.apartment', _apartment)]) _field(context.t(item.$1), item.$2),
                _field(context.t('prof.f.notes'), _notes),
              ],
              SizedBox(
                width: 540,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.t('users.assignedClasses'), style: AppText.caption),
                  Wrap(spacing: 6, children: [
                    for (final c in l.classes) FilterChip(label: Text(c.displayName), selected: _classIds.contains(c.id), onSelected: (v) => setState(() => v ? _classIds.add(c.id) : _classIds.remove(c.id))),
                  ]),
                ]),
              ),
            ],
            SizedBox(width: 540, child: SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('users.active')), subtitle: Text(context.t('users.activeHint')), value: _active, onChanged: (v) => setState(() => _active = v))),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context, false), child: Text(context.t('common.cancel'))),
        FilledButton(onPressed: _busy ? null : _save, child: Text(context.t('common.save'))),
      ],
    );
  }
}
