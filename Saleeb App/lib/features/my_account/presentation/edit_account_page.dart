import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/media/media_picker.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_repository.dart';

/// Edit My Account. Only the fields the family allows are shown; only the
/// fields that really changed are sent, and the repository judges the request
/// again (protected fields can never be changed from here or by an API call).
class EditAccountPage extends StatefulWidget {
  const EditAccountPage({required this.view, super.key});

  final MyAccountView view;

  @override
  State<EditAccountPage> createState() => _EditAccountPageState();
}

class _EditAccountPageState extends State<EditAccountPage> {
  final _repo = sl<MyAccountRepository>();
  late final _name = TextEditingController(text: widget.view.fullName);
  late final _bio = TextEditingController(text: widget.view.bio);
  late final _bioEn = TextEditingController(text: widget.view.bioEn);
  late final _father = TextEditingController(text: widget.view.confessionFather);
  late final _fatherEn = TextEditingController(text: widget.view.confessionFatherEn);
  late final _church = TextEditingController(text: widget.view.confessionChurch);
  late final _churchEn = TextEditingController(text: widget.view.confessionChurchEn);
  late DateTime? _birth = widget.view.birthDate;
  late String? _avatar = widget.view.avatar;
  late final Set<String> _talents = {...widget.view.talents};
  bool _saving = false;
  bool _picking = false;

  MyAccountView get _v => widget.view;
  ProfileLayout get _l => _v.layout;

  bool _canEditAny(String base, String english) => _l.canEdit(base) || _l.canEdit(english);

