import 'package:flutter/material.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/clipboard/clipboard_service.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';

/// Copies [text] through the [ClipboardService] and reports the outcome.
/// "Copied" is shown only after the platform accepted the text.
Future<bool> copyText(BuildContext context, String text, {String successKey = 'copy.done'}) async {
  final result = await sl<ClipboardService>().copy(text);
  if (!context.mounted) return false;
  final failed = result.failureOrNull != null;
  showAppSnack(context, context.t(failed ? 'copy.failed' : successKey), error: failed);
  return !failed;
}

/// A small copy icon for one value.
class CopyIconButton extends StatelessWidget {
  const CopyIconButton({required this.text, this.successKey = 'copy.done', this.tooltipKey = 'copy.copy', super.key});

  final String text;
  final String successKey;
  final String tooltipKey;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.t(tooltipKey),
    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    icon: Icon(Icons.copy_rounded, size: 20, color: AppColors.wine),
    onPressed: text.isEmpty ? null : () => copyText(context, text, successKey: successKey),
  );
}

/// A labelled value that can be selected by hand or copied with one tap.
class CopyableField extends StatefulWidget {
  const CopyableField({required this.label, required this.value, this.secret = false, this.successKey = 'copy.done', this.copyLabelKey, this.ltr = false, super.key});

  final String label;
  final String value;

  /// Hidden behind dots until the eye is pressed (still selectable once shown).
  final bool secret;
  final String successKey;

  /// Adds a text label to the copy action (used for the password).
  final String? copyLabelKey;

  /// Codes and IDs read left-to-right even in Arabic.
  final bool ltr;

  @override
  State<CopyableField> createState() => _CopyableFieldState();
}

class _CopyableFieldState extends State<CopyableField> {
  late bool _hidden = widget.secret;

  @override
  Widget build(BuildContext context) {
    final shown = _hidden ? '•' * widget.value.length.clamp(6, 16) : widget.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: AppText.caption),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
          decoration: BoxDecoration(color: AppColors.goldSoft, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.gold.withValues(alpha: 0.6))),
          child: Row(
            children: [
              Expanded(
                child: Directionality(
                  textDirection: widget.ltr || widget.secret ? TextDirection.ltr : Directionality.of(context),
                  child: SelectableText(shown, style: AppText.h3.copyWith(letterSpacing: widget.secret ? 1.5 : 0), maxLines: 3),
                ),
              ),
              if (widget.secret)
                IconButton(
                  tooltip: context.t(_hidden ? 'copy.show' : 'copy.hide'),
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                  icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                  onPressed: () => setState(() => _hidden = !_hidden),
                ),
              if (widget.copyLabelKey == null) CopyIconButton(text: widget.value, successKey: widget.successKey),
            ],
          ),
        ),
        if (widget.copyLabelKey != null) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AppColors.wine, minimumSize: const Size.fromHeight(48)),
              onPressed: () => copyText(context, widget.value, successKey: widget.successKey),
              icon: const Icon(Icons.copy_rounded),
              label: Text(context.t(widget.copyLabelKey!)),
            ),
          ),
        ],
      ],
    );
  }
}
