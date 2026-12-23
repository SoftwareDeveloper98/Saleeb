import 'package:flutter/material.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/performance/lifecycle_timer.dart';
import 'package:saleeb_app/core/people/person_info.dart';
import 'package:saleeb_app/core/permissions/authorization_service.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/community/domain/interaction_core.dart';
import 'package:saleeb_app/features/community/domain/interaction_repository.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart' show showFailure;
import 'package:saleeb_app/features/social/domain/social_domain.dart' show SocialRepository;

/// Emoji for a reaction id. The defaults are known up front; ids a family
/// added are remembered the first time its catalog is loaded.
final Map<String, String> _emojiCache = {for (final r in defaultReactions) r.id: r.emoji};
final Map<String, ReactionDef> _reactionCache = {for (final r in defaultReactions) r.id: r};

/// One slow, lifecycle-aware refresh per family for every mounted interaction
/// or publish gate. Many posts each mount several gates; polling per widget
/// would multiply timers and requests even though the settings are family-wide.
final _interactionWatch = _InteractionWatch();

class _InteractionWatch {
  final Map<String, _InteractionWatchEntry> _entries = {};

  void add(String familyId, VoidCallback listener) {
    _entries.putIfAbsent(familyId, _InteractionWatchEntry.new).listeners.add(listener);
  }

  void remove(String familyId, VoidCallback listener) {
    final entry = _entries[familyId];
    if (entry == null) return;
    entry.listeners.remove(listener);
    if (entry.listeners.isEmpty) {
      entry.dispose();
      _entries.remove(familyId);
    }
  }
}

class _InteractionWatchEntry {
  _InteractionWatchEntry() {
    _timer = LifecyclePeriodicTimer(
      interval: const Duration(seconds: 60),
      onTick: _notify,
    );
  }

  final Set<VoidCallback> listeners = {};
  LifecyclePeriodicTimer? _timer;

  void _notify() {
    for (final listener in List<VoidCallback>.of(listeners)) {
      listener();
    }
  }

  void dispose() {
    _timer?.dispose();
    _timer = null;
    listeners.clear();
  }
}

String emojiOfReaction(String id) => _emojiCache[id] ?? '👍';

String nameOfReaction(String id, {required bool arabic}) =>
    _reactionCache[id]?.name(arabic) ?? id;

/// The reactions the viewer may pick on [kind] (per family, active only).
Future<List<ReactionDef>> loadReactionCatalog(BuildContext context, ContentKind kind) async {
  final r = await sl<InteractionRepository>().reactionCatalog(context.me, kind);
  final list = r.valueOrNull ?? defaultReactions.where((d) => d.active).toList();
  for (final d in list) {
    _emojiCache[d.id] = d.emoji;
    _reactionCache[d.id] = d;
  }
  return list;
}

