import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/features/community/domain/interaction_repository.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/async/paged_async_cubit.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/layout/responsive.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/saleeb_refresh.dart';
import 'package:saleeb_app/features/community/domain/feed_domain.dart';
import 'package:saleeb_app/features/community/domain/interaction_core.dart' show ContentKind;
import 'package:saleeb_app/features/community/presentation/widgets/interaction_widgets.dart';
import 'package:saleeb_app/features/community/presentation/cubit/feed_cubits.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart';

/// Facebook-like community feed.
class FeedPage extends StatelessWidget {
  const FeedPage({super.key});

  Future<void> _menu(BuildContext context, FeedPost post, String action) async {
    final cubit = context.read<FeedCubit>();
    switch (action) {
      case 'share':
        final result = await sl<InteractionRepository>().registerShare(context.me, ContentKind.community, post.id);
        if (!context.mounted) return;
        final failure = result.failureOrNull;
        if (failure != null) {
          showFailure(context, failure);
        } else {
          await copyLink(context, AppRoutes.post(post.id));
        }
      case 'save':
        final r = await sl<InteractionRepository>().toggleSave(context.me, ContentKind.community, post.id);
        if (!context.mounted) return;
        final f = r.failureOrNull;
        if (f != null) {
          showFailure(context, f);
        } else {
          if (r.valueOrNull == true) TouchFeedback.alert();
          showAppSnack(context, context.t(r.valueOrNull == true ? 'comm.savedNow' : 'comm.unsavedNow'));
        }
      case 'edit':
        final text = await editTextDialog(context, post.text, student: context.me.isStudent);
        if (text == null || !context.mounted) return;
        final f = await cubit.edit(post.id, text);
        if (f != null && context.mounted) showFailure(context, f);
      case 'delete':
        final ok = await confirmDialog(context, context.t('feed.deleteConfirm'));
        if (!ok || !context.mounted) return;
        final f = await cubit.delete(post.id);
        if (f != null && context.mounted) showFailure(context, f);
      case 'report':
        final reason = await pickReportReason(context);
        if (reason == null || !context.mounted) return;
        final f = await cubit.report(post.id, reason);
        if (!context.mounted) return;
        if (f != null) {
          showFailure(context, f);
        } else {
          showAppSnack(context, context.t('report.sent'));
        }
      case 'block':
        final ok = await confirmDialog(context, context.t('block.confirm', {'name': post.author.displayName}));
        if (!ok || !context.mounted) return;
        final f = await cubit.block(post.author.id);
        if (f != null && context.mounted) showFailure(context, f);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return SaleebPage(
      title: context.t('feed.title'),
      onBack: context.backOrHome,
      trailing: Rbac.has(me, Permission.moderateContent)
          ? IconButton(
              tooltip: context.t('mod.title'),
              onPressed: () => context.push(AppRoutes.moderation),
              icon: Icon(Icons.shield_outlined, color: AppColors.gold),
            )
          : null,
      child: BlocBuilder<FeedCubit, AsyncState<List<FeedPost>>>(
        builder: (context, state) {
          return AsyncView<FeedCubit, List<FeedPost>>(
            isEmpty: (d) => d.isEmpty,
            emptyTitle: context.t('feed.empty'),
            emptyIcon: Icons.forum_outlined,
            builder: (context, posts, busy) => SaleebRefresh(
              onRefresh: () => context.read<FeedCubit>().load(),
              child: LoadMoreOnScroll<FeedCubit, FeedPost>(child: ListView.separated(
                padding: EdgeInsets.fromLTRB(context.pageGutter(), 4, context.pageGutter(), 24),
                itemCount: posts.length + 2,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  if (i == 0) {
                    return ReadableWidth(
                      maxWidth: 760,
                      child: Column(
                          children: [
                            if (busy) const LinearProgressIndicator(minHeight: 2),
                            PublishGate(
                              kind: ContentKind.community,
                              child: PostComposer(
                                onSubmit: (text, media) async {
                                  final f = await context.read<FeedCubit>().create(text, media);
                                  if (f != null && context.mounted) showFailure(context, f);
                                  return f == null;
                                },
                              ),
                            ),
                          ],
                        ),
                    );
                  }
                  if (i == posts.length + 1) return const PagedFooter<FeedCubit, FeedPost>();
                  final post = posts[i - 1];
                  return ReadableWidth(
                    maxWidth: 760,
                    child: FadeSlideIn(
                        key: ValueKey('in-${post.id}'),
                        index: i - 1,
                        child: PostCard(
                        key: ValueKey(post.id),
                        post: post,
                        autoPlayVideo: true,
                        onReact: (r) async {
                          final f = await context.read<FeedCubit>().react(post.id, r);
                          if (f != null && context.mounted) showFailure(context, f);
                        },
                        onOpen: () => context.push(AppRoutes.post(post.id)),
                        onMenu: (a) => _menu(context, post, a),
                      ),
                      ),
                  );
                },
              )),
            ),
          );
        },
      ),
    );
  }
}

Future<bool> confirmDialog(BuildContext context, String message) => AppDialogs.confirm(context, message: message);

Future<String?> editTextDialog(BuildContext context, String initial, {bool student = false}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: TextField(
        controller: controller,
        maxLines: 5,
        minLines: 1,
        maxLength: 1000,
        enableInteractiveSelection: !student,
        contextMenuBuilder: student ? (_, _) => const SizedBox.shrink() : null,
        decoration: InputDecoration(helperText: student ? ctx.t('input.typeYourself') : null),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(ctx.t('common.cancel'))),
        TextButton(onPressed: () => Navigator.of(ctx).pop(controller.text), child: Text(ctx.t('common.save'))),
      ],
    ),
  );
}
