import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/copy_widgets.dart';
import 'package:saleeb_app/features/accounts/domain/account_models.dart';

/// Success state after creating an account. A generated initial password is
/// shown here once, in a selectable field with a Copy button. When the dialog
/// closes the plaintext is discarded and cannot be shown again: a lost password
/// goes through the reset workflow.
Future<void> showAccountCreated(BuildContext context, CreatedAccount created) async {
  try {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AccountCreatedDialog(created: created),
    );
  } finally {
    created.discardPassword();
  }
}

class _AccountCreatedDialog extends StatelessWidget {
  const _AccountCreatedDialog({required this.created});

  final CreatedAccount created;

  @override
  Widget build(BuildContext context) {
    final isStudent = created.role.name == 'student';
    final pw = created.initialPassword;
    return PopScope(
      canPop: false,
      child: AlertDialog(
        scrollable: true,
        title: Row(children: [
          Icon(Icons.check_circle_rounded, color: Colors.green.shade700),
          const SizedBox(width: 8),
          Expanded(child: Text(context.t('acct.created'), style: AppText.h2)),
        ]),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(created.fullName, style: AppText.h3),
              Text(context.t(created.role.labelKey), style: AppText.bodyMuted),
              const SizedBox(height: 12),
              CopyableField(label: context.t(isStudent ? 'acct.studentId' : 'acct.accountId'), value: created.accountId, ltr: true),
              if (created.loginIdentifiers.length > 1) ...[
                const SizedBox(height: 10),
                Text(context.t('acct.loginWith'), style: AppText.caption),
                for (final id in created.loginIdentifiers) Padding(padding: const EdgeInsets.only(top: 2), child: Directionality(textDirection: TextDirection.ltr, child: SelectableText(id, style: AppText.body))),
              ],
              const SizedBox(height: 14),
              if (pw != null) ...[
                CopyableField(label: context.t('acct.initialPassword'), value: pw, secret: true, copyLabelKey: 'acct.copyPassword', successKey: 'acct.passwordCopied'),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppColors.wine.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(12)),
                  child: Text(context.t('acct.passwordOnce'), style: AppText.caption),
                ),
              ] else
                Text(context.t('acct.passwordSetByYou'), style: AppText.bodyMuted),
              const SizedBox(height: 10),
              Text(context.t('acct.nextSteps'), style: AppText.caption),
            ],
          ),
        ),
        actions: [FilledButton(style: FilledButton.styleFrom(backgroundColor: AppColors.wine), onPressed: () => Navigator.pop(context), child: Text(context.t('acct.done')))],
      ),
    );
  }
}
