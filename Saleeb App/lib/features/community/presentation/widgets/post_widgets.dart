import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:saleeb_app/core/media/media_picker.dart';
import 'package:saleeb_app/core/media/media_ref.dart';
import 'package:saleeb_app/core/media/media_widgets.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/people/person_info.dart';
import 'package:saleeb_app/core/routing/deep_links.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/student_text_entry.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/community/domain/feed_domain.dart';
import 'package:saleeb_app/features/community/domain/interaction_core.dart' show ContentKind;
import 'package:saleeb_app/features/community/presentation/widgets/feed_video_tile.dart';
import 'package:saleeb_app/features/community/presentation/widgets/interaction_widgets.dart';



/// Localizes a report reason: a known report code (`spam`, `other`...) uses the
/// `report.*` translations, free text keeps the additive English copy in
/// English, and Arabic falls back to the original text when no key exists.
String reportReasonLabel(BuildContext context, String reason, {String reasonEn = ''}) {
  final key = 'report.$reason';
  final translated = context.t(key);
  final ar = translated == key ? reason : translated;
  return localizedText(ar, reasonEn.trim());
}

/// Shows a failure as a localized snackbar. Validation messages are
/// translation keys.
void showFailure(BuildContext context, Failure failure) {
  showAppSnack(context, AppDialogs.failureMessage(context, failure), error: true);
}

/// Copies the shareable deep link (no share plugin needed, works on web).
Future<void> copyLink(BuildContext context, String path) async {
  await Clipboard.setData(ClipboardData(text: DeepLinks.web(path)));
  if (context.mounted) showAppSnack(context, context.t('common.linkCopied'));
}

Future<String?> pickReportReason(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: AppColors.ivory,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(ctx.t('report.title'), style: AppText.h2),
          ),
          for (final r in const ['spam', 'inappropriate', 'bullying', 'other'])
            ListTile(
              leading: Icon(Icons.flag_outlined, color: AppColors.wine),
              title: Text(ctx.t('report.$r'), style: AppText.body),
              onTap: () => Navigator.of(ctx).pop(r),
            ),
        ],
      ),
    ),
  );
}

class RoleChip extends StatelessWidget {
  const RoleChip({required this.person, super.key});

  final PersonInfo person;

  @override
  Widget build(BuildContext context) {
    if (person.isStudent) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsetsDirectional.only(start: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.goldSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.gold),
      ),
      child: Text(
        context.t(person.role.labelKey),
        style: AppText.caption.copyWith(color: AppColors.wine),
      ),
    );
  }
}

class ReactionButton extends StatelessWidget {
  const ReactionButton({
    required this.myReaction,
    required this.onReact,
    this.kind = ContentKind.community,
    super.key,
  });

  final ContentKind kind;
  final String? myReaction;
  final ValueChanged<String?> onReact;

  Future<void> _pick(BuildContext context) async {
    final choice = await pickReaction(context, kind);
    if (choice != null) onReact(choice);
  }

