import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/config/app_config.dart';
import 'package:saleeb_app/core/constants/app_assets.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/validators.dart';
import 'package:saleeb_app/core/widgets/app_background.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/widgets/osrety_brand.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/widgets/password_strength_indicator.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_text_field.dart';
import 'package:saleeb_app/core/widgets/stafro_chip.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/auth/domain/entities/football_team_option.dart';
import 'package:saleeb_app/features/auth/presentation/auth_failure_message.dart';
import 'package:saleeb_app/features/auth/presentation/cubit/register_cubit.dart';
import 'package:saleeb_app/features/legal/domain/entities/legal_document.dart';
import 'package:saleeb_app/features/legal/presentation/legal_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _nationalId = TextEditingController();
  final _fatherPhone = TextEditingController();
  final _motherPhone = TextEditingController();
  final _whatsAppPhone = TextEditingController();
  final _confessionFather = TextEditingController();
  final _confessionChurch = TextEditingController();
  final _registrationNotes = TextEditingController();
  final _guardianName = TextEditingController();
  final _guardianPhone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _gradeId;
  String? _groupId;
  String? _egyptianTeamId;
  String? _internationalTeamId;
  DateTime? _birthDate;
  bool _gradeError = false;
  bool _groupError = false;
  bool _egyptianTeamError = false;
  bool _internationalTeamError = false;
  bool _birthDateError = false;
  bool _legalAccepted = false;
  bool _legalError = false;
  bool _guardianConsent = false;
  bool _attemptedSubmit = false;
  bool? _isDeacon;
  bool? _outsideArea;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _nationalId.dispose();
    _fatherPhone.dispose();
    _motherPhone.dispose();
    _whatsAppPhone.dispose();
    _confessionFather.dispose();
    _confessionChurch.dispose();
    _registrationNotes.dispose();
    _guardianName.dispose();
    _guardianPhone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _isMinor {
    final birth = _birthDate;
    if (birth == null) return false;
    final now = DateTime.now();
    var age = now.year - birth.year;
    if (now.month < birth.month || (now.month == birth.month && now.day < birth.day)) {
      age--;
    }
    return age < 18;
  }

  String get _isoBirthDate {
    final d = _birthDate!;
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 15, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (!mounted || picked == null) return;
    setState(() {
      _birthDate = picked;
      _birthDateError = false;
    });
  }

  Future<void> _pickGrade(RegisterState state) async {
    final cubit = context.read<RegisterCubit>();
    final id = await showOptionPicker(
      context,
      title: context.t('auth.grade'),
      selectedId: _gradeId,
      options: [for (final g in state.grades) (id: g.id, label: _gradeLabel(g))],
    );
    if (!mounted || id == null) return;
    setState(() {
      _gradeId = id;
      _groupId = null;
      _gradeError = false;
      _groupError = false;
    });
    await cubit.loadGroups(id);
  }

  Future<void> _pickGroup(RegisterState state) async {
    final id = await showOptionPicker(
      context,
      title: context.t('auth.group'),
      selectedId: _groupId,
      options: [
        for (final group in state.groups)
          (id: group.id, label: context.isArabic ? group.name : (group.nameEn?.trim().isNotEmpty == true ? group.nameEn! : group.name)),
      ],
    );
    if (id != null) setState(() { _groupId = id; _groupError = false; });
  }

  String _gradeLabel(GradeOption grade) => context.isArabic
      ? grade.name
      : (grade.nameEn?.trim().isNotEmpty == true ? grade.nameEn! : grade.name);

  String _teamLabel(FootballTeamOption team) => context.isArabic
      ? '${team.nameAr} · ${team.countryAr}'
      : '${team.name} · ${team.country}';

  Widget _teamLogo(FootballTeamOption team) {
    final baseUri = Uri.tryParse(AppConfig.apiBaseUrl);
    final logoUri = baseUri == null ? null : team.logoUri(baseUri);
    final fallback = Icon(Icons.sports_soccer_rounded, color: AppColors.wine);
    return Container(
      width: 42,
      height: 42,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
      ),
      child: logoUri == null
          ? fallback
          : Image.network(
              logoUri.toString(),
              semanticLabel: context.isArabic ? team.nameAr : team.name,
              fit: BoxFit.contain,
              cacheWidth: 96,
              cacheHeight: 96,
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : fallback,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }

  Widget? _selectedTeamLogo(List<FootballTeamOption> teams, String? id) {
    final team = teams.where((team) => team.id == id).firstOrNull;
    return team == null ? null : _teamLogo(team);
  }

  Future<void> _pickTeam({required String title, required List<FootballTeamOption> teams, required bool egyptian}) async {
    final id = await showOptionPicker(
      context,
      title: title,
      selectedId: egyptian ? _egyptianTeamId : _internationalTeamId,
      options: [for (final team in teams) (id: team.id, label: _teamLabel(team))],
      leading: {for (final team in teams) team.id: _teamLogo(team)},
    );
    if (id == null) return;
    setState(() {
      if (egyptian) {
        _egyptianTeamId = id;
        _egyptianTeamError = false;
      } else {
        _internationalTeamId = id;
        _internationalTeamError = false;
      }
    });
  }

  String? _mobileError(String? value, {bool optional = false}) {
    final text = value ?? '';
    if (optional && text.trim().isEmpty) return null;
    return Validators.isValidEgyptianMobile(text) ? null : context.t('auth.err.phone');
  }

  Widget _yesNoField({
    required String label,
    required bool? value,
    required ValueChanged<bool> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(alignment: AlignmentDirectional.centerStart, child: Text(label, style: AppText.body)),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text(context.t('common.yes')),
              selected: value == true,
              onSelected: (_) => onChanged(true),
            ),
            ChoiceChip(
              label: Text(context.t('common.no')),
              selected: value == false,
              onSelected: (_) => onChanged(false),
            ),
          ],
        ),
        if (_attemptedSubmit && value == null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 12),
            child: Text(context.t('auth.err.requiredChoice'), style: AppText.caption.copyWith(color: AppColors.danger)),
          ),
      ],
    );
  }

  void _submit() {
    final valid = _formKey.currentState?.validate() ?? false;
    final isMinor = _isMinor;
    setState(() {
      _attemptedSubmit = true;
      _gradeError = _gradeId == null;
      _groupError = _groupId == null;
      _egyptianTeamError = _egyptianTeamId == null;
      _internationalTeamError = _internationalTeamId == null;
      _birthDateError = _birthDate == null;
      _legalError = !_legalAccepted;
    });
    if (_fatherPhone.text.trim().isEmpty && _motherPhone.text.trim().isEmpty) {
      AppDialogs.warning(context, message: context.t('auth.err.parentContact'));
      return;
    }
    if (_password.text != _confirm.text) {
      AppDialogs.warning(context, message: context.t('auth.err.mismatch'));
      return;
    }
    if (_birthDate == null) {
      AppDialogs.warning(context, message: context.t('auth.err.birthDate'));
      return;
    }
    if (!_legalAccepted) {
      AppDialogs.warning(context, message: context.t('auth.err.legalConsent'));
      return;
    }
    final guardianName = _guardianName.text.trim();
    final guardianPhone = _guardianPhone.text.trim();
    if (isMinor) {
      if (guardianName.length < 2) {
        AppDialogs.warning(context, message: context.t('auth.err.guardianName'));
        return;
      }
      if (!RegExp(r'^\+?[0-9]{8,15}$').hasMatch(guardianPhone)) {
        AppDialogs.warning(context, message: context.t('auth.err.guardianPhone'));
        return;
      }
      if (!_guardianConsent) {
        AppDialogs.warning(context, message: context.t('auth.err.guardianConsent'));
        return;
      }
    }
    if (!valid || _gradeId == null || _groupId == null || _egyptianTeamId == null || _internationalTeamId == null || _isDeacon == null || _outsideArea == null) return;
    final cubit = context.read<RegisterCubit>();
    cubit.submit(
      fullName: _name.text,
      phone: _phone.text,
      password: _password.text,
      gradeId: _gradeId!,
      groupId: _groupId!,
      egyptianFootballTeamId: _egyptianTeamId!,
      internationalFootballTeamId: _internationalTeamId!,
      nationalId: Validators.normalizeDigits(_nationalId.text.trim()),
      fatherPhone: _fatherPhone.text,
      motherPhone: _motherPhone.text,
      confessionFather: _confessionFather.text,
      confessionChurch: _confessionChurch.text,
      isDeacon: _isDeacon!,
      outsideArea: _outsideArea!,
      whatsAppPhone: _whatsAppPhone.text,
      registrationNotes: _registrationNotes.text,
      acceptedLegalVersion: cubit.state.legalVersion,
      birthDate: _isoBirthDate,
      guardianName: isMinor ? guardianName : null,
      guardianPhone: isMinor ? guardianPhone : null,
      guardianConsent: isMinor ? true : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RegisterCubit, RegisterState>(
      listener: (context, state) {
        if (state.status.isSuccess && state.receipt != null) {
          final receipt = state.receipt!;
          AppDialogs.success(
            context,
            title: context.t('auth.registrationPendingTitle'),
            message: context.t('auth.registrationPendingMessage', {'name': receipt.fullName, 'id': receipt.nationalId}),
          ).then((_) {
            if (context.mounted) context.go(AppRoutes.login);
          });
        } else if (state.status.isFailure && state.failure != null) {
          AppDialogs.error(context, message: authFailureMessage(context, state.failure!));
        }
      },
      builder: (context, state) {
        final gradeName = state.grades
            .where((g) => g.id == _gradeId)
            .map(_gradeLabel)
            .firstOrNull;
        final groupName = state.groups
            .where((g) => g.id == _groupId)
            .map((g) => context.isArabic ? g.name : (g.nameEn?.trim().isNotEmpty == true ? g.nameEn! : g.name))
            .firstOrNull;
        final egyptianTeamName = state.egyptianTeams
            .where((team) => team.id == _egyptianTeamId)
            .map(_teamLabel)
            .firstOrNull;
        final internationalTeamName = state.internationalTeams
            .where((team) => team.id == _internationalTeamId)
            .map(_teamLabel)
            .firstOrNull;
        return Scaffold(
          backgroundColor: AppColors.cream,
          body: AppBackground(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Stack(
                    children: [
                      AppImage(
                        AppAssets.heroSignup,
                        width: double.infinity,
                        height: 250,
                      ),
                      Container(
                        height: 250,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppColors.purple.withValues(alpha: 0.75),
                              Colors.transparent,
                              AppColors.cream,
                            ],
                            stops: const [0, 0.55, 1],
                          ),
                        ),
                      ),
                      SafeArea(
                        child: Column(
                          children: [
                            const SizedBox(height: 8),
                            const OsretyBrand(
                              scale: 0.47,
                              showIcon: true,
                              inverse: true,
                              showDescription: false,
                            ),
                            Text(
                              context.t('common.tagline'),
                              style: AppText.bodyMuted.copyWith(color: AppColors.goldLight),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          Text(context.t('auth.createAccount'), style: AppText.h1),
                          const SizedBox(height: 14),
                          Align(alignment: AlignmentDirectional.centerStart, child: Text(context.t('auth.studentDetails'), style: AppText.h3)),
                          const SizedBox(height: 10),
                          SaleebTextField(
                            label: context.t('auth.fullNameFour'),
                            icon: Icons.person_outline_rounded,
                            controller: _name,
                            textInputAction: TextInputAction.next,
                            validator: (v) => Validators.isValidFourPartName(v ?? '') ? null : context.t('auth.err.nameFour'),
                          ),
                          const SizedBox(height: 12),
                          SaleebTextField(
                            label: context.t('auth.studentPhone'),
                            icon: Icons.phone_outlined,
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            validator: _mobileError,
                          ),
                          const SizedBox(height: 12),
                          SaleebTextField(
                            label: context.t('auth.fatherPhoneOptional'),
                            icon: Icons.phone_outlined,
                            controller: _fatherPhone,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => setState(() {}),
                            validator: (v) => _mobileError(v, optional: true),
                          ),
                          const SizedBox(height: 12),
                          SaleebTextField(
                            label: context.t('auth.motherPhoneOptional'),
                            icon: Icons.phone_outlined,
                            controller: _motherPhone,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => setState(() {}),
                            validator: (v) => _mobileError(v, optional: true),
                          ),
                          Padding(
                            padding: const EdgeInsetsDirectional.only(start: 12, bottom: 4),
                            child: Text(context.t('auth.parentContactHint'), style: AppText.caption),
                          ),
                          if (_attemptedSubmit && _fatherPhone.text.trim().isEmpty && _motherPhone.text.trim().isEmpty)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(start: 12, bottom: 8),
                              child: Text(context.t('auth.err.parentContact'), style: AppText.caption.copyWith(color: AppColors.danger)),
                            ),
                          const SizedBox(height: 12),
                          SaleebTextField(
                            label: context.t('auth.nationalId'),
                            icon: Icons.badge_outlined,
                            controller: _nationalId,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            maxLength: 14,
                            validator: (v) => Validators.isValidNationalId(v ?? '') ? null : context.t('auth.err.nationalIdInvalid'),
                          ),
                          const SizedBox(height: 12),
                          SelectField(
                            label: context.t('auth.birthDate'),
                            icon: Icons.cake_outlined,
                            value: _birthDate == null ? null : context.l10n.date(_birthDate!),
                            errorText: _birthDateError ? context.t('auth.err.birthDate') : null,
                            onTap: _pickBirthDate,
                          ),
                          const SizedBox(height: 12),
                          SaleebTextField(
                            label: context.t('auth.whatsAppPhone'),
                            icon: Icons.chat_outlined,
                            controller: _whatsAppPhone,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            validator: (v) => _mobileError(v, optional: true),
                          ),
                          const SizedBox(height: 12),
                          SaleebTextField(
                            label: context.t('auth.confessionFather'),
                            icon: Icons.person_outline_rounded,
                            controller: _confessionFather,
                            textInputAction: TextInputAction.next,
                            validator: (v) => (v == null || v.trim().length < 2) ? context.t('auth.err.required') : null,
                          ),
                          const SizedBox(height: 12),
                          SaleebTextField(
                            label: context.t('auth.confessionChurch'),
                            icon: Icons.church_outlined,
                            controller: _confessionChurch,
                            textInputAction: TextInputAction.next,
                            validator: (v) => (v == null || v.trim().length < 2) ? context.t('auth.err.required') : null,
                          ),
                          const SizedBox(height: 10),
                          _yesNoField(
                            label: context.t('auth.isDeacon'),
                            value: _isDeacon,
                            onChanged: (value) => setState(() => _isDeacon = value),
                          ),
                          const SizedBox(height: 8),
                          _yesNoField(
                            label: context.t('auth.outsideArea'),
                            value: _outsideArea,
                            onChanged: (value) => setState(() => _outsideArea = value),
                          ),
                          if (_isMinor) ...[
                            const SizedBox(height: 12),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                context.t('auth.minorNotice'),
                                style: AppText.caption.copyWith(color: AppColors.wine),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SaleebTextField(
                              label: context.t('auth.guardianName'),
                              icon: Icons.family_restroom_outlined,
                              controller: _guardianName,
                              textInputAction: TextInputAction.next,
                              validator: (v) => (v ?? '').trim().length >= 2 ? null : context.t('auth.err.guardianName'),
                            ),
                            const SizedBox(height: 12),
                            SaleebTextField(
                              label: context.t('auth.guardianPhone'),
                              icon: Icons.phone_outlined,
                              controller: _guardianPhone,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              validator: (v) => RegExp(r'^\+?[0-9]{8,15}$').hasMatch((v ?? '').trim())
                                  ? null
                                  : context.t('auth.err.guardianPhone'),
                            ),
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              value: _guardianConsent,
                              onChanged: (v) => setState(() => _guardianConsent = v ?? false),
                              title: Text(context.t('auth.guardianConsent'), style: AppText.body),
                            ),
                          ],
                          const SizedBox(height: 12),
                          SaleebTextField(
                            label: context.t('auth.registrationNotes'),
                            icon: Icons.notes_rounded,
                            controller: _registrationNotes,
                            keyboardType: TextInputType.multiline,
                            maxLines: 3,
                            maxLength: 500,
                          ),
                          const SizedBox(height: 18),
                          Align(alignment: AlignmentDirectional.centerStart, child: Text(context.t('auth.accountDetails'), style: AppText.h3)),
                          const SizedBox(height: 10),
                          SaleebTextField(
                            label: context.t('auth.password'),
                            icon: Icons.lock_outline_rounded,
                            controller: _password,
                            obscure: true,
                            onChanged: (_) => setState(() {}),
                            validator: (v) =>
                                Validators.isValidPassword(v ?? '')
                                ? null
                                : context.t('auth.err.weak'),
                          ),
                          if (_password.text.isNotEmpty)
                            PasswordStrengthIndicator(password: _password.text),
                          const SizedBox(height: 12),
                          SaleebTextField(
                            label: context.t('auth.confirmPassword'),
                            icon: Icons.lock_reset_rounded,
                            controller: _confirm,
                            obscure: true,
                            validator: (v) => (v == null || v.isEmpty) ? context.t('auth.err.passwordRequired') : null,
                          ),
                          const SizedBox(height: 12),
                          SelectField(
                            label: context.t('auth.grade'),
                            icon: Icons.school_outlined,
                            value: gradeName,
                            errorText: _gradeError
                                ? context.t('auth.err.grade')
                                : null,
                            onTap: () => _pickGrade(state),
                          ),
                          if (_gradeId != null) ...[
                            const SizedBox(height: 12),
                            SelectField(
                              label: context.t('auth.group'),
                              icon: Icons.class_outlined,
                              value: groupName,
                              errorText: _groupError ? context.t('auth.err.group') : null,
                              onTap: () => _pickGroup(state),
                            ),
                            if (state.groups.isEmpty)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(top: 6),
                                child: Text(context.t('auth.noGroupsForGrade'), style: AppText.caption.copyWith(color: AppColors.danger)),
                              ),
                          ],
                          const SizedBox(height: 12),
                          SelectField(
                            label: context.t('auth.egyptianFootballTeam'),
                            icon: Icons.sports_soccer_rounded,
                            value: egyptianTeamName,
                            leading: _selectedTeamLogo(state.egyptianTeams, _egyptianTeamId),
                            errorText: _egyptianTeamError ? context.t('auth.err.footballTeam') : null,
                            onTap: () => _pickTeam(title: context.t('auth.egyptianFootballTeam'), teams: state.egyptianTeams, egyptian: true),
                          ),
                          const SizedBox(height: 12),
                          SelectField(
                            label: context.t('auth.internationalFootballTeam'),
                            icon: Icons.sports_soccer_rounded,
                            value: internationalTeamName,
                            leading: _selectedTeamLogo(state.internationalTeams, _internationalTeamId),
                            errorText: _internationalTeamError ? context.t('auth.err.footballTeam') : null,
                            onTap: () => _pickTeam(title: context.t('auth.internationalFootballTeam'), teams: state.internationalTeams.where((team) => team.kind == 'club').toList(), egyptian: false),
                          ),
                          const SizedBox(height: 12),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: _legalAccepted,
                            onChanged: (v) => setState(() {
                              _legalAccepted = v ?? false;
                              _legalError = false;
                            }),
                            title: Text(context.t('auth.legalAgree'), style: AppText.body),
                          ),
                          Wrap(
                            spacing: 4,
                            children: [
                              TextButton(
                                onPressed: () => openLegalPage(context, LegalDocument.privacyKey),
                                child: Text(context.t('settings.privacyPolicy')),
                              ),
                              TextButton(
                                onPressed: () => openLegalPage(context, LegalDocument.termsKey),
                                child: Text(context.t('settings.termsOfUse')),
                              ),
                              TextButton(
                                onPressed: () => openLegalPage(context, LegalDocument.communityStandardsKey),
                                child: Text(context.t('settings.communityStandards')),
                              ),
                            ],
                          ),
                          if (_legalError)
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                context.t('auth.err.legalConsent'),
                                style: AppText.caption.copyWith(color: AppColors.danger),
                              ),
                            ),
                          const SizedBox(height: 8),
                          PrimaryButton(
                            label: context.t('auth.register'),
                            loading: state.status.isSubmitting,
                            onPressed: _submit,
                          ),
                          const SizedBox(height: 14),
                          SaleebCard(
                            child: Row(
                              children: [
                                Icon(
                                  Icons.card_giftcard_rounded,
                                  color: AppColors.wine,
                                  size: 34,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(context.t('auth.welcomeGift'), style: AppText.h3),
                                ),
                                const StafroChip(amount: 50),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => context.go(AppRoutes.login),
                            child: Text(
                              context.t('auth.haveAccount'),
                              style: AppText.h3.copyWith(color: AppColors.wine),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
