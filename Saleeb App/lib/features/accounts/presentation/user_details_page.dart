import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/copy_widgets.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/accounts/domain/account_models.dart';
import 'package:saleeb_app/features/accounts/domain/accounts_repository.dart';
import 'package:saleeb_app/features/accounts/presentation/export_texts.dart';
import 'package:saleeb_app/features/accounts/presentation/profile_edit_sheet.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/management/presentation/management_frame.dart';

/// One person's page: relationships, personal data, copy and edit actions.
/// Used by managers (`/staff/accounts/:id`, `/dash/accounts/:id`) and, with
/// [self], by everybody for their own information (`/shared/my-info`).
class UserDetailsPage extends StatefulWidget {
  const UserDetailsPage({required this.userId, this.embedded = false, this.self = false, super.key});

  final String userId;
  final bool embedded;
  final bool self;

  @override
  State<UserDetailsPage> createState() => _UserDetailsPageState();
}

class _UserDetailsPageState extends State<UserDetailsPage> {
  final AccountsRepository _repo = sl<AccountsRepository>();
  UserDetails? _d;
  Failure? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final r = await _repo.details(context.me, widget.userId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _d = r.valueOrNull;
      _error = r.failureOrNull;
    });
  }

  Future<void> _copy(ExportFormat f) async {
    final r = await _repo.export(context.me, [widget.userId], f, texts: exportTextsOf(context));
    if (!mounted) return;
    final res = r.valueOrNull;
    if (res == null) return AppDialogs.failure(context, r.failureOrNull ?? const UnauthorizedFailure());
    await copyText(context, res.text, successKey: 'copy.doneOne');
  }

  Future<void> _edit(UserDetails d) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ProfileEditSheet(repo: _repo, actor: context.me, details: d),
    );
    if (saved == true) {
      if (mounted) showAppSnackSaved(context);
      _load();
    }
  }

  Future<void> _toggle(UserDetails d) async {
    final r = d.row;
    final ok = await AppDialogs.confirm(context, message: context.t(r.active ? 'acct.confirmDeactivate' : 'acct.confirmActivate', {'name': r.fullName}), destructive: r.active);
    if (!ok || !mounted) return;
    final res = await _repo.setActive(context.me, r.id, active: !r.active);
    if (!mounted) return;
    if (res.failureOrNull != null) return AppDialogs.failure(context, res.failureOrNull!);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final title = context.t(widget.self ? 'prof.myInfo' : 'prof.details');
    final body = _loading
        ? const SkeletonScreen()
        : _d == null
        ? Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(context.t(_error is UnauthorizedFailure ? 'state.unauthorizedMsg' : 'state.errorMsg'), style: AppText.h3),
              const SizedBox(height: 10),
              PrimaryButton(label: context.t('common.retry'), onPressed: _load),
            ]),
          )
        : _content(_d!);
    if (widget.self) return SaleebPage(title: title, onBack: context.backOrHome, child: body);
    return widget.embedded ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [IconButton(onPressed: () => context.canPop() ? context.pop() : context.go('/dash/accounts'), icon: const DirectionalIcon(Icons.arrow_back)), Text(title, style: AppText.h1)]), Expanded(child: body)]) : ManagementFrame(title: title, embedded: false, child: body);
  }

  Widget _row(String label, String value, {bool copy = true, bool ltr = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      SizedBox(width: 130, child: Text(label, style: AppText.caption)),
      Expanded(
        child: value.isEmpty
            ? Text('—', style: AppText.bodyMuted)
            : Directionality(textDirection: ltr ? TextDirection.ltr : Directionality.of(context), child: SelectableText(value, style: AppText.body)),
      ),
      if (copy && value.isNotEmpty) CopyIconButton(text: value),
    ]),
  );

  Widget _card(String titleKey, List<Widget> children) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(context.t(titleKey), style: AppText.h3), const SizedBox(height: 6), ...children])),
  );

  String _date(DateTime? d) => d == null ? '' : context.l10n.date(d);

  Widget _content(UserDetails d) {
    final p = d.profile;
    final r = d.row;
    final student = r.role == UserRole.student;
    final a = p.address;
    final addr = [if (a.building.isNotEmpty) '${context.t('prof.f.building')} ${a.building}', a.street, if (a.branchesFrom.isNotEmpty) '${context.t('prof.f.branchesFrom')} ${a.branchesFrom}', a.landmark, if (a.floor.isNotEmpty) '${context.t('prof.f.floor')} ${a.floor}', if (a.apartment.isNotEmpty) '${context.t('prof.f.apartment')} ${a.apartment}'].where((e) => e.trim().isNotEmpty).join(context.t('common.listSeparator'));
    return ListView(
      padding: widget.embedded ? EdgeInsets.zero : const EdgeInsets.all(16),
      children: [
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(p.fullName.isNotEmpty ? p.fullName : r.fullName, style: AppText.h2)),
                StatusChip(context.t(r.active ? 'org.status.active' : 'org.status.inactive'), r.active ? Colors.green.shade700 : Colors.orange.shade800),
              ]),
              Text('${context.t(r.role.labelKey)} · ${r.accountId}', style: AppText.bodyMuted),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (d.canCopy)
                  PopupMenuButton<ExportFormat>(
                    onSelected: _copy,
                    itemBuilder: (_) => [
                      PopupMenuItem(value: ExportFormat.profiles, child: Text(context.t('copy.asProfiles'))),
                      PopupMenuItem(value: ExportFormat.table, child: Text(context.t('copy.asTable'))),
                    ],
                    child: Chip(avatar: Icon(Icons.copy_rounded, size: 18, color: AppColors.wine), label: Text(context.t('copy.info'))),
                  ),
                if (d.canEditProfile) ActionChip(avatar: const Icon(Icons.edit_outlined, size: 18), label: Text(context.t('prof.edit')), onPressed: () => _edit(d)),
                if (d.canSetStatus) ActionChip(avatar: Icon(r.active ? Icons.block : Icons.check_circle_outline, size: 18), label: Text(context.t(r.active ? 'acct.deactivate' : 'acct.activate')), onPressed: () => _toggle(d)),
                if (!d.isSelf && !widget.self && r.role != UserRole.admin) ActionChip(avatar: const Icon(Icons.lock_reset_outlined, size: 18), label: Text(context.t('reset.title')), onPressed: () => context.push(widget.embedded ? '/dash/resets' : AppRoutes.staffResets)),
                if (d.isSelf) ActionChip(avatar: const Icon(Icons.password, size: 18), label: Text(context.t('auth.changePassword')), onPressed: () => context.push(AppRoutes.changePassword)),
              ]),
              if (d.canCopy && !d.copyIncludesSensitive) Padding(padding: const EdgeInsets.only(top: 8), child: Text(context.t('copy.noSensitive'), style: AppText.caption)),
            ]),
          ),
        ),
        _card('prof.s.org', [
          _row(context.t('prof.f.family'), d.displayFamilyName),
          if (d.stageNames.isNotEmpty) _row(context.t('prof.f.stage'), d.stageNames.join(context.t('common.listSeparator'))),
          if (d.groupNames.isNotEmpty) _row(context.t('prof.f.group'), d.displayGroupNames.join(context.t('common.listSeparator'))),
          if (r.role != UserRole.secretary) _row(context.t('prof.f.secretary'), d.secretaryName),
          if (d.assistantNames.isNotEmpty) _row(context.t('prof.f.assistants'), d.assistantNames.join(context.t('common.listSeparator'))),
          if (d.servantNames.isNotEmpty) _row(context.t('prof.f.servant'), d.servantNames.join(context.t('common.listSeparator'))),
          _row(context.t('prof.f.accountId'), r.accountId, ltr: true),
          if (r.email != null) _row(context.t('acct.email'), r.email!, ltr: true),
          if (r.phone != null) _row(context.t('prof.loginPhone'), r.phone!, ltr: true),
        ]),
        _card('prof.s.personal', [
          _row(context.t('prof.f.fullName'), p.fullName),
          _row(context.t('prof.f.birthDate'), _date(p.birthDate)),
          _row(context.t('prof.f.phone'), p.phone, ltr: true),
          if (d.canViewNationalId) _row(context.t('prof.f.nationalId'), p.nationalId, ltr: true),
          _row(context.t('prof.f.confessionFather'), p.displayConfessionFather),
          _row(context.t('prof.f.confessionChurch'), p.displayConfessionChurch),
          if (!student) _row(context.t('acct.serviceClass'), p.serviceClass),
          if (!student) _row(context.t('acct.serviceClassYear'), p.serviceClassYear),
          if (!student && p.whatsAppPhone.isNotEmpty) _row(context.t('acct.whatsApp'), p.whatsAppPhone, ltr: true),
          _row(context.t('prof.f.deacon'), context.t(p.isDeacon ? 'prof.yes' : 'prof.no'), copy: false),
          _row(context.t('prof.f.attendance'), context.t(p.attendsRegularly ? 'prof.yes' : 'prof.no'), copy: false),
          _row(context.t('prof.f.serviceArea'), context.t(p.inServiceArea ? 'prof.inside' : 'prof.outside'), copy: false),
        ]),
        _card('prof.f.address', [
          if (addr.isNotEmpty) _row(context.t('prof.combined'), addr),
          _row(context.t('prof.f.building'), a.building),
          _row(context.t('prof.f.street'), a.street),
          _row(context.t('prof.f.branchesFrom'), a.branchesFrom),
          _row(context.t('prof.f.landmark'), a.landmark),
          _row(context.t('prof.f.floor'), a.floor),
          _row(context.t('prof.f.apartment'), a.apartment),
        ]),
        if (student)
          _card('prof.s.contacts', [
            _row(context.t('prof.f.fatherPhone'), p.fatherPhone, ltr: true),
            _row(context.t('prof.f.motherPhone'), p.motherPhone, ltr: true),
            Text(context.t('prof.contactsOnly'), style: AppText.caption),
          ]),
        if (!d.isSelf) _card('prof.f.notes', [_row(context.t('prof.f.notes'), p.displayBio)]),
      ],
    );
  }
}

void showAppSnackSaved(BuildContext context) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t('prof.saved'))));