  @override
  Widget build(BuildContext context) {
    final active = myReaction != null;
    final reactionColor = switch (myReaction) {
      'like' => AppColors.like,
      'love' => AppColors.love,
      'angry' => AppColors.angry,
      _ => AppColors.wine,
    };
    return Semantics(
      button: true,
      label: active
          ? nameOfReaction(myReaction!, arabic: context.isArabic)
          : context.t('feed.react'),
      hint: context.t('feed.reactHint'),
      child: InkWell(
        enableFeedback: false,
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          TouchFeedback.selection();
          onReact(active ? myReaction : 'like');
        },
        onLongPress: () => _pick(context),
        onHover: (hovering) {
          if (hovering) _pick(context);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: BounceOnChange(
            trigger: myReaction,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  active ? emojiOfReaction(myReaction!) : '👍',
                  style: TextStyle(
                    fontSize: 18,
                    color: active ? reactionColor : AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  active
                      ? nameOfReaction(myReaction!, arabic: context.isArabic)
                      : context.t('feed.react'),
                  style: AppText.chip.copyWith(
                    color: active ? reactionColor : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PostCard extends StatelessWidget {
  const PostCard({
    required this.post,
    required this.onReact,
    required this.onOpen,
    required this.onMenu,
    this.expanded = false,
    this.autoPlayVideo = false,
    super.key,
  });

  final FeedPost post;
  final ValueChanged<String?> onReact;
  final VoidCallback? onOpen;
  final ValueChanged<String> onMenu;
  final bool expanded;
  final bool autoPlayVideo;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final top = post.reactions.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return SaleebCard(
      onTap: onOpen,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 0),
            child: Row(
            children: [
              ProfileTap(
                userId: post.author.id,
                child: UserAvatar(name: post.author.displayName, imagePath: post.author.avatar, radius: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: ProfileTap(
                            userId: post.author.id,
                            child: Text(post.author.name, style: AppText.h3, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                        Flexible(child: RoleChip(person: post.author)),
                      ],
                    ),
                    Text(
                      '${l.relative(post.createdAt)}${post.edited ? ' · ${l.t('feed.edited')}' : ''}${post.pinned ? ' · 📌' : ''}',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: l.t('common.more'),
                onSelected: onMenu,
                itemBuilder: (_) => [
                  if (post.canEdit) PopupMenuItem(value: 'edit', child: Text(l.t('common.edit'))),
                  if (post.canDelete) PopupMenuItem(value: 'delete', child: Text(l.t('common.delete'))),
                  if (!post.canEdit) PopupMenuItem(value: 'report', child: Text(l.t('report.action'))),
                  if (!post.canEdit) PopupMenuItem(value: 'block', child: Text(l.t('block.action'))),
                ],
              ),
            ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
            child: Text(post.displayText, style: AppText.body, maxLines: expanded ? null : 6, overflow: expanded ? null : TextOverflow.ellipsis),
          ),
          // Media runs edge to edge inside the card.
          if (post.media.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final (i, m) in post.media.indexed) ...[
              if (i > 0) const SizedBox(height: 2),
              if (autoPlayVideo && MediaRef.isVideo(m))
                FeedVideoTile(
                  key: ValueKey('${post.id}/video/$i'),
                  postId: post.id,
                  media: m,
                  gallery: post.media,
                  index: i,
                  radius: 0,
                )
              else
                MediaTile(media: m, gallery: post.media, index: i, radius: 0, height: 230),
            ],
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
          Row(
            children: [
              for (final e in top.take(3)) Text(emojiOfReaction(e.key), style: const TextStyle(fontSize: 14)),
              if (post.totalReactions > 0) ...[
                const SizedBox(width: 4),
                Text(l.number(post.totalReactions), style: AppText.caption),
              ],
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${l.number(post.commentCount)} ${l.t('feed.comments')}',
                  style: AppText.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          const Divider(height: 14),
          // Wraps to a second line on compact phones / large text instead of
          // squeezing the four actions into one overflowing row.
          Wrap(
            alignment: WrapAlignment.spaceAround,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 2,
            children: [
              StudentInteractionGate(
                kind: ContentKind.community,
                action: 'react',
                child: ReactionButton(myReaction: post.myReaction, onReact: onReact),
              ),
              StudentInteractionGate(
                kind: ContentKind.community,
                action: 'comment',
                child: TextButton.icon(
                  onPressed: onOpen,
                  icon: Icon(Icons.mode_comment_outlined, size: 18, color: AppColors.textMuted),
                  label: Text(l.t('feed.comment'), style: AppText.chip.copyWith(color: AppColors.textMuted)),
                ),
              ),
              StudentInteractionGate(
                kind: ContentKind.community,
                action: 'share',
                child: TextButton.icon(
                  onPressed: () => onMenu('share'),
                  icon: Icon(Icons.share_outlined, size: 18, color: AppColors.textMuted),
                  label: Text(l.t('common.share'), style: AppText.chip.copyWith(color: AppColors.textMuted)),
                ),
              ),
              StudentInteractionGate(
                kind: ContentKind.community,
                action: 'save',
                child: IconButton(
                  tooltip: l.t('common.save'),
                  onPressed: () => onMenu('save'),
                  icon: Icon(Icons.bookmark_border, size: 20, color: AppColors.textMuted),
                ),
              ),
            ],
          ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Composer: a text field, an optional mock photo and a send button.
class PostComposer extends StatefulWidget {
  const PostComposer({required this.onSubmit, super.key});

  final Future<bool> Function(String text, List<String> media) onSubmit;

  @override
  State<PostComposer> createState() => _PostComposerState();
}

class _PostComposerState extends State<PostComposer> {
  final _text = TextEditingController();
  String? _photo;
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    final text = _text.text;
    final ok = await widget.onSubmit(text, [?_photo]);
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (ok) {
        _text.clear();
        _photo = null;
        TouchFeedback.alert();
        showAppSnack(context, context.t('comm.postShared'));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SaleebCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          TextField(
            controller: _text,
            minLines: 1,
            maxLines: 4,
            maxLength: 1000,
            enableInteractiveSelection: studentTextSelectionEnabled(context),
            contextMenuBuilder: studentPasteRestrictedContextMenu(context),
            decoration: InputDecoration(
              hintText: context.t('feed.composeHint'),
              helperText: context.me.isStudent ? context.t('input.typeYourself') : null,
              border: InputBorder.none,
              counterText: '',
            ),
          ),
          if (_photo != null)
            Stack(
              children: [
                MediaTile(media: _photo!, height: 120, radius: 14),
                PositionedDirectional(
                  top: 4,
                  end: 4,
                  child: IconButton.filled(
                    onPressed: () => setState(() => _photo = null),
                    icon: const Icon(Icons.close, size: 16),
                  ),
                ),
              ],
            ),
          Row(
            children: [
              IconButton(
                tooltip: context.t('media.addPhoto'),
                onPressed: _sending
                    ? null
                    : () async {
                        final p = await pickMedia(context, videos: true);
                        if (p != null) setState(() => _photo = p);
                      },
                icon: Icon(Icons.photo_outlined, color: AppColors.wine),
              ),
              const Spacer(),
              PrimaryButton(
                label: context.t('feed.publish'),
                onPressed: _sending ? null : _send,
                loading: _sending,
                dense: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
