import 'package:flutter/material.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/accounts/domain/account_models.dart';
import 'package:saleeb_app/features/accounts/domain/accounts_repository.dart';
import 'package:saleeb_app/features/accounts/domain/user_profile.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart' show Talent, defaultTalents;
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Edits personal information only. Credentials, role, assignments and
/// permissions are separate actions with their own checks. A field the viewer
/// may not change is shown read-only (and the repository rejects it anyway).
class ProfileEditSheet extends StatefulWidget {
  const ProfileEditSheet({required this.repo, required this.actor, required this.details, super.key});

  final AccountsRepository repo;
  final AppUser actor;
  final UserDetails details;

  @override
  State<ProfileEditSheet> createState() => _ProfileEditSheetState();
}

class _ProfileEditSheetState extends State<ProfileEditSheet> {
  final _key = GlobalKey<FormState>();
  late final UserProfile _p = widget.details.profile;
  late final Map<String, TextEditingController> _c = {
    'name': TextEditingController(text: _p.fullName),
    'phone': TextEditingController(text: _p.phone),
    'nid': TextEditingController(text: _p.nationalId),
    'cf': TextEditingController(text: _p.confessionFather),
    'cc': TextEditingController(text: _p.confessionChurch),
    'cfEn': TextEditingController(text: _p.confessionFatherEn),
    'ccEn': TextEditingController(text: _p.confessionChurchEn),
    'bioEn': TextEditingController(text: _p.bioEn),
    'whatsApp': TextEditingController(text: _p.whatsAppPhone),
    'serviceClass': TextEditingController(text: _p.serviceClass),
    'serviceClassYear': TextEditingController(text: _p.serviceClassYear),
    'notes': TextEditingController(text: _p.notes),
    'building': TextEditingController(text: _p.address.building),
    'street': TextEditingController(text: _p.address.street),
    'branches': TextEditingController(text: _p.address.branchesFrom),
    'landmark': TextEditingController(text: _p.address.landmark),
    'floor': TextEditingController(text: _p.address.floor),
    'apt': TextEditingController(text: _p.address.apartment),
    'father': TextEditingController(text: _p.fatherPhone),
    'mother': TextEditingController(text: _p.motherPhone),
  };
  late DateTime? _dob = _p.birthDate;
  late bool _deacon = _p.isDeacon;
  late bool _attends = _p.attendsRegularly;
  late bool _inside = _p.inServiceArea;
  late final Set<String> _talents = {..._p.talents};
  bool _busy = false;
  bool _parentContactError = false;

  bool _hasTalent(Talent t) => _talents.contains(t.id) || _talents.contains(t.nameAr) || _talents.contains(t.nameEn);

  void _toggleTalent(Talent t, bool selected) => setState(() {
    _talents.removeAll({t.id, t.nameAr, t.nameEn});
    if (selected) _talents.add(t.id);
  });

  List<String> get _savedTalents => [
    for (final t in defaultTalents) if (_hasTalent(t)) t.id,
    for (final value in _talents) if (!defaultTalents.any((t) => value == t.id || value == t.nameAr || value == t.nameEn)) value,
  ];

