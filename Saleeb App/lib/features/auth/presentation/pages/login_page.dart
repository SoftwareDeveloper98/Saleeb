import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/constants/app_assets.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/widgets/app_background.dart';
import 'package:saleeb_app/core/widgets/app_image.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_text_field.dart';
import 'package:saleeb_app/features/auth/domain/failures/auth_failures.dart';
import 'package:saleeb_app/features/auth/presentation/auth_failure_message.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/auth/presentation/cubit/login_cubit.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  static final _nidPattern = RegExp(r'^\d{14}$');

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<LoginCubit>().submit(
      identifier: toAsciiDigits(_identifier.text.trim()),
      password: _password.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<LoginCubit, LoginState>(
      listener: (context, state) {
        if (state.status.isSuccess && state.user != null) {
          // The router redirects to the role's home once the session changes.
          context.read<AuthBloc>().add(AuthSignedIn(state.user!));
        } else if (state.status.isFailure && state.failure != null) {
          final f = state.failure!;
          AppDialogs.error(
            context,
            title: context.t(f is InvalidCredentialsFailure || f is TooManyAttemptsFailure || f is AccountDisabledFailure ? 'auth.loginFailed' : 'dialog.error'),
            message: authFailureMessage(context, f),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.cream,
        body: AppBackground(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    const AppImage(
                      AppAssets.splashLogo,
                      width: 190,
                      height: 200,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 8),
                    Text(context.t('auth.welcomeBack'), style: AppText.h1),
                    const SizedBox(height: 4),
                    Text(
                      context.t('auth.loginSub'),
                      style: AppText.bodyMuted,
                    ),
                    const SizedBox(height: 22),
                    SaleebTextField(
                      label: context.t('auth.nationalId'),
                      icon: Icons.badge_outlined,
                      controller: _identifier,
                      keyboardType: TextInputType.number,
                      maxLength: 14,
                      textInputAction: TextInputAction.next,
                      validator: (v) {
                        final nid = toAsciiDigits((v ?? '').trim());
                        if (nid.isEmpty) {
                          return context.t('auth.err.nationalIdRequired');
                        }
                        if (!_nidPattern.hasMatch(nid)) {
                          return context.t('auth.err.nationalIdInvalid');
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    SaleebTextField(
                      label: context.t('auth.password'),
                      icon: Icons.lock_outline_rounded,
                      controller: _password,
                      obscure: true,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      validator: (v) => (v == null || v.isEmpty) ? context.t('auth.err.passwordRequired') : null,
                    ),
                    const SizedBox(height: 22),
                    BlocBuilder<LoginCubit, LoginState>(
                      builder: (context, state) => PrimaryButton(
                        label: context.t('auth.login'),
                        icon: Icons.login_rounded,
                        loading: state.status.isSubmitting,
                        onPressed: _submit,
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.push(AppRoutes.forgotPassword),
                      child: Text(context.t('auth.forgot'), style: AppText.body.copyWith(color: AppColors.wine)),
                    ),
                    TextButton(
                      onPressed: () => context.go(AppRoutes.register),
                      child: Text(
                        context.t('auth.noAccount'),
                        style: AppText.h3.copyWith(color: AppColors.wine),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
