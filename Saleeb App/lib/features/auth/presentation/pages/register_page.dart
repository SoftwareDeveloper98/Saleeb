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
import 'package:saleeb_app/features/auth/domain/entities/football_team_option.dart';
import 'package:saleeb_app/features/auth/presentation/auth_failure_message.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/auth/presentation/cubit/register_cubit.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _gradeId;
  String? _egyptianTeamId;
  String? _internationalTeamId;
  bool _gradeError = false;
  bool _egyptianTeamError = false;
  bool _internationalTeamError = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _pickGrade(RegisterState state) async {
    final id = await showOptionPicker(
      context,
      title: context.t('auth.grade'),
      selectedId: _gradeId,
      options: [for (final g in state.grades) (id: g.id, label: g.name)],
    );
    if (id != null) {
      setState(() {
        _gradeId = id;
        _gradeError = false;
      });
    }
  }

  String _teamLabel(FootballTeamOption team) => context.isArabic
      ? '${team.nameAr} · ${team.countryAr}'
      : '${team.name} · ${team.country}';

  Widget _teamLogo(FootballTeamOption team) {
    final baseUri = Uri.tryParse(AppConfig.apiBaseUrl);
    final logoUri = baseUri == null ? null : team.logoUri(baseUri);
    final fallback = const Icon(Icons.sports_soccer_rounded, color: AppColors.wine);
    return Container(
      width: 42,
      height: 42,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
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

  void _submit() {
    final valid = _formKey.currentState?.validate() ?? false;
    setState(() {
      _gradeError = _gradeId == null;
      _egyptianTeamError = _egyptianTeamId == null;
      _internationalTeamError = _internationalTeamId == null;
    });
    if (_password.text != _confirm.text) {
      AppDialogs.warning(context, message: context.t('auth.err.mismatch'));
      return;
    }
    if (!valid || _gradeId == null || _egyptianTeamId == null || _internationalTeamId == null) return;
    context.read<RegisterCubit>().submit(
      fullName: _name.text,
      phone: _phone.text,
      password: _password.text,
      gradeId: _gradeId!,
      egyptianFootballTeamId: _egyptianTeamId!,
      internationalFootballTeamId: _internationalTeamId!,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RegisterCubit, RegisterState>(
      listener: (context, state) {
        if (state.status.isSuccess && state.user != null) {
          final user = state.user!;
          AppDialogs.success(
            context,
            title: context.t('auth.registerDone'),
            message: context.t('auth.registerDoneMsg', {'name': user.displayName, 'id': user.nationalId ?? ''}),
          ).then((_) {
            if (context.mounted) context.read<AuthBloc>().add(AuthSignedIn(user));
          });
        } else if (state.status.isFailure && state.failure != null) {
          AppDialogs.error(context, message: authFailureMessage(context, state.failure!));
        }
      },
      builder: (context, state) {
        final gradeName = state.grades
            .where((g) => g.id == _gradeId)
            .map((g) => g.name)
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
                          SaleebTextField(
                            label: context.t('auth.fullName'),
                            icon: Icons.person_outline_rounded,
                            controller: _name,
                            textInputAction: TextInputAction.next,
                            validator: (v) =>
                                Validators.isValidFullName(v ?? '')
                                ? null
                                : context.t('auth.err.name'),
                          ),
                          const SizedBox(height: 12),
                          SaleebTextField(
                            label: context.t('auth.phone'),
                            icon: Icons.phone_outlined,
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            validator: (v) =>
                                Validators.isValidEgyptianMobile(v ?? '')
                                ? null
                                : context.t('auth.err.phone'),
                          ),
                          const SizedBox(height: 12),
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
                          const SizedBox(height: 20),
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
