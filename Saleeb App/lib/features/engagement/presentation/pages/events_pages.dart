import 'package:flutter/material.dart';
import 'package:saleeb_app/core/widgets/directional_icon.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart';
import 'package:saleeb_app/features/engagement/domain/engagement_domain.dart';
import 'package:saleeb_app/features/engagement/presentation/engagement_cubits.dart';
import 'package:saleeb_app/core/widgets/saleeb_refresh.dart';

IconData eventIcon(String type) => switch (type) {
  'trip' => Icons.directions_bus_outlined,
  'mass' => Icons.church_outlined,
  'announcement' => Icons.campaign_outlined,
  'competition' => Icons.emoji_events_outlined,
  _ => Icons.event_outlined,
};

/// Event list. With [manage] (staff route) it also offers create / edit /
/// delete, which the repository re-checks against [Rbac].
class EventsPage extends StatelessWidget {
  const EventsPage({this.manage = false, super.key});

  final bool manage;

  Future<void> _edit(BuildContext context, EventItem? e) async {
    final cubit = context.read<EventsCubit>();
    final title = TextEditingController(text: e?.title);
    final desc = TextEditingController(text: e?.description);
    final loc = TextEditingController(text: e?.location);
    final cap = TextEditingController(text: '${e?.capacity ?? 0}');
    var when = e?.startsAt ?? DateTime.now().add(const Duration(days: 7));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(ctx.t(e == null ? 'events.create' : 'events.edit')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: title, decoration: InputDecoration(labelText: ctx.t('events.fieldTitle'))),
                TextField(controller: desc, maxLines: 3, decoration: InputDecoration(labelText: ctx.t('events.fieldDescription'))),
                TextField(controller: loc, decoration: InputDecoration(labelText: ctx.t('events.fieldLocation'))),
                TextField(
                  controller: cap,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: ctx.t('events.fieldCapacity')),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text(ctx.l10n.date(when)),
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: when,
                      firstDate: DateTime.now().subtract(const Duration(days: 1)),
                      lastDate: DateTime.now().add(const Duration(days: 730)),
                    );
                    if (d != null) set(() => when = d);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('common.save'))),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final f = await sl<EngagementRepository>().saveEvent(
      actorId: context.me.id,
      id: e?.id,
      title: title.text,
      description: desc.text,
      location: loc.text,
      startsAt: when,
      capacity: int.tryParse(cap.text) ?? 0,
    );
    if (!context.mounted) return;
    final fail = f.failureOrNull;
    if (fail != null) {
      showFailure(context, fail);
    } else {
      cubit.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final canManage = manage && Rbac.has(me, Permission.manageEvents);
    return BlocProvider(
      create: (_) => EventsCubit(sl<EngagementRepository>())..load(),
      child: Builder(
        builder: (context) => SaleebPage(
          title: context.t('events.title'),
          onBack: context.backOrHome,
          trailing: canManage
              ? IconButton(
                  tooltip: context.t('events.create'),
                  onPressed: () => _edit(context, null),
                  icon: Icon(Icons.add_circle_outline, color: AppColors.gold),
                )
              : null,
          child: AsyncView<EventsCubit, List<EventItem>>(
            isEmpty: (d) => d.isEmpty,
            emptyTitle: context.t('events.empty'),
            emptyIcon: Icons.event_busy_outlined,
            builder: (context, list, _) => SaleebRefresh(
              onRefresh: () => context.read<EventsCubit>().load(),
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final e = list[i];
                  return FadeSlideIn(
                    index: i,
                    child: SaleebCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      onTap: () => context.push(AppRoutes.event(e.id)),
                      child: Row(
                        children: [
                          Icon(eventIcon(e.type), color: AppColors.wine, size: 30),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e.displayTitle, style: AppText.h3),
                                Text(context.l10n.dayMonth(e.startsAt), style: AppText.caption),
                                if (e.isGoing(me.id))
                                  Text(context.t('events.going'), style: AppText.caption.copyWith(color: AppColors.success)),
                              ],
                            ),
                          ),
                          if (canManage) ...[
                            IconButton(
                              tooltip: context.t('common.edit'),
                              onPressed: () => _edit(context, e),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: context.t('common.delete'),
                              onPressed: () async {
                                final f = await context.read<EventsCubit>().delete(me.id, e.id);
                                if (f != null && context.mounted) showFailure(context, f);
                              },
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ] else
                            const DirectionalIcon(Icons.chevron_right),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class EventDetailPage extends StatelessWidget {
  const EventDetailPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return BlocProvider(
      create: (_) => EventCubit(sl<EngagementRepository>(), me.id, id)..load(),
      child: SaleebPage(
        title: context.t('events.title'),
        onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.events),
        trailing: IconButton(
          tooltip: context.t('common.shareLink'),
          onPressed: () => copyLink(context, AppRoutes.event(id)),
          icon: Icon(Icons.link, color: AppColors.gold),
        ),
        child: AsyncView<EventCubit, EventItem>(
          builder: (context, e, busy) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SaleebCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(eventIcon(e.type), color: AppColors.wine),
                        const SizedBox(width: 8),
                        Expanded(child: Text(e.displayTitle, style: AppText.h2)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _Row(Icons.schedule, '${context.l10n.date(e.startsAt)}${e.allDay ? '' : ' · ${context.l10n.time(e.startsAt)}'}'),
                    if (e.displayLocation.isNotEmpty) _Row(Icons.place_outlined, e.displayLocation),
                    if (e.capacity > 0)
                      _Row(
                        Icons.groups_outlined,
                        context.t('events.seats', {
                          'n': context.l10n.number(e.attendeeIds.length),
                          'total': context.l10n.number(e.capacity),
                        }),
                      ),
                    const Divider(height: 24),
                    Text(e.displayDescription, style: AppText.body),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (me.isStudent)
                PrimaryButton(
                  loading: busy,
                  icon: e.isGoing(me.id) ? Icons.check_circle_outline : Icons.how_to_reg_outlined,
                  label: context.t(e.isGoing(me.id) ? 'events.cancelRsvp' : (e.isFull ? 'events.full' : 'events.rsvp')),
                  onPressed: (e.isFull && !e.isGoing(me.id))
                      ? null
                        : () async {
                          final wasGoing = e.isGoing(me.id);
                          final f = await context.read<EventCubit>().toggle();
                          if (!context.mounted) return;
                          if (f != null) {
                            showFailure(context, f);
                          } else {
                            TouchFeedback.alert();
                            showAppSnack(
                              context,
                              context.t(
                                wasGoing
                                    ? 'events.rsvpCancelled'
                                    : 'events.rsvpSuccess',
                              ),
                            );
                          }
                        },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(children: [Icon(icon, size: 18, color: AppColors.textMuted), const SizedBox(width: 8), Expanded(child: Text(text, style: AppText.body))]),
  );
}
