import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/dialogs/dialog_config.dart';
import 'package:saleeb_app/core/dialogs/dialog_theme_manager.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/network/api_error.dart' show ApiUnsupportedFailure;
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/features/seasons/presentation/season_cubit.dart';
import 'package:saleeb_app/features/seasons/presentation/season_palette_builder.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';

/// An extra button of a dialog.
class DialogAction {
  const DialogAction({required this.label, this.onPressed, this.primary = false, this.result});

  final String label;

  /// Runs before the dialog closes.
  final VoidCallback? onPressed;
  final bool primary;
  final Object? result;
}

/// Season facts for the manager, read from the nearest [SeasonCubit] (the
/// previewed season while an admin previews one).
DialogSeasonInfo dialogSeasonOf(BuildContext context) {
  try {
    final st = context.read<SeasonCubit>().state;
    final p = paletteOf(st.theme);
    return DialogSeasonInfo(seasonId: st.season?.id, primary: p.primary, accent: p.accent, surface: p.card, textDark: p.textDark);
  } on Object {
    return const DialogSeasonInfo();
  }
}

/// The one place dialogs are shown from. Colours, shape, icons and animation
/// come from [DialogThemeManager]; nothing here is feature specific.
abstract final class AppDialogs {
  static Future<void> success(BuildContext context, {String? title, required String message, String? buttonLabel, List<DialogAction> actions = const [], KindStyle? previewStyle}) => _show<void>(
    context,
    AppSuccessDialog(title: title, message: message, buttonLabel: buttonLabel, actions: actions),
    DialogKind.success,
    previewStyle,
  );

  static Future<void> error(BuildContext context, {String? title, required String message, String? buttonLabel, List<DialogAction> actions = const [], KindStyle? previewStyle}) => _show<void>(
    context,
    AppErrorDialog(title: title, message: message, buttonLabel: buttonLabel, actions: actions),
    DialogKind.error,
    previewStyle,
  );

  static Future<void> warning(BuildContext context, {String? title, required String message, String? buttonLabel, List<DialogAction> actions = const [], KindStyle? previewStyle}) => _show<void>(
    context,
    AppWarningDialog(title: title, message: message, buttonLabel: buttonLabel, actions: actions),
    DialogKind.warning,
    previewStyle,
  );

  static Future<void> info(BuildContext context, {String? title, required String message, String? buttonLabel, List<DialogAction> actions = const [], KindStyle? previewStyle}) => _show<void>(
    context,
    AppInfoDialog(title: title, message: message, buttonLabel: buttonLabel, actions: actions),
    DialogKind.info,
    previewStyle,
  );

  /// Returns `true` only when the user confirms. [destructive] shows the
  /// warning look (delete, disable, irreversible actions).
  static Future<bool> confirm(
    BuildContext context, {
    String? title,
    required String message,
    String? confirmLabel,
    String? cancelLabel,
    bool destructive = false,
    KindStyle? previewStyle,
  }) async {
    final r = await _show<bool>(
      context,
      AppConfirmationDialog(title: title, message: message, confirmLabel: confirmLabel, cancelLabel: cancelLabel, destructive: destructive),
      destructive ? DialogKind.warning : DialogKind.confirm,
      previewStyle,
    );
    return r == true;
  }

  /// Shows [failure] as a friendly localized error dialog. Never raw
  /// exception text.
  static Future<void> failure(BuildContext context, Failure failure, {String? title}) => error(
    context,
    title: title,
    message: failureMessage(context, failure),
  );

  /// Localized user-facing text for [failure].
  static String failureMessage(BuildContext context, Failure failure) => switch (failure) {
    ValidationFailure(:final message) => context.t(message),
    UnauthorizedFailure() => context.t('state.unauthorizedMsg'),
    InteractionDisabledFailure() => context.t('community.interactionDisabled'),
    NetworkFailure() => context.t('state.offlineMsg'),
    NotFoundFailure() => context.t('state.notFoundMsg'),
    ApiUnsupportedFailure() => context.t('state.unsupportedMsg'),
    _ => context.t('state.errorMsg'),
  };

  static Future<T?> _show<T>(BuildContext context, Widget dialog, DialogKind kind, KindStyle? preview) {
    final mgr = sl<DialogThemeManager>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final style = mgr.resolve(kind, season: dialogSeasonOf(context), dark: dark, preview: preview);
    if (style.haptic) HapticFeedback.mediumImpact();
    if (style.sound) TouchFeedback.alert();
    final reduce = MediaQuery.disableAnimationsOf(context);
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: kind != DialogKind.confirm,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: AppColors.black54,
      transitionDuration: reduce || style.animation == 'none' ? Duration.zero : const Duration(milliseconds: 260),
      pageBuilder: (ctx, _, _) {
        final keyboardInset = MediaQuery.viewInsetsOf(ctx).bottom;
        return SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = math.max(0.0, math.min(420.0, constraints.maxWidth - 32)).toDouble();
              final maxHeight = math.max(0.0, constraints.maxHeight - keyboardInset - 24).toDouble();
              return Padding(
                padding: EdgeInsets.only(bottom: keyboardInset),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: math.max(0.0, maxHeight - 16).toDouble()),
                        child: Center(child: _StyleScope(style: style, child: dialog)),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
      transitionBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic, reverseCurve: Curves.easeIn);
        return switch (style.animation) {
          'fade' => FadeTransition(opacity: curved, child: child),
          'slide' => SlideTransition(position: Tween(begin: const Offset(0, 0.12), end: Offset.zero).animate(curved), child: FadeTransition(opacity: curved, child: child)),
          'none' => child,
          _ => ScaleTransition(scale: Tween(begin: 0.88, end: 1.0).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutBack)), child: FadeTransition(opacity: curved, child: child)),
        };
      },
    );
  }
}