/// Opens the reaction picker and returns the chosen reaction id.
Future<String?> pickReaction(BuildContext context, ContentKind kind) async {
  final catalog = await loadReactionCatalog(context, kind);
  if (!context.mounted) return null;
  return showDialog<String>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: AppColors.ivory,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final r in catalog)
                Semantics(
                  button: true,
                  label: r.name(ctx.isArabic),
                  child: Tooltip(
                    message: r.name(ctx.isArabic),
                    child: InkWell(
                      enableFeedback: false,
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        TouchFeedback.selection();
                        Navigator.of(ctx).pop(r.id);
                      },
                      child: SizedBox(
                        width: 72,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 8,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                r.emoji,
                                style: const TextStyle(fontSize: 32),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                r.name(ctx.isArabic),
                                style: AppText.caption,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Opens the comment picker. Returns `true` when a comment was published.
Future<bool> showPredefinedCommentSheet(BuildContext context, ContentKind kind, String contentId) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.ivory,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => PredefinedCommentSheet(kind: kind, contentId: contentId),
  );
  return ok ?? false;
}

/// Optional @friend -> category -> predefined comment -> preview -> Send.
/// There is deliberately NO text field here: a student can only publish one
/// of the comments their family's managers configured, so no keyboard opens.
class PredefinedCommentSheet extends StatefulWidget {
  const PredefinedCommentSheet({required this.kind, required this.contentId, super.key});

  final ContentKind kind;
  final String contentId;

  @override
  State<PredefinedCommentSheet> createState() => _PredefinedCommentSheetState();
}

class _PredefinedCommentSheetState extends State<PredefinedCommentSheet> {
  final _repo = sl<InteractionRepository>();
  List<CategoryChoices>? _choices;
  bool _failed = false;
  String? _categoryId;
  String? _templateId;
  PersonInfo? _mention;
  bool _sending = false;
  bool _loadingFriends = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final r = await _repo.choices(context.me, widget.kind, widget.contentId);
    if (!mounted) return;
    setState(() {
      _choices = r.valueOrNull;
      _failed = r.isErr;
      _categoryId = _choices?.firstOrNull?.category.id;
    });
  }

  PredefinedComment? get _selected {
    for (final c in _choices ?? const <CategoryChoices>[]) {
      for (final t in c.comments) {
        if (t.id == _templateId) return t;
      }
    }
    return null;
  }

  Future<void> _pickMention() async {
    if (_loadingFriends) return;
    setState(() => _loadingFriends = true);
    final result = await sl<SocialRepository>().overview(context.me);
    if (!mounted) return;
    setState(() => _loadingFriends = false);
    final failure = result.failureOrNull;
    if (failure != null) {
      showFailure(context, failure);
      return;
    }
    final friends = result.valueOrNull?.friends ?? const <PersonInfo>[];
    if (friends.isEmpty) {
      showAppSnack(context, context.t('comm.noFriendsToMention'));
      return;
    }
    final selected = await showModalBottomSheet<PersonInfo>(
      context: context,
      backgroundColor: AppColors.ivory,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(ctx.t('comm.chooseFriendToMention'), style: AppText.h2),
            ),
            for (final friend in friends)
              ListTile(
                leading: UserAvatar(name: friend.displayName, imagePath: friend.avatar, radius: 21),
                title: Text(friend.name),
                trailing: Icon(Icons.alternate_email_rounded, color: AppColors.wine),
                onTap: () => Navigator.pop(ctx, friend),
              ),
          ],
        ),
      ),
    );
    if (mounted && selected != null) setState(() => _mention = selected);
  }

  Future<void> _send() async {
    final id = _templateId;
    if (id == null || _sending) return;
    setState(() => _sending = true);
    final r = await _repo.submitPredefined(context.me, widget.kind, widget.contentId, id, mentionUserId: _mention?.id);
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) {
      setState(() => _sending = false);
      showFailure(context, f);
      return;
    }
    showAppSnack(context, context.t('comm.sent'));
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    final choices = _choices;
    final current = choices?.where((c) => c.category.id == _categoryId).firstOrNull;
    final sel = _selected;
    final mentionPreview = _mention == null ? '' : ' @${_mention!.displayName}';
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(context.t('comm.pickTitle'), style: AppText.h2)),
                  IconButton(
                    tooltip: context.t('comm.chooseFriendToMention'),
                    onPressed: _loadingFriends ? null : _pickMention,
                    icon: _loadingFriends
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(Icons.alternate_email_rounded, color: AppColors.wine),
                  ),
                ],
              ),
              if (_mention != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: InputChip(
                    avatar: UserAvatar(name: _mention!.displayName, imagePath: _mention!.avatar, radius: 14),
                    label: Text('@${_mention!.displayName}'),
                    onDeleted: () => setState(() => _mention = null),
                  ),
                ),
              const SizedBox(height: 10),
              if (_failed)
                Expanded(child: Center(child: TextButton(onPressed: _load, child: Text(context.t('common.retry')))))
              else if (choices == null)
                const Expanded(child: SkeletonScreen(count: 3, itemHeight: 72, padding: EdgeInsets.all(8)))
              else if (choices.isEmpty)
                Expanded(child: Center(child: Text(context.t('comm.noneAvailable'), style: AppText.bodyMuted, textAlign: TextAlign.center)))
              else ...[
                Text(context.t('comm.step1'), style: AppText.caption),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final c in choices)
                      ChoiceChip(
                        label: Text('${c.category.emoji} ${c.category.name(ar)}'.trim()),
                        selected: c.category.id == _categoryId,
                        onSelected: (_) => setState(() {
                          _categoryId = c.category.id;
                          _templateId = null;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(context.t('comm.step2'), style: AppText.caption),
                Expanded(
                  child: ListView(
                    children: [
                      for (final t in current?.comments ?? const <PredefinedComment>[])
                        RadioListTile<String>(
                          value: t.id,
                          groupValue: _templateId,
                          onChanged: (v) => setState(() => _templateId = v),
                          dense: true,
                          title: Text(t.snapshot(ar), style: AppText.body),
                        ),
                    ],
                  ),
                ),
                if (sel != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.gold)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.t('comm.preview'), style: AppText.caption),
                        const SizedBox(height: 4),
                        Text('${sel.snapshot(ar)}$mentionPreview', style: AppText.body),
                      ],
                    ),
                  ),
                PrimaryButton(label: context.t('common.send'), icon: Icons.send_rounded, loading: _sending, onPressed: sel == null ? null : _send),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Replaces the keyboard composer for students: one tappable bar.
class StudentCommentBar extends StatelessWidget {
  const StudentCommentBar({required this.kind, required this.contentId, required this.onPosted, super.key});

  final ContentKind kind;
  final String contentId;
  final VoidCallback onPosted;