  @override
  void dispose() {
    for (final c in [_name, _bio, _bioEn, _father, _fatherEn, _church, _churchEn]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    setState(() => _picking = true);
    final ref = await pickMedia(context); // existing picker: gallery / camera / samples, with its own error messages
    if (!mounted) return;
    setState(() {
      _picking = false;
      if (ref != null) _avatar = ref;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: _birth ?? DateTime(now.year - 13), firstDate: DateTime(now.year - 40), lastDate: now);
    if (d != null) setState(() => _birth = d);
  }

  Future<void> _save() async {
    final changes = <String, Object?>{};
    if (_l.canEdit(AccountField.picture) && (_avatar ?? '') != (_v.avatar ?? '')) changes[AccountField.picture] = _avatar ?? '';
    if (_canEditAny(AccountField.bio, AccountField.bioEn) && _bio.text.trim() != _v.bio) changes[AccountField.bio] = _bio.text.trim();
    if (_canEditAny(AccountField.bio, AccountField.bioEn) && _bioEn.text.trim() != _v.bioEn) changes[AccountField.bioEn] = _bioEn.text.trim();
    if (_l.canEdit(AccountField.fullName) && _name.text.trim() != _v.fullName) changes[AccountField.fullName] = _name.text.trim();
    if (_l.canEdit(AccountField.birthDate) && _birth != _v.birthDate) changes[AccountField.birthDate] = _birth?.toIso8601String().substring(0, 10);
    if (_canEditAny(AccountField.confessionFather, AccountField.confessionFatherEn) && _father.text.trim() != _v.confessionFather) changes[AccountField.confessionFather] = _father.text.trim();
    if (_canEditAny(AccountField.confessionFather, AccountField.confessionFatherEn) && _fatherEn.text.trim() != _v.confessionFatherEn) changes[AccountField.confessionFatherEn] = _fatherEn.text.trim();
    if (_canEditAny(AccountField.confessionChurch, AccountField.confessionChurchEn) && _church.text.trim() != _v.confessionChurch) changes[AccountField.confessionChurch] = _church.text.trim();
    if (_canEditAny(AccountField.confessionChurch, AccountField.confessionChurchEn) && _churchEn.text.trim() != _v.confessionChurchEn) changes[AccountField.confessionChurchEn] = _churchEn.text.trim();
    if (_l.canEdit(AccountField.talents) && !(_talents.length == _v.talents.length && _talents.containsAll(_v.talents))) changes[AccountField.talents] = _talents.toList();
    if (changes.isEmpty) {
      context.pop();
      return;
    }
    setState(() => _saving = true);
    final r = await _repo.updateProfile(context.me, changes);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) {
      setState(() => _saving = false);
      showAppSnack(context, AppDialogs.failureMessage(context, f), error: true);
      return;
    }
    showAppSnack(context, context.t('acct.saved'));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    InputDecoration deco(String label, {IconData? icon}) => InputDecoration(
      labelText: label,
      prefixIcon: icon == null ? null : Icon(icon),
      filled: true,
      fillColor: AppColors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
    );
    return SaleebPage(
      title: context.t('acct.edit'),
      onBack: () => context.pop(),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              if (_l.canEdit(AccountField.picture)) ...[
                Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      UserAvatar(name: _v.displayName, imagePath: _avatar, radius: 52),
                      if (_picking) const CircularProgressIndicator(),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(onPressed: _picking || _saving ? null : _pickPhoto, icon: const Icon(Icons.photo_camera_outlined, size: 18), label: Text(context.t((_avatar ?? '').isEmpty ? 'acct.photo.add' : 'acct.photo.replace'))),
                    if ((_avatar ?? '').isNotEmpty) TextButton.icon(onPressed: _saving ? null : () => setState(() => _avatar = ''), icon: const Icon(Icons.delete_outline, size: 18), label: Text(context.t('acct.photo.remove'))),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              if (_l.canEdit(AccountField.fullName)) ...[TextField(controller: _name, maxLength: 60, decoration: deco(context.t('acct.f.fullName'), icon: Icons.person_outline)), const SizedBox(height: 4)],
              if (_canEditAny(AccountField.bio, AccountField.bioEn)) ...[
                // Arabic and English copies, each up to the family's limit.
                TextField(controller: _bio, maxLength: _l.bioMaxLength, maxLines: 3, minLines: 2, decoration: deco(context.t('common.arabicField', {'label': context.t('acct.f.bio')}), icon: Icons.short_text)),
                const SizedBox(height: 4),
                TextField(controller: _bioEn, maxLength: _l.bioMaxLength, maxLines: 3, minLines: 2, decoration: deco(context.t('common.englishField', {'label': context.t('acct.f.bio')}), icon: Icons.translate)),
                const SizedBox(height: 4),
              ],
              if (_l.canEdit(AccountField.birthDate)) ...[
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(16),
                  child: InputDecorator(decoration: deco(context.t('acct.f.birthDate'), icon: Icons.cake_outlined), child: Text(_birth == null ? context.t('acct.notAdded') : MaterialLocalizations.of(context).formatFullDate(_birth!))),
                ),
                const SizedBox(height: 12),
              ],
              if (_canEditAny(AccountField.confessionFather, AccountField.confessionFatherEn)) ...[
                TextField(controller: _father, maxLength: 60, decoration: deco(context.t('common.arabicField', {'label': context.t('acct.f.confessionFather')}), icon: Icons.church_outlined)),
                const SizedBox(height: 4),
                TextField(controller: _fatherEn, maxLength: 60, decoration: deco(context.t('common.englishField', {'label': context.t('acct.f.confessionFather')}), icon: Icons.translate)),
                const SizedBox(height: 4),
              ],
              if (_canEditAny(AccountField.confessionChurch, AccountField.confessionChurchEn)) ...[
                TextField(controller: _church, maxLength: 60, decoration: deco(context.t('common.arabicField', {'label': context.t('acct.f.confessionChurch')}), icon: Icons.location_city_outlined)),
                const SizedBox(height: 4),
                TextField(controller: _churchEn, maxLength: 60, decoration: deco(context.t('common.englishField', {'label': context.t('acct.f.confessionChurch')}), icon: Icons.translate)),
                const SizedBox(height: 4),
              ],
              if (_l.canEdit(AccountField.talents)) ...[
                Text(context.t('acct.s.talents'), style: AppText.h3),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in _l.talents.where((t) => t.active))
                      FilterChip(
                        label: Text(t.label(ar), style: AppText.chip.copyWith(color: _talents.contains(t.id) ? AppColors.white : AppColors.textDark)),
                        selected: _talents.contains(t.id),
                        selectedColor: AppColors.wine,
                        checkmarkColor: AppColors.white,
                        backgroundColor: AppColors.goldSoft,
                        onSelected: (on) => setState(() => on ? _talents.add(t.id) : _talents.remove(t.id)),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              Text(context.t('acct.protectedNote'), style: AppText.caption),
              const SizedBox(height: 16),
              PrimaryButton(label: context.t('common.save'), icon: Icons.check_rounded, loading: _saving, onPressed: _saving ? null : _save),
            ],
          ),
        ),
      ),
    );
  }
}
