import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/saleeb_refresh.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/features/attendance/presentation/cubit/sessions_cubit.dart';
import 'package:saleeb_app/features/attendance/presentation/widgets/session_card.dart';

/// Servant tab: pick (or open) an attendance session.
class SessionsPage extends StatelessWidget {
  const SessionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SaleebPage(
      title: context.t('attendance.sessions.title'),
      subtitle: context.t('attendance.sessions.subtitle'),
      child: BlocBuilder<SessionsCubit, SessionsState>(
        builder: (context, state) {
          switch (state.status) {
            case LoadStatus.loading:
              return const SkeletonList(count: 4, itemHeight: 130);
            case LoadStatus.failure:
              return ErrorState(
                onRetry: () => context.read<SessionsCubit>().load(),
              );
            case LoadStatus.success:
              if (state.sessions.isEmpty) {
                return EmptyState(
                  icon: Icons.event_busy_outlined,
                  title: context.t('attendance.sessions.emptyTitle'),
                  message: context.t('attendance.sessions.emptyMsg'),
                );
              }
              final gutter = MediaQuery.sizeOf(context).width >= 1000 ? 24.0 : 16.0;
              return ReadableWidth(
                maxWidth: 820,
                child: SaleebRefresh(
                onRefresh: () => context.read<SessionsCubit>().load(),
                child: ListView.separated(
                  padding: EdgeInsets.fromLTRB(gutter, 4, gutter, 24),
                  itemCount: state.sessions.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final s = state.sessions[i];
                    return SessionCard(
                      session: s,
                      onTap: () async {
                        await context.push(AppRoutes.sessionDetail(s.id));
                        if (context.mounted) {
                          context.read<SessionsCubit>().load();
                        }
                      },
                    );
                  },
                ),
              ),
              );
          }
        },
      ),
    );
  }
}
