import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/community/domain/feed_domain.dart';
import 'package:saleeb_app/features/community/presentation/cubit/feed_cubits.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart';

/// Moderation queue (permission `moderateContent`).
class ModerationPage extends StatelessWidget {
  const ModerationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SaleebPage(
      title: context.t('mod.title'),
      onBack: context.backOrHome,
      child: AsyncView<ReportsCubit, List<ContentReport>>(
        isEmpty: (d) => d.isEmpty,
        emptyTitle: context.t('mod.empty'),
        emptyIcon: Icons.verified_user_outlined,
        builder: (context, reports, busy) => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: reports.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final r = reports[i];
            return SaleebCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${reportReasonLabel(context, r.reason, reasonEn: r.reasonEn)} · ${r.reporter.displayName}',
                    style: AppText.h3,
                  ),
                  const SizedBox(height: 4),
                  Text(r.excerpt, style: AppText.body, maxLines: 4, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 8),
                  if (r.resolved)
                    Text(context.t('mod.resolved'), style: AppText.caption.copyWith(color: AppColors.success))
                  else
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: () async {
                            final f = await context.read<ReportsCubit>().resolve(r.id, remove: true);
                            if (f != null && context.mounted) showFailure(context, f);
                          },
                          child: Text(context.t('mod.remove')),
                        ),
                        OutlinedButton(
                          onPressed: () async {
                            final f = await context.read<ReportsCubit>().resolve(r.id, remove: false);
                            if (f != null && context.mounted) showFailure(context, f);
                          },
                          child: Text(context.t('mod.keep')),
                        ),
                        if (r.targetType == 'post')
                          TextButton(
                            onPressed: () => context.push(AppRoutes.post(r.targetId)),
                            child: Text(context.t('common.open')),
                          ),
                      ],
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
