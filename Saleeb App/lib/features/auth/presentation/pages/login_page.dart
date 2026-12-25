import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_look.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/app_background.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:saleeb_app/core/widgets/osrety_brand.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/features/auth/domain/failures/auth_failures.dart';
import 'package:saleeb_app/features/auth/presentation/auth_failure_message.dart';
import 'package:saleeb_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:saleeb_app/features/auth/presentation/cubit/login_cubit.dart';

/// Branded welcome panel shown above the sign-in form.
///
/// The gradient, brand pill and decorative accents give the first screen a
/// warm, energetic identity while the form card overlaps its lower edge to
/// connect the two surfaces.
class _LoginHero extends StatelessWidget {
  const _LoginHero({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final look = SaleebLook.of(context);
    final foreground = AppColors.onWineGradient;
    final radius = BorderRadius.circular(look.heroRadius);
    final topColor =
        Color.lerp(palette.primaryLight, AppColors.white, 0.08) ??
        palette.primaryLight;
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: palette.primary.withValues(alpha: look.isDark ? 0.34 : 0.26),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [topColor, palette.primary, palette.primaryDark],
                    stops: const [0, 0.42, 1],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: CustomPaint(
                    painter: _HeroDecorPainter(
                      accent: palette.accent,
                      isDark: look.isDark,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 46),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    _BrandLockupCard(onDark: look.isDark),
                    const SizedBox(height: 16),
                    // The display headline stays large but caps its own text
                    // scaling so long localized titles wrap on word boundaries
                    // instead of breaking mid-word on narrow, zoomed screens.
                    MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.4,
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: AppText.display.copyWith(
                            color: foreground,
                            fontWeight: FontWeight.w900,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: AppText.body.copyWith(
                          color: foreground.withValues(alpha: 0.96),
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandLockupCard extends StatelessWidget {
  const _BrandLockupCard({required this.onDark});

  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: onDark ? 0.28 : 0.14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: const FittedBox(
        fit: BoxFit.scaleDown,
        child: OsretyBrand(
          scale: 0.48,
          showIcon: true,
          showDescription: false,
        ),
      ),
    );
  }
}

/// Lightweight vector decoration for the hero: soft light blooms, rings and
/// sparkles. Kept as a single static painter so the welcome panel stays cheap.
class _HeroDecorPainter extends CustomPainter {
  const _HeroDecorPainter({required this.accent, required this.isDark});

  final Color accent;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Warm coral bloom near the top end.
    final glowCenter = Offset(w * 0.92, h * 0.08);
    final glowRadius = w * 0.52;
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: isDark ? 0.42 : 0.50),
          accent.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: glowCenter, radius: glowRadius));
    canvas.drawCircle(glowCenter, glowRadius, glowPaint);

    // Soft lift behind the lower-start edge.
    final liftCenter = Offset(w * 0.02, h * 0.98);
    final liftRadius = w * 0.58;
    final liftPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.white.withValues(alpha: 0.18),
          AppColors.white.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: liftCenter, radius: liftRadius));
    canvas.drawCircle(liftCenter, liftRadius, liftPaint);

    // Concentric rings tucked into the top-start corner.
    final corner = Offset(w * 0.02, h * 0.02);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..color = AppColors.white.withValues(alpha: 0.07);
    canvas.drawCircle(corner, w * 0.27, ring);
    ring
      ..strokeWidth = 1.4
      ..color = AppColors.white.withValues(alpha: 0.16);
    canvas.drawCircle(corner, w * 0.36, ring);

    // A few four-point sparkles and dots for a youthful, celebratory touch.
    _sparkle(
      canvas,
      Offset(w * 0.09, h * 0.54),
      w * 0.026,
      AppColors.white.withValues(alpha: 0.55),
    );
    _sparkle(
      canvas,
      Offset(w * 0.91, h * 0.62),
      w * 0.020,
      accent.withValues(alpha: 0.9),
    );
    _sparkle(
      canvas,
      Offset(w * 0.84, h * 0.16),
      w * 0.016,
      AppColors.white.withValues(alpha: 0.50),
    );
    final dot = Paint()..color = AppColors.white.withValues(alpha: 0.34);
    canvas.drawCircle(Offset(w * 0.16, h * 0.84), 2.4, dot);
    canvas.drawCircle(Offset(w * 0.90, h * 0.38), 1.8, dot);
    canvas.drawCircle(Offset(w * 0.74, h * 0.90), 1.5, dot);
  }

  void _sparkle(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx + radius * 0.18,
        center.dy - radius * 0.18,
        center.dx + radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + radius * 0.18,
        center.dy + radius * 0.18,
        center.dx,
        center.dy + radius,
      )
      ..quadraticBezierTo(
        center.dx - radius * 0.18,
        center.dy + radius * 0.18,
        center.dx - radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - radius * 0.18,
        center.dy - radius * 0.18,
        center.dx,
        center.dy - radius,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _HeroDecorPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.isDark != isDark;
}

