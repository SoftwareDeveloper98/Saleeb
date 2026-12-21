import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';

/// Honest placeholder for features planned after Sprint 1 (e.g. family trip).
/// It is documented in docs/SPRINT1.md as "not implemented yet".
class ComingSoonPage extends StatelessWidget {
  const ComingSoonPage({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return SaleebPage(
      title: title,
      onBack: () => context.pop(),
      child: EmptyState(
        icon: Icons.construction_rounded,
        title: context.t('common.comingSoon.title'),
        message: context.t('common.comingSoon.message'),
      ),
    );
  }
}
