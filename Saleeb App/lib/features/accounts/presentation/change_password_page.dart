import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/validators.dart';
import 'package:saleeb_app/core/widgets/app_background.dart';
import 'package:saleeb_app/core/widgets/password_strength_indicator.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_text_field.dart';
import 'package:saleeb_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:saleeb_app/features/auth/presentation/auth_failure_message.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';

/// Shown right after signing in with a temporary or manager-set password
/// (`mustChangePassword`), and reachable voluntarily. The router keeps the
/// person here until the password has been replaced.
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _key = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_key.currentState?.validate() ?? false)) return;
    final me = context.me;
    setState(() => _busy = true);
    final r = await sl<ChangePassword>()(ChangePasswordParams(userId: me.id, current: _current.text, next: _next.text, confirm: _confirm.text));
    if (!mounted) return;
    setState(() => _busy = false);
    final f = r.failureOrNull;
    if (f != null) {
      await AppDialogs.error(context, message: authFailureMessage(context, f));
      return;
    }
    context.read<AuthBloc>().add(const AuthUserRefreshed());
    await AppDialogs.success(context, message: context.t('auth.passwordChanged'));
    if (mounted) context.go(AppRoutes.homeFor(me.isStudent));
  }

  @override
  Widget build(BuildContext context) {
    final forced = context.me.mustChangePassword;
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.wine,
        automaticallyImplyLeading: !forced,
        title: Text(context.t('auth.changePassword'), style: AppText.h2),
        actions: [if (forced) TextButton(onPressed: () => context.read<AuthBloc>().add(const AuthLogoutRequested()), child: Text(context.t('auth.logout')))],
      ),
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: _key,
                  child: Column(children: [
                    if (forced) Padding(padding: const EdgeInsets.only(bottom: 16), child: Text(context.t('auth.mustChange'), textAlign: TextAlign.center, style: AppText.bodyMuted)),
                    SaleebTextField(label: context.t('auth.currentPassword'), icon: Icons.lock_outline_rounded, controller: _current, obscure: true, textInputAction: TextInputAction.next, validator: (v) => (v ?? '').isEmpty ? context.t('auth.err.passwordRequired') : null),
                    const SizedBox(height: 12),
                    SaleebTextField(label: context.t('auth.newPassword'), icon: Icons.lock_reset_rounded, controller: _next, obscure: true, textInputAction: TextInputAction.next, onChanged: (_) => setState(() {}), validator: (v) => Validators.isValidPassword(v ?? '') ? null : context.t('auth.err.weak')),
                    if (_next.text.isNotEmpty) PasswordStrengthIndicator(password: _next.text),
                    const SizedBox(height: 12),
                    SaleebTextField(label: context.t('auth.confirmPassword'), icon: Icons.lock_reset_rounded, controller: _confirm, obscure: true, onSubmitted: (_) => _submit(), validator: (v) => v != _next.text ? context.t('auth.err.mismatch') : null),
                    const SizedBox(height: 20),
                    PrimaryButton(label: context.t('auth.changePassword'), loading: _busy, onPressed: _submit),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