  @override
  Widget build(BuildContext context) {
    return StudentInteractionGate(
      kind: kind,
      action: 'comment',
      child: InkWell(
        enableFeedback: false,
        borderRadius: BorderRadius.circular(24),
        onTap: () async {
          TouchFeedback.tap();
          if (await showPredefinedCommentSheet(context, kind, contentId)) onPosted();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(24)),
          child: Row(
            children: [
              Icon(Icons.chat_bubble_outline_rounded, color: AppColors.wine, size: 18),
              const SizedBox(width: 10),
              Expanded(child: Text(context.t('comm.chooseComment'), style: AppText.bodyMuted)),
              Icon(Icons.keyboard_arrow_up_rounded, color: AppColors.wine),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows [child] only when the viewer may publish [kind] right now.
/// Staff management permissions are resolved locally for presentation; the
/// API independently validates the same operation on every create request.
class PublishGate extends StatefulWidget {
  const PublishGate({required this.kind, required this.child, super.key});

  final ContentKind kind;
  final Widget child;

  @override
  State<PublishGate> createState() => _PublishGateState();
}

class _PublishGateState extends State<PublishGate> {
  late AuthorizationService _authorization;
  bool? _canValue;
  bool _busy = false;
  bool _again = false;
  String? _userId;
  String? _watchFamily;

  Future<bool> _check() {
    final me = context.me;
    _userId = me.id;
    if (me.isStudent) return sl<InteractionRepository>().canPublish(me, widget.kind);
    final action = widget.kind == ContentKind.reel ? 'reels_create' : 'create';
    return Future<bool>.value(
      sl<AuthorizationService>().can(me, 'community', action, familyId: me.familyId),
    );
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      do {
        _again = false;
        final next = await _check();
        if (!mounted) return;
        if (_canValue != next) setState(() => _canValue = next);
      } while (_again && mounted);
    } finally {
      _busy = false;
    }
  }

  void _syncWatch() {
    final me = context.me;
    final family = me.isStudent ? (me.familyId ?? '') : null;
    if (family == _watchFamily) return;
    if (_watchFamily != null) _interactionWatch.remove(_watchFamily!, _onWatch);
    _watchFamily = family;
    if (family != null) _interactionWatch.add(family, _onWatch);
  }

  void _onPermissionUpdate() => _refresh();

  void _onWatch() => _refresh();

  @override
  void initState() {
    super.initState();
    _authorization = sl<AuthorizationService>();
    _authorization.addListener(_onPermissionUpdate);
    _syncWatch();
    _refresh();
  }

  @override
  void didUpdateWidget(covariant PublishGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    final userChanged = _userId != context.me.id;
    if (userChanged) _canValue = null;
    if (oldWidget.kind != widget.kind || userChanged) {
      _syncWatch();
      _refresh();
    }
  }

  @override
  void dispose() {
    final family = _watchFamily;
    if (family != null) _interactionWatch.remove(family, _onWatch);
    _authorization.removeListener(_onPermissionUpdate);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _canValue == true ? widget.child : const SizedBox.shrink();
}

/// Student interaction switches control only the student actions the API gates.
/// The settings read fails closed; staff are not subject to these family
/// interaction switches and get their controls immediately.
class StudentInteractionGate extends StatefulWidget {
  const StudentInteractionGate({required this.kind, required this.action, required this.child, super.key});

  final ContentKind kind;
  final String action;
  final Widget child;

  @override
  State<StudentInteractionGate> createState() => _StudentInteractionGateState();
}

class _StudentInteractionGateState extends State<StudentInteractionGate> {
  bool? _allowedValue;
  bool _busy = false;
  bool _again = false;
  String? _userId;
  String? _watchFamily;

  Future<bool> _check() async {
    final viewer = context.me;
    _userId = viewer.id;
    if (!viewer.isStudent) return true;
    final settings = await sl<InteractionRepository>().settings(viewer, familyId: viewer.familyId);
    return settings.valueOrNull?.allows(widget.kind, widget.action) == true;
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      do {
        _again = false;
        final next = await _check();
        if (!mounted) return;
        if (_allowedValue != next) setState(() => _allowedValue = next);
      } while (_again && mounted);
    } finally {
      _busy = false;
    }
  }

  void _syncWatch() {
    final viewer = context.me;
    final family = viewer.isStudent ? (viewer.familyId ?? '') : null;
    if (family == _watchFamily) return;
    if (_watchFamily != null) _interactionWatch.remove(_watchFamily!, _onWatch);
    _watchFamily = family;
    if (family != null) _interactionWatch.add(family, _onWatch);
  }

  void _onWatch() => _refresh();

  @override
  void initState() {
    super.initState();
    _syncWatch();
    _refresh();
  }

  @override
  void didUpdateWidget(covariant StudentInteractionGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    final userChanged = _userId != context.me.id;
    if (userChanged) _allowedValue = null;
    if (oldWidget.kind != widget.kind || oldWidget.action != widget.action || userChanged) {
      _syncWatch();
      _refresh();
    }
  }

  @override
  void dispose() {
    final family = _watchFamily;
    if (family != null) _interactionWatch.remove(family, _onWatch);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!context.me.isStudent) return widget.child;
    return _allowedValue == true ? widget.child : const SizedBox.shrink();
  }
}