  Set<ProfileField> get _e => widget.details.editableFields;
  bool get _student => widget.details.row.role == UserRole.student;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _text(String key, String labelKey, ProfileField f, {TextInputType? type, String? Function(String?)? validator, int lines = 1, bool ltr = false, String? labelPrefix, ValueChanged<String>? onChanged}) {
    final label = labelPrefix == null ? context.t(labelKey) : context.t(labelPrefix, {'label': context.t(labelKey)});
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Directionality(
        textDirection: ltr ? TextDirection.ltr : Directionality.of(context),
        child: TextFormField(controller: _c[key], enabled: _e.contains(f), keyboardType: type, maxLines: lines, decoration: InputDecoration(labelText: label), validator: validator, onChanged: onChanged),
      ),
    );
  }

  Widget _switch(String labelKey, bool v, ProfileField f, void Function(bool) on) => SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(context.t(labelKey)), value: v, onChanged: _e.contains(f) ? (x) => setState(() => on(x)) : null);

  Future<void> _pickDate() async {
    final d = await showDatePicker(context: context, initialDate: _dob ?? DateTime(2000), firstDate: DateTime(1900), lastDate: DateTime.now());
    if (d != null) setState(() => _dob = d);
  }

  Future<void> _save() async {
    final canEditParentContacts = _e.contains(ProfileField.fatherPhone) || _e.contains(ProfileField.motherPhone);
    final parentContactMissing = _student && canEditParentContacts &&
        _c['father']!.text.trim().isEmpty && _c['mother']!.text.trim().isEmpty;
    setState(() => _parentContactError = parentContactMissing);
    if (parentContactMissing || !(_key.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    final next = _p.copyWith(
      fullName: _c['name']!.text,
      birthDate: _dob,
      phone: _c['phone']!.text,
      nationalId: widget.details.canViewNationalId ? _c['nid']!.text : '',
      confessionFather: _c['cf']!.text,
      confessionChurch: _c['cc']!.text,
      confessionFatherEn: _c['cfEn']!.text.trim(),
      confessionChurchEn: _c['ccEn']!.text.trim(),
      whatsAppPhone: _c['whatsApp']!.text,
      serviceClass: _c['serviceClass']!.text,
      serviceClassYear: _c['serviceClassYear']!.text,
      talents: _e.contains(ProfileField.talents) ? _savedTalents : _p.talents,
      isDeacon: _deacon,
      attendsRegularly: _attends,
      inServiceArea: _inside,
      notes: _c['notes']!.text,
      bioEn: _c['bioEn']!.text.trim(),
      address: UserAddress(building: _c['building']!.text.trim(), street: _c['street']!.text.trim(), branchesFrom: _c['branches']!.text.trim(), landmark: _c['landmark']!.text.trim(), floor: _c['floor']!.text.trim(), apartment: _c['apt']!.text.trim()),
      fatherPhone: _c['father']!.text,
      motherPhone: _c['mother']!.text,
    );
    final r = await widget.repo.updateProfile(widget.actor, _p.userId, next);
    if (!mounted) return;
    setState(() => _busy = false);
    if (r.failureOrNull != null) return AppDialogs.failure(context, r.failureOrNull!);
    Navigator.pop(context, true);
  }

  String? _phoneV(String? v) => (v ?? '').trim().isEmpty || ProfileValidator.isPhone(ProfileValidator.digits(v!)) ? null : context.t('acct.err.phone');

  @override
  Widget build(BuildContext context) {
    final dobText = _dob == null ? context.t('prof.pickDate') : context.l10n.date(_dob!);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _key,
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(context.t('prof.edit'), style: AppText.h2),
            if (widget.details.isSelf) Padding(padding: const EdgeInsets.only(top: 4), child: Text(context.t('prof.selfNote'), style: AppText.caption)),
            const SizedBox(height: 10),
            _text('name', 'prof.f.fullName', ProfileField.fullName, validator: (v) => (v ?? '').trim().isEmpty || ProfileValidator.isFourPartName(v!) ? null : context.t('acct.err.name')),
            ListTile(contentPadding: EdgeInsets.zero, title: Text(context.t('prof.f.birthDate')), subtitle: Text(dobText), trailing: const Icon(Icons.calendar_month_outlined), enabled: _e.contains(ProfileField.birthDate), onTap: _e.contains(ProfileField.birthDate) ? _pickDate : null),
            _text('phone', 'prof.f.phone', ProfileField.phone, type: TextInputType.phone, validator: _phoneV, ltr: true),
            if (widget.details.canViewNationalId) _text('nid', 'prof.f.nationalId', ProfileField.nationalId, type: TextInputType.number, ltr: true, validator: (v) => (v ?? '').trim().isEmpty || ProfileValidator.isNationalId(ProfileValidator.digits(v!)) ? null : context.t('prof.err.nationalId')),
            _text('cf', 'prof.f.confessionFather', ProfileField.confessionFather),
            _text('cc', 'prof.f.confessionChurch', ProfileField.confessionChurch),
            _text('cfEn', 'prof.f.confessionFather', ProfileField.confessionFather, labelPrefix: 'common.englishField'),
            _text('ccEn', 'prof.f.confessionChurch', ProfileField.confessionChurch, labelPrefix: 'common.englishField'),
            if (_e.contains(ProfileField.talents)) ...[
              const SizedBox(height: 8),
              Text(context.t('acct.s.talents'), style: AppText.h3),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final talent in defaultTalents)
                    FilterChip(
                      label: Text(talent.label(context.isArabic)),
                      selected: _hasTalent(talent),
                      onSelected: (selected) => _toggleTalent(talent, selected),
                    ),
                ],
              ),
            ],
            if (!_student) ...[
              _text('whatsApp', 'acct.whatsApp', ProfileField.whatsAppPhone, type: TextInputType.phone, ltr: true),
              _text('serviceClass', 'acct.serviceClass', ProfileField.serviceClass),
              _text('serviceClassYear', 'acct.serviceClassYear', ProfileField.serviceClassYear),
            ],
            _switch('prof.f.deacon', _deacon, ProfileField.isDeacon, (v) => _deacon = v),
            _switch('prof.f.attendance', _attends, ProfileField.attendsRegularly, (v) => _attends = v),
            _switch('prof.insideArea', _inside, ProfileField.inServiceArea, (v) => _inside = v),
            const SizedBox(height: 6),
            Text(context.t('prof.f.address'), style: AppText.h3),
            const SizedBox(height: 6),
            _text('building', 'prof.f.building', ProfileField.address),
            _text('street', 'prof.f.street', ProfileField.address),
            _text('branches', 'prof.f.branchesFrom', ProfileField.address),
            _text('landmark', 'prof.f.landmark', ProfileField.address),
            _text('floor', 'prof.f.floor', ProfileField.address),
            _text('apt', 'prof.f.apartment', ProfileField.address),
            if (_student) ...[
              _text('father', 'prof.f.fatherPhone', ProfileField.fatherPhone, type: TextInputType.phone, validator: _phoneV, ltr: true, onChanged: (_) => setState(() => _parentContactError = false)),
              _text('mother', 'prof.f.motherPhone', ProfileField.motherPhone, type: TextInputType.phone, validator: _phoneV, ltr: true, onChanged: (_) => setState(() => _parentContactError = false)),
              if (_parentContactError)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 12, bottom: 8),
                  child: Text(context.t('auth.err.parentContact'), style: AppText.caption.copyWith(color: Theme.of(context).colorScheme.error)),
                ),
            ],
            if (!widget.details.isSelf) _text('notes', 'prof.f.notes', ProfileField.notes, lines: 3),
            if (!widget.details.isSelf) _text('bioEn', 'prof.f.notes', ProfileField.notes, lines: 3, labelPrefix: 'common.englishField'),
            const SizedBox(height: 8),
            PrimaryButton(label: context.t('common.save'), loading: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
