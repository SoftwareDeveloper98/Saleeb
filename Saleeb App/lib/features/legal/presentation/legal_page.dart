import 'package:flutter/material.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/legal/domain/entities/legal_document.dart';

/// Opens one of the published legal documents inside the app.
Future<void> openLegalPage(BuildContext context, String documentKey) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => LegalPage(documentKey: documentKey)),
  );
}

/// Bilingual in-app reader for Privacy Policy, Terms of Use and Community Standards.
///
/// The same documents are published as public web pages by the API
/// (`/privacy`, `/terms`, `/community-standards`) for store listings.
class LegalPage extends StatelessWidget {
  const LegalPage({required this.documentKey, super.key});

  final String documentKey;

  static String _prefix(String key) => switch (key) {
        LegalDocument.privacyKey => 'legal.privacy',
        LegalDocument.termsKey => 'legal.terms',
        LegalDocument.communityStandardsKey => 'legal.community',
        _ => 'legal.privacy',
      };

  @override
  Widget build(BuildContext context) {
    final prefix = _prefix(documentKey);
    return SaleebPage(
      title: context.t('$prefix.title'),
      onBack: () => Navigator.of(context).maybePop(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.t('$prefix.title'), style: AppText.h1),
                const SizedBox(height: 6),
                Text(
                  context.t('legal.versionLabel', {'version': LegalDocument.currentVersion}),
                  style: AppText.caption.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: 16),
                SelectableText(context.t('$prefix.body'), style: AppText.body),
                const SizedBox(height: 16),
                Text(context.t('legal.contact'), style: AppText.bodyMuted),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(context.t('legal.publicNotice'), style: AppText.caption),
        ],
      ),
    );
  }
}
