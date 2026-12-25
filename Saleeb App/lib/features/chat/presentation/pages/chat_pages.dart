import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/core/media/media_picker.dart';
import 'package:saleeb_app/core/media/media_widgets.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/auth/rbac.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/people/person_info.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/student_text_entry.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/chat/domain/chat_domain.dart';
import 'package:saleeb_app/features/chat/presentation/cubit/chat_cubits.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart';
import 'package:saleeb_app/core/widgets/saleeb_refresh.dart';

class ConversationsPage extends StatefulWidget {
  const ConversationsPage({super.key});

  @override
  State<ConversationsPage> createState() => _ConversationsPageState();
}

class _ConversationsPageState extends State<ConversationsPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    return SaleebPage(
      title: context.t('chat.title'),
      onBack: context.backOrHome,
      trailing: IconButton(
        tooltip: context.t('chat.new'),
        onPressed: () => context.push(AppRoutes.chatNew),
        icon: Icon(Icons.edit_square, color: AppColors.gold),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: context.t('chat.search'),
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
              ),
            ),
          ),
          if (me.isStudent)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Icon(Icons.shield_outlined, size: 16, color: AppColors.textMuted),
                  const SizedBox(width: 6),
                  Expanded(child: Text(context.t('chat.safetyNote'), style: AppText.caption)),
                ],
              ),
            ),
          Expanded(
            child: AsyncView<ConversationsCubit, List<ChatConversation>>(
              isEmpty: (d) => d.isEmpty,
              emptyTitle: context.t('chat.empty'),
              emptyIcon: Icons.chat_bubble_outline,
              builder: (context, all, busy) {
                final list = _query.isEmpty
                    ? all
                    : all.where((c) => c.title.contains(_query) || c.titleEn.contains(_query) || (c.lastMessage ?? '').contains(_query)).toList();
                if (list.isEmpty) {
                  return Center(child: Text(context.t('state.empty'), style: AppText.bodyMuted));
                }
                return SaleebRefresh(
                  onRefresh: () => context.read<ConversationsCubit>().load(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final c = list[i];
                      return FadeSlideIn(
                        index: i,
                        child: SaleebCard(
                          padding: const EdgeInsets.all(10),
                          onTap: () async {
                            await context.push(AppRoutes.chatRoom(c.id));
                            if (context.mounted) context.read<ConversationsCubit>().load();
                          },
                          child: Row(
                            children: [
                              c.isGroup
                                  ? CircleAvatar(
                                      radius: 24,
                                      backgroundColor: AppColors.goldSoft,
                                      child: Icon(Icons.groups_rounded, color: AppColors.wine),
                                    )
                                  : UserAvatar(name: c.title, imagePath: c.other?.avatar, radius: 24),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(c.displayTitle, style: AppText.h3, overflow: TextOverflow.ellipsis),
                                    Text(
                                      c.lastMessage ?? context.t('chat.noMessages'),
                                      style: AppText.bodyMuted,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  if (c.lastAt != null) Text(context.l10n.relative(c.lastAt!), style: AppText.caption),
                                  if (c.unread > 0)
                                    PopIn(
                                      child: Container(
                                        margin: const EdgeInsets.only(top: 4),
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.wine,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          context.l10n.number(c.unread),
                                          style: AppText.caption.copyWith(color: AppColors.white),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class NewChatPage extends StatefulWidget {
  const NewChatPage({super.key});

  @override
  State<NewChatPage> createState() => _NewChatPageState();
}

class _NewChatPageState extends State<NewChatPage> {
  final Set<String> _selected = {};
  final _title = TextEditingController();
  bool _groupMode = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = context.me;
    final canGroup = Rbac.has(me, Permission.createGroupChat);
    return SaleebPage(
      title: context.t('chat.new'),
      onBack: context.backOrHome,
      child: Column(
        children: [
          if (canGroup)
            SwitchListTile(
              title: Text(context.t('chat.newGroup'), style: AppText.body),
              value: _groupMode,
              onChanged: (v) => setState(() {
                _groupMode = v;
                _selected.clear();
              }),
            ),
          if (_groupMode)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _title,
                decoration: InputDecoration(labelText: context.t('chat.groupName')),
              ),
            ),
          Expanded(
            child: AsyncView<ContactsCubit, List<PersonInfo>>(
              isEmpty: (d) => d.isEmpty,
              emptyTitle: context.t('chat.noContacts'),
              builder: (context, people, _) => ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: people.length,
                itemBuilder: (context, i) {
                  final p = people[i];
                  if (p.id == me.id) return const SizedBox.shrink();
                  final selected = _selected.contains(p.id);
                  return ListTile(
                    leading: ProfileTap(userId: p.id, child: UserAvatar(name: p.displayName, imagePath: p.avatar, radius: 20)),
                    title: Text(p.name, style: AppText.body),
                    subtitle: Text(context.t(p.role.labelKey), style: AppText.caption),
                    trailing: _groupMode ? Checkbox(value: selected, onChanged: (_) => _toggle(p.id)) : null,
                    onTap: () async {
                      if (_groupMode) return _toggle(p.id);
                      final r = await context.read<ContactsCubit>().startPrivate(p.id);
                      if (!context.mounted) return;
                      r.fold(
                        onFailure: (f) => showFailure(context, f),
                        onSuccess: (id) => context.pushReplacement(AppRoutes.chatRoom(id)),
                      );
                    },
                  );
                },
              ),
            ),
          ),
          if (_groupMode)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: PrimaryButton(
                  label: context.t('chat.createGroup'),
                  onPressed: () async {
                    final r = await context.read<ContactsCubit>().createGroup(_title.text, _selected.toList());
                    if (!context.mounted) return;
                    r.fold(
                      onFailure: (f) => showFailure(context, f),
                      onSuccess: (id) => context.pushReplacement(AppRoutes.chatRoom(id)),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _toggle(String id) => setState(() => _selected.contains(id) ? _selected.remove(id) : _selected.add(id));
}

class ChatRoomPage extends StatefulWidget {
  const ChatRoomPage({super.key});

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final _text = TextEditingController();
  String? _photo;
  String _filter = '';
  bool _searching = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final f = await context.read<ChatRoomCubit>().send(_text.text, media: _photo);
    if (!mounted) return;
    if (f != null) {
      showFailure(context, f);
    } else {
      _text.clear();
      setState(() => _photo = null);
    }
  }

  Future<void> _confirmSafetyAction(PersonInfo person, {required bool currentlyBlocked}) async {
    final actionKey = currentlyBlocked ? 'block.unblock' : 'block.action';
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.t(actionKey)),
        content: Text(context.t(currentlyBlocked ? 'block.unblockConfirm' : 'block.confirm', {'name': person.displayName})),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(context.t('common.cancel'))),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(context.t(actionKey))),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final chat = context.read<ChatRoomCubit>();
    final failure = currentlyBlocked
        ? await chat.unblockUser(person.id)
        : await chat.blockUser(person.id);
    if (!mounted) return;
    if (failure != null) {
      showFailure(context, failure);
    } else {
      showAppSnack(context, context.t(currentlyBlocked ? 'block.removed' : 'block.done'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeRoom = context.select<ChatRoomCubit, ChatRoom?>((c) => c.state.data);
    final title = activeRoom?.conversation.displayTitle ?? '';
    return SaleebPage(
      title: title.isEmpty ? context.t('chat.title') : title,
      onBack: context.backOrHome,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: () => setState(() {
              _searching = !_searching;
              _filter = '';
            }),
            icon: Icon(Icons.search, color: AppColors.gold),
          ),
          if (activeRoom != null && !activeRoom.conversation.isGroup && activeRoom.conversation.other != null)
            PopupMenuButton<String>(
              tooltip: context.t('chat.safetyActions'),
              onSelected: (action) => _confirmSafetyAction(
                activeRoom.conversation.other!,
                currentlyBlocked: action == 'unblock',
              ),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: activeRoom.otherBlockedByMe ? 'unblock' : 'block',
                  child: Text(context.t(activeRoom.otherBlockedByMe ? 'block.unblock' : 'block.action')),
                ),
              ],
              icon: Icon(Icons.more_vert, color: AppColors.gold),
            ),
        ],
      ),
      child: Column(
        children: [
          if (_searching)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _filter = v.trim()),
                decoration: InputDecoration(hintText: context.t('chat.searchInChat'), prefixIcon: const Icon(Icons.search)),
              ),
            ),
          Expanded(
            child: AsyncView<ChatRoomCubit, ChatRoom>(
              builder: (context, room, busy) {
                final msgs = _filter.isEmpty ? room.messages : room.messages.where((m) => m.text.contains(_filter) || m.textEn.contains(_filter)).toList();
                if (msgs.isEmpty) {
                  return Center(child: Text(context.t('chat.noMessages'), style: AppText.bodyMuted));
                }
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  itemCount: msgs.length,
                  itemBuilder: (context, i) {
                    final m = msgs[msgs.length - 1 - i];
                    return _Bubble(message: m, showName: room.conversation.isGroup && !m.mine);
                  },
                );
              },
            ),
          ),
          if (_photo != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Stack(
                  children: [
                    MediaTile(media: _photo!, height: 70, width: 70, radius: 12),
                    PositionedDirectional(
                      top: 0,
                      end: 0,
                      child: GestureDetector(
                        onTap: () => setState(() => _photo = null),
                        child: CircleAvatar(radius: 10, backgroundColor: AppColors.wine, child: Icon(Icons.close, size: 12, color: AppColors.white)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: context.t('media.addPhoto'),
                    icon: Icon(Icons.photo_outlined, color: AppColors.wine),
                    onPressed: () async {
                      final p = await pickMedia(context, videos: true);
                      if (p != null) setState(() => _photo = p);
                    },
                  ),
                  Expanded(
                    child: TextField(
                      controller: _text,
                      maxLength: 500,
                      onSubmitted: (_) => _send(),
                      enableInteractiveSelection: studentTextSelectionEnabled(context),
                      contextMenuBuilder: studentPasteRestrictedContextMenu(context),
                      decoration: InputDecoration(
                        hintText: context.t('chat.typeMessage'),
                        helperText: context.me.isStudent ? context.t('input.typeYourself') : null,
                        counterText: '',
                        filled: true,
                        fillColor: AppColors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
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
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.showName});

  final ChatMessage message;
  final bool showName;

  Future<void> _reportMessage(BuildContext context) async {
    final chat = context.read<ChatRoomCubit>();
    final familyId = chat.viewer.familyId;
    if (familyId == null) return;
    final reason = await pickReportReason(context);
    if (reason == null || !context.mounted) return;
    final failure = await chat.reportMessage(familyId, message.id, reason);
    if (!context.mounted) return;
    if (failure != null) {
      showFailure(context, failure);
    } else {
      showAppSnack(context, context.t('report.sent'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final mine = message.mine;
    final emojis = message.reactions.values.join();
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: GestureDetector(
        onLongPress: () async {
          final e = await showDialog<String>(
            context: context,
            builder: (ctx) => SimpleDialog(
                children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final e in const ['👍', '❤️', '🙏', '😂', '👏'])
                      IconButton(onPressed: () => Navigator.of(ctx).pop(e), icon: Text(e, style: const TextStyle(fontSize: 26))),
                  ],
                ),
                if (!mine && context.read<ChatRoomCubit>().viewer.familyId != null)
                  SimpleDialogOption(
                    onPressed: () => Navigator.of(ctx).pop('report_message'),
                    child: Row(
                      children: [
                        const Icon(Icons.flag_outlined),
                        const SizedBox(width: 10),
                        Text(context.t('report.action')),
                      ],
                    ),
                  ),
              ],
            ),
          );
          if (e == 'report_message' && context.mounted) {
            await _reportMessage(context);
          } else if (e != null && context.mounted) {
            await context.read<ChatRoomCubit>().react(message.id, e);
          }
        },
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.75),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: mine ? AppColors.wine : AppColors.white,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(mine ? 18 : 4),
                bottomRight: Radius.circular(mine ? 4 : 18),
              ),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showName)
                  ProfileTap(
                    userId: message.sender.id,
                    child: Text(message.sender.displayName, style: AppText.caption.copyWith(color: AppColors.gold)),
                  ),
                if (message.media != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: MediaTile(media: message.media!, height: 140, width: 200, radius: 12),
                  ),
                if (message.text.isNotEmpty)
                  Text(message.displayText, style: AppText.body.copyWith(color: mine ? AppColors.white : AppColors.textDark)),
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.time(message.createdAt),
                      style: AppText.caption.copyWith(color: mine ? AppColors.goldLight : AppColors.textMuted),
                    ),
                    if (mine) ...[
                      const SizedBox(width: 4),
                      Icon(message.seen ? Icons.done_all : Icons.done, size: 14, color: message.seen ? AppColors.gold : AppColors.goldLight),
                    ],
                    if (emojis.isNotEmpty) ...[const SizedBox(width: 6), Text(emojis)],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
