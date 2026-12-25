import 'package:saleeb_app/core/widgets/windowed_list_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/media/media_widgets.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/community/domain/feed_domain.dart';
import 'package:saleeb_app/features/community/domain/interaction_core.dart' show ContentKind;
import 'package:saleeb_app/features/community/presentation/widgets/interaction_widgets.dart';
import 'package:saleeb_app/features/community/presentation/cubit/feed_cubits.dart';
import 'package:saleeb_app/features/community/presentation/pages/feed_page.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart';

/// One post with its comment tree (deep-linkable: `/shared/community/post/:id`).
class PostDetailPage extends StatefulWidget {
  const PostDetailPage({super.key});

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  final _text = TextEditingController();
  FeedComment? _replyTo;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final cubit = context.read<ThreadCubit>();
    final f = await cubit.comment(_text.text, parentId: _replyTo?.id);
    if (!mounted) return;
    if (f != null) {
      showFailure(context, f);
    } else {
      _text.clear();
      setState(() => _replyTo = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SaleebPage(
      title: context.t('feed.post'),
      onBack: context.backOrHome,
      child: Column(
        children: [
          Expanded(
            child: AsyncView<ThreadCubit, PostThread>(
              builder: (context, thread, busy) {
                final roots = thread.comments.where((c) => c.parentId == null).toList();
                final replies = <String, List<FeedComment>>{};
                for (final c in thread.comments) {
                  if (c.parentId != null) (replies[c.parentId!] ??= []).add(c);
                }
                return WindowedListView<FeedComment>(
                  pageSize: 20,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  items: roots,
                  empty: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(child: Text(context.t('feed.noComments'), style: AppText.bodyMuted)),
                  ),
                  header: [
                    if (busy) const LinearProgressIndicator(minHeight: 2),
                    PostCard(
                      post: thread.post,
                      expanded: true,
                      onOpen: null,
                      onReact: (r) async {
                        final f = await context.read<ThreadCubit>().react(r);
                        if (f != null && context.mounted) showFailure(context, f);
                      },
                      onMenu: (a) async {
                        if (a == 'share') {
                          await copyLink(context, AppRoutes.post(thread.post.id));
                        } else if (a == 'report') {
                          final reason = await pickReportReason(context);
                          if (reason == null || !context.mounted) return;
                          final f = await context.read<ThreadCubit>().reportPost(reason);
                          if (!context.mounted) return;
                          if (f != null) {
                            showFailure(context, f);
                          } else {
                            showAppSnack(context, context.t('report.sent'));
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  itemBuilder: (context, root, i) => Column(
                    children: [
                      FadeSlideIn(
                        index: i,
                        child: _CommentTile(
                          comment: root,
                          onReply: () => setState(() => _replyTo = root),
                        ),
                      ),
                      for (final reply in replies[root.id] ?? const <FeedComment>[])
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 36),
                          child: _CommentTile(comment: reply, onReply: null),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Column(
                children: [
                  if (_replyTo != null)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.t('feed.replyingTo', {'name': _replyTo!.author.displayName}),
                            style: AppText.caption,
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(() => _replyTo = null),
                          icon: const Icon(Icons.close, size: 16),
                        ),
                      ],
                    ),
                  if (context.me.isStudent)
                    // Students never get a text field or a keyboard here.
                    StudentCommentBar(kind: ContentKind.community, contentId: context.read<ThreadCubit>().postId, onPosted: () => context.read<ThreadCubit>().load())
                  else
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _text,
                          maxLength: 500,
                          decoration: InputDecoration(
                            hintText: context.t('feed.commentHint'),
                            counterText: '',
                            filled: true,
                            fillColor: AppColors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      IconButton.filled(
                        tooltip: context.t('common.send'),
                        style: IconButton.styleFrom(backgroundColor: AppColors.wine),
                        onPressed: _send,
                        icon: const Icon(Icons.send_rounded, size: 18),
                      ),
                    ],
                  ),
                    ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({required this.comment, required this.onReply});

  final FeedComment comment;
  final VoidCallback? onReply;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cubit = context.read<ThreadCubit>();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SaleebCard(
        radius: 18,
        padding: const EdgeInsets.all(10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProfileTap(
              userId: comment.author.id,
              child: UserAvatar(name: comment.author.displayName, imagePath: comment.author.avatar, radius: 16),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: ProfileTap(userId: comment.author.id, child: Text(comment.author.displayName, style: AppText.chip, maxLines: 1, overflow: TextOverflow.ellipsis))),
                      const SizedBox(width: 6),
                      Flexible(child: RoleChip(person: comment.author)),
                      const SizedBox(width: 6),
                      Flexible(child: Text(l.relative(comment.createdAt), style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                  Text(comment.displayText, style: AppText.body),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () => cubit.likeComment(comment.id),
                        child: Text(
                          '${comment.liked ? '❤️ ' : ''}${l.t('feed.like')}${comment.likes > 0 ? ' · ${l.number(comment.likes)}' : ''}',
                          style: AppText.caption.copyWith(color: AppColors.wine),
                        ),
                      ),
                      if (onReply != null)
                        TextButton(
                          onPressed: onReply,
                          child: Text(l.t('feed.reply'), style: AppText.caption.copyWith(color: AppColors.wine)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (a) async {
                if (a == 'delete') {
                  final ok = await confirmDialog(context, l.t('feed.deleteConfirm'));
                  if (!ok) return;
                  final f = await cubit.deleteComment(comment.id);
                  if (f != null && context.mounted) showFailure(context, f);
                } else if (a == 'report') {
                  final reason = await pickReportReason(context);
                  if (reason == null) return;
                  final f = await cubit.reportComment(comment.id, reason);
                  if (!context.mounted) return;
                  if (f != null) {
                    showFailure(context, f);
                  } else {
                    showAppSnack(context, context.t('report.sent'));
                  }
                }
              },
              itemBuilder: (_) => [
                if (comment.canDelete) PopupMenuItem(value: 'delete', child: Text(l.t('common.delete'))),
                if (comment.author.id != context.me.id)
                  PopupMenuItem(value: 'report', child: Text(l.t('report.action'))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