/// Elevated form surface that overlaps the hero panel.
class _LoginFormCard extends StatelessWidget {
  const _LoginFormCard({
    required this.formKey,
    required this.identifier,
    required this.password,
    required this.autovalidate,
    required this.validateIdentifier,
    required this.validatePassword,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController identifier;
  final TextEditingController password;
  final bool autovalidate;
  final FormFieldValidator<String> validateIdentifier;
  final FormFieldValidator<String> validatePassword;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final look = SaleebLook.of(context);
    final accent = look.isDark ? palette.primaryLight : palette.primary;
    final radius = BorderRadius.circular(look.cardRadius);
    final borderColor =
        Color.lerp(look.cardBorder, palette.primary, 0.10) ?? look.cardBorder;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: radius,
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: palette.primary.withValues(alpha: look.isDark ? 0.22 : 0.12),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
          if (!look.isDark)
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: AutofillGroup(
        child: Form(
          key: formKey,
          autovalidateMode: autovalidate
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _LoginField(
                label: context.t('auth.nationalId'),
                icon: Icons.badge_outlined,
                controller: identifier,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                maxLength: 14,
                autofillHints: const [AutofillHints.username],
                validator: validateIdentifier,
              ),
              const SizedBox(height: 14),
              _LoginField(
                label: context.t('auth.password'),
                icon: Icons.lock_outline_rounded,
                controller: password,
                obscure: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                validator: validatePassword,
                onSubmitted: (_) => onSubmit(),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: () => context.push(AppRoutes.forgotPassword),
                  icon: Icon(Icons.lock_reset_rounded, size: 18, color: accent),
                  label: Text(context.t('auth.forgot')),
                  style: TextButton.styleFrom(
                    foregroundColor: accent,
                    minimumSize: const Size(
                      AppSpace.touchTarget,
                      AppSpace.touchTarget,
                    ),
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    textStyle: AppText.body.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              BlocBuilder<LoginCubit, LoginState>(
                buildWhen: (previous, current) =>
                    previous.status != current.status,
                builder: (context, state) => PrimaryButton(
                  label: context.t('auth.login'),
                  icon: Icons.login_rounded,
                  loading: state.status.isSubmitting,
                  onPressed: onSubmit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Soft-filled rounded field with an icon tile, focus glow and optional
/// password visibility control.
class _LoginField extends StatefulWidget {
  const _LoginField({
    required this.label,
    required this.icon,
    required this.controller,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.maxLength,
    this.autofillHints,
    this.validator,
    this.onSubmitted,
  });

  final String label;
  final IconData icon;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int? maxLength;
  final Iterable<String>? autofillHints;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onSubmitted;

  @override
  State<_LoginField> createState() => _LoginFieldState();
}

class _LoginFieldState extends State<_LoginField> {
  final FocusNode _focusNode = FocusNode();
  late bool _hidden = widget.obscure;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    final focused = _focusNode.hasFocus;
    if (_focused == focused || !mounted) return;
    setState(() => _focused = focused);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final look = SaleebLook.of(context);
    final accent = look.isDark ? palette.primaryLight : palette.primary;
    final fill =
        Color.lerp(palette.card, palette.primary, look.isDark ? 0.10 : 0.045) ??
        palette.card;
    final borderColor = palette.primary.withValues(
      alpha: look.isDark ? 0.28 : 0.17,
    );
    final radius = BorderRadius.circular(AppRadii.control + 2);
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: color, width: width),
    );
    final label = widget.label;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4, bottom: 7),
          child: ExcludeSemantics(
            child: Text(
              label,
              style: AppText.body.copyWith(
                color: palette.textDark,
                fontWeight: FontWeight.w700,
                fontSize: AppText.body.fontSize! * 0.9,
                height: 1.25,
              ),
            ),
          ),
        ),
        AnimatedContainer(
          duration: AppMotion.accessible(context, AppMotion.quick),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: _focused
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: look.isDark ? 0.26 : 0.16),
                      blurRadius: 18,
                      spreadRadius: 1,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : const [],
          ),
          child: Semantics(
            label: label,
            child: TextFormField(
              controller: widget.controller,
              focusNode: _focusNode,
              obscureText: _hidden,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              maxLength: widget.maxLength,
              autofillHints: widget.autofillHints,
              validator: widget.validator,
              onFieldSubmitted: widget.onSubmitted,
              enableSuggestions: !widget.obscure,
              autocorrect: !widget.obscure,
              style: AppText.body.copyWith(
                color: palette.textDark,
                fontWeight: FontWeight.w600,
              ),
              cursorColor: accent,
              decoration: InputDecoration(
                filled: true,
                fillColor: fill,
                counterText: '',
                errorMaxLines: 3,
                errorStyle: AppText.caption.copyWith(
                  color: AppColors.danger,
                  height: 1.35,
                ),
                contentPadding: const EdgeInsetsDirectional.fromSTEB(
                  2,
                  16,
                  8,
                  16,
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 52,
                  minHeight: 52,
                ),
                prefixIcon: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8, end: 8),
                  child: Center(
                    widthFactor: 1,
                    child: AnimatedContainer(
                      duration: AppMotion.accessible(context, AppMotion.quick),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: _focused ? 0.18 : 0.10),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(widget.icon, size: 20, color: accent),
                    ),
                  ),
                ),
                suffixIconConstraints: const BoxConstraints(
                  minWidth: 48,
                  minHeight: 48,
                ),
                suffixIcon: widget.obscure
                    ? Padding(
                        padding: const EdgeInsetsDirectional.only(end: 4),
                        child: IconButton(
                          tooltip: _hidden
                              ? context.t('auth.showPassword')
                              : context.t('auth.hidePassword'),
                          onPressed: () => setState(() => _hidden = !_hidden),
                          icon: Icon(
                            _hidden
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 21,
                            color: palette.textMuted,
                          ),
                        ),
                      )
                    : null,
                border: border(borderColor, 1.2),
                enabledBorder: border(borderColor, 1.2),
                focusedBorder: border(accent, 1.8),
                errorBorder: border(AppColors.danger, 1.4),
                focusedErrorBorder: border(AppColors.danger, 1.8),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Secondary call-to-action that leads to account creation.
class _RegisterCta extends StatelessWidget {
  const _RegisterCta({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final look = SaleebLook.of(context);
    final accent = look.isDark ? palette.primaryLight : palette.primary;
    final label = context.t('auth.noAccount');
    final radius = BorderRadius.circular(look.cardRadius);
    return Semantics(
      button: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: palette.primary.withValues(alpha: look.isDark ? 0.16 : 0.07),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color:
              Color.lerp(palette.card, palette.primary, look.isDark ? 0.08 : 0.03) ??
              palette.card,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: palette.primary.withValues(
                alpha: look.isDark ? 0.30 : 0.18,
              ),
              width: 1.2,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            enableFeedback: false,
            onTap: () {
              TouchFeedback.tap();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: AppText.body.copyWith(
                        color: palette.textDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: DirectionalIcon(
                        Icons.arrow_forward_rounded,
                        size: 20,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _attemptedSubmit = false;

  static final _nidPattern = RegExp(r'^\d{14}$');

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _validateIdentifier(String? value) {
    final nid = toAsciiDigits((value ?? '').trim());
    if (nid.isEmpty) {
      return context.t('auth.err.nationalIdRequired');
    }
    if (!_nidPattern.hasMatch(nid)) {
      return context.t('auth.err.nationalIdInvalid');
    }
    return null;
  }

  String? _validatePassword(String? value) =>
      (value == null || value.isEmpty)
      ? context.t('auth.err.passwordRequired')
      : null;

  void _submit() {
    if (!_attemptedSubmit) setState(() => _attemptedSubmit = true);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusManager.instance.primaryFocus?.unfocus();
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
          final title = context.t(
            f is InvalidCredentialsFailure ||
                    f is TooManyAttemptsFailure ||
                    f is AccountDisabledFailure
                ? 'auth.loginFailed'
                : 'dialog.error',
          );
          AppDialogs.error(
            context,
            title: title,
            message: authFailureMessage(context, f),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.cream,
        body: AppBackground(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 380;
                final gutter = constraints.maxWidth < 600
                    ? (compact ? 16.0 : 20.0)
                    : 32.0;
                final padding = EdgeInsets.fromLTRB(gutter, 8, gutter, 24);
                // Keep the composition vertically centered on tall screens
                // while still letting it scroll when the keyboard opens.
                final minHeight = (constraints.maxHeight - padding.vertical)
                    .clamp(0.0, double.infinity);
                return SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: padding,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: minHeight),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            FadeSlideIn(
                              offset: 14,
                              child: _LoginHero(
                                title: context.t('auth.welcomeBack'),
                                subtitle: context.t('auth.loginSub'),
                              ),
                            ),
                            Transform.translate(
                              offset: const Offset(0, -26),
                              child: FadeSlideIn(
                                index: 1,
                                offset: 18,
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: compact ? 2 : 4,
                                  ),
                                  child: _LoginFormCard(
                                    formKey: _formKey,
                                    identifier: _identifier,
                                    password: _password,
                                    autovalidate: _attemptedSubmit,
                                    validateIdentifier: _validateIdentifier,
                                    validatePassword: _validatePassword,
                                    onSubmit: _submit,
                                  ),
                                ),
                              ),
                            ),
                            Transform.translate(
                              offset: const Offset(0, -12),
                              child: FadeSlideIn(
                                index: 2,
                                offset: 16,
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: compact ? 2 : 4,
                                  ),
                                  child: _RegisterCta(
                                    onTap: () => context.go(AppRoutes.register),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
