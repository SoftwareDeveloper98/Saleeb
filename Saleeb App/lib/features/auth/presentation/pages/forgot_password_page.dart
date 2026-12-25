import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/validators.dart';
import 'package:saleeb_app/core/widgets/app_background.dart';
import 'package:saleeb_app/core/widgets/password_strength_indicator.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_segmented.dart';
import 'package:saleeb_app/core/widgets/saleeb_text_field.dart';
import 'package:saleeb_app/features/auth/presentation/auth_failure_message.dart';
import 'package:saleeb_app/features/auth/presentation/cubit/forgot_password_cubit.dart';

/// Password recovery flow (separate from login). Recovery identifiers may vary
/// by account type; login always requires the National ID. Responses do not
/// reveal whether an account exists.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _codeKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _identifier.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ForgotPasswordCubit, ForgotPasswordState>(
      listenWhen: (a, b) => a.failure != b.failure || a.step != b.step,
      listener: (context, st) {
        if (st.failure != null) {
          AppDialogs.error(context, message: authFailureMessage(context, st.failure!));
        } else if (st.step == ResetStep.done) {
          AppDialogs.success(context, title: context.t('auth.resetDone'), message: context.t('auth.resetDoneMsg')).then((_) {
            if (context.mounted) context.go(AppRoutes.login);
          });
        }
      },
      builder: (context, st) {
        final cubit = context.read<ForgotPasswordCubit>();
        return Scaffold(
          backgroundColor: AppColors.cream,
          appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, foregroundColor: AppColors.wine, title: Text(context.t('auth.forgotTitle'), style: AppText.h2)),
          body: AppBackground(
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: switch (st.step) {
                      ResetStep.form => _form(context, st, cubit),
                      ResetStep.submitted => _submitted(context, st, cubit),
                      _ => _codeStep(context, st, cubit),
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _form(BuildContext context, ForgotPasswordState st, ForgotPasswordCubit cubit) => Form(
    key: _formKey,
    child: Column(
      children: [
        Icon(Icons.lock_reset_rounded, size: 64, color: AppColors.wine),
        const SizedBox(height: 12),
        SaleebSegmented<bool>(
          expanded: true,
          segments: [
            SaleebSegment(value: true, label: context.t('reset.student'), icon: Icons.school_outlined),
            SaleebSegment(value: false, label: context.t('reset.staff'), icon: Icons.badge_outlined),
          ],
          selected: st.studentMode,
          onChanged: (student) {
            _identifier.clear();
            cubit.setMode(student: student);
          },
        ),
        const SizedBox(height: 14),
        Text(context.t(st.studentMode ? 'reset.studentSub' : 'reset.staffSub'), textAlign: TextAlign.center, style: AppText.bodyMuted),
        const SizedBox(height: 18),
        SaleebTextField(
          label: context.t(st.studentMode ? 'auth.studentId' : 'auth.identifier'),
          icon: st.studentMode ? Icons.badge_outlined : Icons.person_outline_rounded,
          controller: _identifier,
          keyboardType: st.studentMode ? TextInputType.text : TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _send(cubit),
          validator: (v) => (v == null || v.trim().isEmpty) ? context.t('auth.err.identifierRequired') : null,
        ),
        const SizedBox(height: 20),
        PrimaryButton(label: context.t('reset.send'), loading: st.busy, onPressed: () => _send(cubit)),
      ],
    ),
  );

  void _send(ForgotPasswordCubit cubit) {
    if (_formKey.currentState?.validate() ?? false) cubit.submit(_identifier.text);
  }

  Widget _submitted(BuildContext context, ForgotPasswordState st, ForgotPasswordCubit cubit) => Column(
    children: [
      Icon(Icons.mark_email_read_outlined, size: 64, color: AppColors.wine),
      const SizedBox(height: 12),
      Text(context.t('reset.submittedTitle'), textAlign: TextAlign.center, style: AppText.h2),
      const SizedBox(height: 8),
      Text(context.t(st.studentMode ? 'reset.submittedStudent' : 'reset.submittedStaff'), textAlign: TextAlign.center, style: AppText.bodyMuted),
      const SizedBox(height: 20),
      PrimaryButton(label: context.t('auth.backToLogin'), onPressed: () => context.go(AppRoutes.login)),
      if (!st.studentMode) TextButton(onPressed: cubit.openCodeStep, child: Text(context.t('reset.haveCode'))),
    ],
  );

  Widget _codeStep(BuildContext context, ForgotPasswordState st, ForgotPasswordCubit cubit) => Form(
    key: _codeKey,
    child: Column(
      children: [
        Text(context.t('reset.codeSub'), textAlign: TextAlign.center, style: AppText.bodyMuted),
        if (st.demoCode != null) ...[
          const SizedBox(height: 10),
          SaleebCard(child: Text(context.t('auth.demoCode', {'code': st.demoCode!}), textAlign: TextAlign.center, style: AppText.caption)),
        ],
        const SizedBox(height: 16),
        SaleebTextField(
          label: context.t('auth.identifier'),
          icon: Icons.person_outline_rounded,
          controller: _identifier..text = _identifier.text.isEmpty ? st.identifier : _identifier.text,
          textInputAction: TextInputAction.next,
          validator: (v) => (v == null || v.trim().isEmpty) ? context.t('auth.err.identifierRequired') : null,
        ),
        const SizedBox(height: 12),
        SaleebTextField(
          label: context.t('auth.code'),
          icon: Icons.pin_outlined,
          controller: _code,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          validator: (v) => (v == null || v.trim().isEmpty) ? context.t('auth.err.codeRequired') : null,
        ),
        const SizedBox(height: 12),
        SaleebTextField(
          label: context.t('auth.newPassword'),
          icon: Icons.lock_outline_rounded,
          controller: _password,
          obscure: true,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
          validator: (v) => Validators.isValidPassword(v ?? '') ? null : context.t('auth.err.weak'),
        ),
        if (_password.text.isNotEmpty) PasswordStrengthIndicator(password: _password.text),
        const SizedBox(height: 12),
        SaleebTextField(
          label: context.t('auth.confirmPassword'),
          icon: Icons.lock_reset_rounded,
          controller: _confirm,
          obscure: true,
          validator: (v) => (v == null || v.isEmpty) ? context.t('auth.err.passwordRequired') : null,
        ),
        const SizedBox(height: 20),
        PrimaryButton(
          label: context.t('auth.resetPassword'),
          loading: st.busy,
          onPressed: () {
            if (_codeKey.currentState?.validate() ?? false) {
              cubit.resetWithCode(identifier: _identifier.text, code: _code.text, password: _password.text, confirm: _confirm.text);
            }
          },
        ),
        TextButton(onPressed: cubit.back, child: Text(context.t('auth.backToLogin'))),
      ],
    ),
  );
}
