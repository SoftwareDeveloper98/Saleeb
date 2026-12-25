import 'package:saleeb_app/core/widgets/windowed_list_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/routing/deep_links.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/utils/arabic.dart';
import 'package:saleeb_app/core/widgets/pill_tabs.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/features/notifications/domain/entities/app_notification.dart';
import 'package:saleeb_app/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:saleeb_app/features/notifications/presentation/notification_presentation.dart';
import 'package:saleeb_app/features/notifications/presentation/widgets/notification_tile.dart';
import 'package:saleeb_app/core/widgets/saleeb_refresh.dart';

/// Used by both roles. [asTab] hides the back button (servant bottom tab).
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({
    this.asTab = false,
    required this.isStudent,
    super.key,
  });

  final bool asTab;
  final bool isStudent;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<NotificationsBloc>();
    return BlocBuilder<NotificationsBloc, NotificationsState>(
      builder: (context, state) {
        return SaleebPage(
          title: context.t('notif.title'),
          subtitle: context.t('notif.subtitle'),
          onBack: asTab ? null : () => context.pop(),
          trailing: state.unreadCount == 0
              ? null
              : IconButton.filled(
                  tooltip: context.t('notif.readAll'),
                  style: IconButton.styleFrom(backgroundColor: AppColors.ivory),
                  onPressed: () => bloc.add(const AllNotificationsMarkedRead()),
                  icon: Icon(
                    Icons.done_all_rounded,
                    color: AppColors.wine,
                  ),
                ),
          child: Column(
            children: [
              PillTabs(
                labels: [for (final f in NotificationFilter.values) f.label],
                selected: state.filter.index,
                onChanged: (i) => bloc.add(
                  NotificationsFilterChanged(NotificationFilter.values[i]),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(child: _body(context, state, bloc)),
            ],
          ),
        );
      },
    );
  }

  Widget _body(
    BuildContext context,
    NotificationsState state,
    NotificationsBloc bloc,
  ) {
    switch (state.status) {
      case NotificationsStatus.initial:
      case NotificationsStatus.loading:
        return const SkeletonList();
      case NotificationsStatus.failure:
        return ErrorState(
          onRetry: () => bloc.add(const NotificationsRefreshed()),
        );
      case NotificationsStatus.success:
        final items = state.visible;
        if (items.isEmpty) {
          return EmptyState(
            icon: Icons.notifications_none_rounded,
            title: context.t('notif.emptyTitle'),
            message: context.t('notif.emptyMsg'),
          );
        }
        return SaleebRefresh(
          onRefresh: () async => bloc.add(const NotificationsRefreshed()),
          child: WindowedListView<AppNotification>(
            pageSize: 25,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            separatorHeight: 10,
            items: items,
            itemBuilder: (_, n, i) {
              return NotificationTile(
                notification: n,
                onTap: () {
                  bloc.add(NotificationOpened(n.id));
                  final target = n.link == null ? null : DeepLinks.toPath(n.link!) ?? n.link;
                  if (target != null && target.startsWith('/')) {
                    // The route guard re-checks the role before opening it.
                    context.push(target);
                    return;
                  }
                  context.push(
                    isStudent
                        ? AppRoutes.notificationDetail
                        : AppRoutes.servantNotificationDetail,
                    extra: n,
                  );
                },
              );
            },
          ),
        );
    }
  }
}

class NotificationDetailPage extends StatelessWidget {
  const NotificationDetailPage({required this.notification, super.key});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final n = notification;
    return SaleebPage(
      title: n.category.label,
      onBack: () => context.pop(),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.goldGradient,
                border: Border.all(color: AppColors.gold, width: 2),
              ),
              child: Icon(n.category.icon, size: 46, color: n.category.tint),
            ),
          ),
          const SizedBox(height: 18),
          Text(n.displayTitle, style: AppText.h1, textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Text(
            n.displayBody,
            style: AppText.body.copyWith(fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              '${n.createdAt.arabicDayMonth} • ${n.createdAt.arabicTime}',
              style: AppText.caption,
            ),
          ),
        ],
      ),
    );
  }
}
