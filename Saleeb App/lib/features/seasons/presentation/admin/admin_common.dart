import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/seasons/domain/season_content.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';

String seasonName(BuildContext context, SeasonDefinition s) => pick(s.nameAr, s.nameEn, arabic: context.isArabic);

String fmtDay(DateTime d) => fmtDate(d);

/// Shows a failure (if any) and returns whether the write succeeded.
bool reportFailure(BuildContext context, Failure? f) {
  if (f == null) return true;
  showFailure(context, f);
  return false;
}

Future<DateTime?> pickDay(BuildContext context, {DateTime? initial}) {
  final now = DateTime.now();
  return showDatePicker(
    context: context,
    initialDate: initial ?? now,
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
  );
}

Future<bool> confirmDialog(BuildContext context, String question, {String? action}) => AppDialogs.confirm(context, destructive: true, message: question, confirmLabel: action ?? context.t('common.delete'));

class AdminSection extends StatelessWidget {
  const AdminSection(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
    child: Text(title, style: AppText.h3.copyWith(color: AppColors.wine)),
  );
}

/// A text field that edits a string and reports each change.
class AdminField extends StatelessWidget {
  const AdminField({required this.label, required this.value, required this.onChanged, this.maxLines = 1, this.keyboard, super.key});

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final int maxLines;
  final TextInputType? keyboard;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextFormField(
      initialValue: value,
      maxLines: maxLines,
      keyboardType: keyboard,
      onChanged: onChanged,
      decoration: InputDecoration(labelText: label, filled: true, fillColor: AppColors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
    ),
  );
}