class _StyleScope extends InheritedWidget {
  const _StyleScope({required this.style, required super.child});

  final ResolvedDialogStyle style;

  static ResolvedDialogStyle of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<_StyleScope>()!.style;

  @override
  bool updateShouldNotify(_StyleScope old) => old.style != style;
}

/// Shared body of every dialog type.
class _DialogCard extends StatelessWidget {
  const _DialogCard({required this.title, required this.message, required this.actions});

  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final s = _StyleScope.of(context);
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: Material(
        color: s.background,
        elevation: 12,
        shadowColor: AppColors.black45,
        borderRadius: BorderRadius.circular(s.radius),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(color: s.accent.withValues(alpha: 0.14), shape: BoxShape.circle),
                      child: Icon(s.icon, color: s.accent, size: 40),
                    ),
                    if (s.ornament != null)
                      PositionedDirectional(
                        end: -6,
                        top: -4,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(color: s.background, shape: BoxShape.circle, border: Border.all(color: s.accent.withValues(alpha: 0.4))),
                          child: Icon(s.ornament, size: 14, color: s.accent),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(title, textAlign: TextAlign.center, style: AppText.h2.copyWith(color: s.text)),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center, style: AppText.body.copyWith(color: s.text.withValues(alpha: 0.85), height: 1.5)),
              const SizedBox(height: 20),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}

Widget _primaryButton(BuildContext context, ResolvedDialogStyle s, String label, VoidCallback onTap) => FilledButton(
  style: FilledButton.styleFrom(
    backgroundColor: s.button,
    foregroundColor: s.buttonText,
    minimumSize: const Size.fromHeight(48),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular((s.radius * 0.7).clamp(8, 28))),
  ),
  onPressed: onTap,
  child: Text(label, style: AppText.button.copyWith(color: s.buttonText)),
);

Widget _secondaryButton(BuildContext context, ResolvedDialogStyle s, String label, VoidCallback onTap) => OutlinedButton(
  style: OutlinedButton.styleFrom(
    foregroundColor: s.text,
    side: BorderSide(color: s.text.withValues(alpha: 0.3)),
    minimumSize: const Size.fromHeight(46),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular((s.radius * 0.7).clamp(8, 28))),
  ),
  onPressed: onTap,
  child: Text(label),
);

abstract class _SimpleDialog extends StatelessWidget {
  const _SimpleDialog({required this.titleText, required this.message, this.buttonLabel, this.actions = const [], super.key});

  final String? titleText;
  final String message;
  final String? buttonLabel;
  final List<DialogAction> actions;

  String defaultTitle(BuildContext c);

  @override
  Widget build(BuildContext context) {
    final s = _StyleScope.of(context);
    void close([Object? r]) => Navigator.of(context).pop(r);
    return _DialogCard(
      title: titleText ?? defaultTitle(context),
      message: message,
      actions: [
        for (final a in actions) ...[
          a.primary
              ? _primaryButton(context, s, a.label, () {
                  a.onPressed?.call();
                  close(a.result);
                })
              : _secondaryButton(context, s, a.label, () {
                  a.onPressed?.call();
                  close(a.result);
                }),
          const SizedBox(height: 8),
        ],
        _primaryButton(context, s, buttonLabel ?? context.t('common.ok'), close),
      ],
    );
  }
}

class AppSuccessDialog extends _SimpleDialog {
  const AppSuccessDialog({String? title, required super.message, super.buttonLabel, super.actions, super.key}) : super(titleText: title);

  @override
  String defaultTitle(BuildContext c) => c.t('dialog.success');
}

class AppErrorDialog extends _SimpleDialog {
  const AppErrorDialog({String? title, required super.message, super.buttonLabel, super.actions, super.key}) : super(titleText: title);

  @override
  String defaultTitle(BuildContext c) => c.t('dialog.error');
}

class AppWarningDialog extends _SimpleDialog {
  const AppWarningDialog({String? title, required super.message, super.buttonLabel, super.actions, super.key}) : super(titleText: title);

  @override
  String defaultTitle(BuildContext c) => c.t('dialog.warning');
}

class AppInfoDialog extends _SimpleDialog {
  const AppInfoDialog({String? title, required super.message, super.buttonLabel, super.actions, super.key}) : super(titleText: title);

  @override
  String defaultTitle(BuildContext c) => c.t('dialog.info');
}

class AppConfirmationDialog extends StatelessWidget {
  const AppConfirmationDialog({this.title, required this.message, this.confirmLabel, this.cancelLabel, this.destructive = false, super.key});

  final String? title;
  final String message;
  final String? confirmLabel;
  final String? cancelLabel;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final s = _StyleScope.of(context);
    return _DialogCard(
      title: title ?? context.t(destructive ? 'dialog.warning' : 'dialog.confirm'),
      message: message,
      actions: [
        _primaryButton(context, s, confirmLabel ?? context.t('common.confirm'), () => Navigator.of(context).pop(true)),
        const SizedBox(height: 8),
        _secondaryButton(context, s, cancelLabel ?? context.t('common.cancel'), () => Navigator.of(context).pop(false)),
      ],
    );
  }
}
