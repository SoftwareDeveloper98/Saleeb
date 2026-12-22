import 'package:saleeb_app/core/widgets/windowed_list_view.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:saleeb_app/app/app_routes.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/async/async_state.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/media/media_picker.dart';
import 'package:saleeb_app/core/media/media_ref.dart';
import 'package:saleeb_app/core/media/media_viewer.dart';
import 'package:saleeb_app/core/media/media_widgets.dart';
import 'package:saleeb_app/core/people/person_info.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/routing/nav.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/widgets/app_snack.dart';
import 'package:saleeb_app/core/widgets/saleeb_buttons.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/core/widgets/student_text_entry.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/core/widgets/state_views.dart';
import 'package:saleeb_app/core/widgets/user_avatar.dart';
import 'package:saleeb_app/features/chat/domain/chat_domain.dart';
import 'package:saleeb_app/features/community/domain/feed_domain.dart';
import 'package:saleeb_app/features/community/domain/interaction_core.dart';
import 'package:saleeb_app/features/community/domain/interaction_repository.dart';
import 'package:saleeb_app/features/community/presentation/widgets/post_widgets.dart';
import 'package:saleeb_app/core/dialogs/app_dialogs.dart';
import 'package:saleeb_app/features/social/domain/social_domain.dart';

/// Instagram-style profile: picture, counts, bio, friend actions and
/// Photos / Videos / Posts tabs. Opened by tapping any avatar or name.
class SocialProfilePage extends StatefulWidget {
  const SocialProfilePage({required this.id, super.key});

  final String id;

  @override
  State<SocialProfilePage> createState() => _SocialProfilePageState();
}

const _bioPhrases = <String, String>{
  'learning': 'social.bioPhrase.learning',
  'helping': 'social.bioPhrase.helping',
  'reading': 'social.bioPhrase.reading',
  'art': 'social.bioPhrase.art',
  'music': 'social.bioPhrase.music',
  'sports': 'social.bioPhrase.sports',
  'creating': 'social.bioPhrase.creating',
  'friends': 'social.bioPhrase.friends',
  'difference': 'social.bioPhrase.difference',
  'nature': 'social.bioPhrase.nature',
  'animals': 'social.bioPhrase.animals',
  'puzzles': 'social.bioPhrase.puzzles',
  'science': 'social.bioPhrase.science',
  'building': 'social.bioPhrase.building',
  'stories': 'social.bioPhrase.stories',
  'photography': 'social.bioPhrase.photography',
  'dancing': 'social.bioPhrase.dancing',
  'football': 'social.bioPhrase.football',
  'swimming': 'social.bioPhrase.swimming',
  'cooking': 'social.bioPhrase.cooking',
  'crafts': 'social.bioPhrase.crafts',
  'languages': 'social.bioPhrase.languages',
  'plants': 'social.bioPhrase.plants',
  'home': 'social.bioPhrase.home',
  'teamwork': 'social.bioPhrase.teamwork',
  'kind': 'social.bioPhrase.kind',
  'best': 'social.bioPhrase.best',
  'meeting': 'social.bioPhrase.meeting',
  'smiles': 'social.bioPhrase.smiles',
  'family': 'social.bioPhrase.family',
  'history': 'social.bioPhrase.history',
  'brainGames': 'social.bioPhrase.brainGames',
  'basketball': 'social.bioPhrase.basketball',
  'running': 'social.bioPhrase.running',
  'exploring': 'social.bioPhrase.exploring',
  'technology': 'social.bioPhrase.technology',
  'design': 'social.bioPhrase.design',
  'singingTogether': 'social.bioPhrase.singingTogether',
  'instruments': 'social.bioPhrase.instruments',
  'performance': 'social.bioPhrase.performance',
  'sharing': 'social.bioPhrase.sharing',
  'community': 'social.bioPhrase.community',
  'care': 'social.bioPhrase.care',
  'reflection': 'social.bioPhrase.reflection',
  'goals': 'social.bioPhrase.goals',
  'resilience': 'social.bioPhrase.resilience',
  'celebration': 'social.bioPhrase.celebration',
  'bible': 'social.bioPhrase.bible',
  'curious': 'social.bioPhrase.curious',
  'everyday': 'social.bioPhrase.everyday',
};

class _SocialProfilePageState extends State<SocialProfilePage> {
  final SocialRepository _repo = sl<SocialRepository>();
  SocialProfile? _profile;
  Failure? _failure;
  bool _busy = false;
  int _tab = 0;
  bool _canPost = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final me = context.me;
    final r = await _repo.profile(me, widget.id);
    // Students publish only when a manager granted it (off by default).
    final canPost = await sl<InteractionRepository>().canPublish(me, ContentKind.community);
    if (!mounted) return;
    setState(() {
      _canPost = canPost;
      _profile = r.valueOrNull;
      _failure = r.failureOrNull;
    });
  }

  /// Runs a social write, reports a failure, then refreshes the profile.
  Future<void> _act(Future<Result<void>> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final r = await action();
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) showFailure(context, f);
    setState(() => _busy = false);
    await _load();
  }

  Future<void> _editStudentBio(SocialProfile p) async {
    final current = p.bio.split('\n').toSet();
    final initial = _bioPhrases.entries.where((entry) => current.contains(context.t(entry.value))).map((entry) => entry.key).toSet();
    final bio = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivory,
      showDragHandle: true,
      builder: (_) => _StudentBioBuilder(initialSelection: initial),
    );
    if (bio == null || !mounted) return;
    final phraseIds = [for (final id in _bioPhrases.keys) if (bio.split('\n').contains(context.t(_bioPhrases[id]!))) id];
    await _act(() => _repo.updateStudentBio(context.me, phraseIds, isArabic: context.isArabic));
  }

  Future<void> _requestAvatar() async {
    final ref = await pickMedia(context);
    if (ref == null || !mounted) return;
    await _act(() => _repo.requestAvatar(context.me, ref));
  }

  Future<void> _addMedia() async {
    final me = context.me;
    final ref = await pickMedia(context, videos: true);
    if (ref == null || !mounted) return;
    final caption = await showDialog<String>(
      context: context,
      builder: (_) => const _CaptionDialog(),
    );
    if (caption == null || !mounted) return;
    final text = caption.trim().isEmpty ? context.t(MediaRef.isVideo(ref) ? 'social.newVideo' : 'social.newPhoto') : caption;
    await _act(() => sl<FeedRepository>().createPost(me, text: text, media: [ref]));
    if (mounted) showAppSnack(context, context.t('social.mediaAdded'));
  }

  Future<void> _editProfile(SocialProfile p) async {
    final me = context.me;
    final res = await showModalBottomSheet<_ProfileEdit>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivory,
      showDragHandle: true,
      builder: (_) => _EditProfileSheet(person: p.person, bio: p.bio),
    );
    if (res == null || !mounted) return;
    await _act(() => _repo.updateProfile(me, bio: res.bio, avatar: res.avatar));
  }

  Future<void> _unfriend(SocialProfile p) async {
    final me = context.me;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(ctx.t('social.unfriendQ', {'name': p.person.displayName})),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.t('common.cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('social.unfriend'))),
        ],
      ),
    );
    if (ok == true) await _act(() => _repo.unfriend(me, p.person.id));
  }

  Future<void> _message(SocialProfile p) async {
    final r = await sl<ChatRepository>().startPrivate(context.me, p.person.id);
    if (!mounted) return;
    final cid = r.valueOrNull;
    if (cid != null) {
      context.push(AppRoutes.chatRoom(cid));
    } else {
      showFailure(context, r.failureOrNull!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    return SaleebPage(
      title: context.t('profile.title'),
      onBack: context.backOrHome,
      child: _failure != null
          ? failureView(context, _failure, _load)
          : p == null
          ? const SkeletonList(count: 3, itemHeight: 120)
          : RevealMore(
              signature: '$_tab',
              total: (_tab == 0 ? p.photos : p.videos).length,
              pageSize: 30,
              builder: (context, shown) => RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                children: [
                  _header(context, p),
                  const SizedBox(height: 14),
                  _actions(context, p),
                  const SizedBox(height: 16),
                  _tabs(context, p),
                  const SizedBox(height: 10),
                  _body(context, p, shown),
                ],
              ),
              ),
            ),
    );
  }

  Widget _header(BuildContext context, SocialProfile p) {
    final l = context.l10n;
    final avatar = p.person.avatar;
    Widget stat(int n, String label) => Expanded(
      child: Column(
        children: [
          Text(l.number(n), style: AppText.h2),
          Text(label, style: AppText.caption),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: avatar == null || avatar.isEmpty ? null : () => openMediaViewer(context, [avatar]),
              child: UserAvatar(name: p.person.displayName, imagePath: avatar, radius: 42),
            ),
            const SizedBox(width: 12),
            stat(p.postCount, l.t('social.posts')),
            stat(p.friendCount, l.t('social.friends')),
            stat(p.photos.length + p.videos.length, l.t('social.media')),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Flexible(child: Text(p.person.name, style: AppText.h2, overflow: TextOverflow.ellipsis)),
            RoleChip(person: p.person),
          ],
        ),
        if (p.bio.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(p.bio, style: AppText.body)),
        if (p.status != FriendStatus.self && p.person.isStudent)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: InkWell(
              onTap: p.mutualCount == 0 ? null : () => _showMutual(context, p),
              child: Text(l.t('acct.mutualCount', {'n': l.number(p.mutualCount)}), style: AppText.caption.copyWith(color: p.mutualCount == 0 ? AppColors.textMuted : AppColors.wine)),
            ),
          ),
      ],
    );
  }

  Future<void> _showMutual(BuildContext context, SocialProfile p) async {
    final r = await sl<SocialRepository>().mutualFriends(context.me, p.person.id);
    final list = r.valueOrNull ?? const <PersonInfo>[];
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.ivory,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            Text(ctx.t('acct.mutualTitle'), style: AppText.h2),
            for (final f in list)
              ListTile(
                leading: UserAvatar(name: f.displayName, imagePath: f.avatar, radius: 20),
                title: Text(f.name),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push(AppRoutes.profile(f.id));
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _actions(BuildContext context, SocialProfile p) {
    final t = context.t;
    final me = context.me;
    switch (p.status) {
      case FriendStatus.self:
        return Column(
          children: [
            Row(
              children: [
                if (!me.isStudent) ...[
                  Expanded(child: SecondaryButton(label: t('social.editProfile'), onPressed: () => _editProfile(p))),
                  const SizedBox(width: 8),
                ],
                Expanded(child: SecondaryButton(label: t('social.friends'), onPressed: () => context.pushGuarded(AppRoutes.friends))),
              ],
            ),
            if (me.isStudent) ...[
              const SizedBox(height: 8),
              SecondaryButton(label: t('social.buildBio'), onPressed: _busy ? null : () => _editStudentBio(p)),
              const SizedBox(height: 8),
              if ((p.pendingAvatar ?? '').isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppColors.gold.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [UserAvatar(name: me.displayName, imagePath: p.pendingAvatar, radius: 22), const SizedBox(width: 10), Expanded(child: Text(t('social.avatarAwaitingApproval'), style: AppText.body))]),
                ),
              const SizedBox(height: 8),
              SecondaryButton(label: t((p.pendingAvatar ?? '').isNotEmpty ? 'social.replacePendingAvatar' : 'social.requestAvatar'), onPressed: _busy ? null : _requestAvatar),
            ],
            const SizedBox(height: 8),
            if (_canPost) PrimaryButton(label: t('social.addMedia'), icon: Icons.add_photo_alternate_outlined, onPressed: _busy ? null : _addMedia),
          ],
        );
      case FriendStatus.requestReceived:
        return Row(
          children: [
            Expanded(child: PrimaryButton(label: t('social.accept'), loading: _busy, onPressed: () => _act(() => _repo.accept(me, p.person.id)))),
            const SizedBox(width: 8),
            Expanded(child: SecondaryButton(label: t('social.decline'), onPressed: _busy ? null : () => _act(() => _repo.decline(me, p.person.id)))),
          ],
        );
      case FriendStatus.none:
      case FriendStatus.requestSent:
      case FriendStatus.friends:
        final main = switch (p.status) {
          FriendStatus.friends => SecondaryButton(
            label: '✓ ${t('social.friend')}',
            onPressed: _busy ? null : () => _unfriend(p),
          ),
          FriendStatus.requestSent => SecondaryButton(
            label: t('social.requestSent'),
            onPressed: _busy ? null : () => _act(() => _repo.cancelRequest(me, p.person.id)),
          ),
          _ => PrimaryButton(
            label: t('social.addFriend'),
            icon: Icons.person_add_alt_1_outlined,
            loading: _busy,
            onPressed: () => _act(() => _repo.sendRequest(me, p.person.id)),
          ),
        };
        return Row(
          children: [
            Expanded(child: main),
            if (p.canChat) ...[
              const SizedBox(width: 8),
              Expanded(child: PrimaryButton(label: t('chat.message'), icon: Icons.chat_bubble_outline, onPressed: () => _message(p))),
            ],
          ],
        );
    }
  }

  Widget _tabs(BuildContext context, SocialProfile p) {
    Widget tab(int i, IconData icon, String label) => Expanded(
      child: Semantics(
        button: true,
        selected: _tab == i,
        label: label,
        child: InkWell(
          onTap: () => setState(() => _tab = i),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: _tab == i ? AppColors.wine : Colors.transparent, width: 2.5)),
            ),
            child: Icon(icon, color: _tab == i ? AppColors.wine : AppColors.textMuted),
          ),
        ),
      ),
    );
    return Row(
      children: [
        tab(0, Icons.grid_on_rounded, context.t('social.photos')),
        tab(1, Icons.play_circle_outline_rounded, context.t('social.videos')),
        tab(2, Icons.article_outlined, context.t('social.posts')),
      ],
    );
  }

  Widget _locked(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
    child: Column(
      children: [
        Icon(Icons.lock_outline_rounded, size: 44, color: AppColors.textMuted),
        const SizedBox(height: 10),
        Text(context.t('social.privateTitle'), style: AppText.h3),
        const SizedBox(height: 4),
        Text(context.t('social.privateBody'), style: AppText.bodyMuted, textAlign: TextAlign.center),
      ],
    ),
  );

  Widget _body(BuildContext context, SocialProfile p, int shown) {
    if (!p.canViewMedia) return _locked(context);
    if (_tab == 2) {
      if (p.posts.isEmpty) return _empty(context, 'social.noPosts');
      return Column(
        children: [
          for (final post in p.posts)
            SaleebCard(
              margin: const EdgeInsets.only(bottom: 10),
              onTap: () => context.push(AppRoutes.post(post.id)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(post.text, style: AppText.body, maxLines: 4, overflow: TextOverflow.ellipsis),
                  if (post.media.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    MediaTile(media: post.media.first, gallery: post.media, height: 160),
                  ],
                  const SizedBox(height: 6),
                  Text(context.l10n.relative(post.createdAt), style: AppText.caption),
                ],
              ),
            ),
        ],
      );
    }
    final items = _tab == 0 ? p.photos : p.videos;
    if (items.isEmpty) return _empty(context, _tab == 0 ? 'social.noPhotos' : 'social.noVideos');
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 3, crossAxisSpacing: 3),
      itemCount: shown < items.length ? shown : items.length,
      itemBuilder: (_, i) => MediaTile(media: items[i], gallery: items, index: i, radius: 6, height: double.infinity),
    );
  }

  Widget _empty(BuildContext context, String key) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36),
    child: Center(child: Text(context.t(key), style: AppText.bodyMuted)),
  );
}

class _CaptionDialog extends StatefulWidget {
  const _CaptionDialog();

  @override
  State<_CaptionDialog> createState() => _CaptionDialogState();
}

class _CaptionDialogState extends State<_CaptionDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.t('social.caption')),
    content: TextField(controller: _c, maxLength: 300, maxLines: 3, minLines: 1, autofocus: true),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
      TextButton(onPressed: () => Navigator.pop(context, _c.text), child: Text(context.t('feed.publish'))),
    ],
  );
}

class _StudentBioBuilder extends StatefulWidget {
  const _StudentBioBuilder({required this.initialSelection});

  final Set<String> initialSelection;

  @override
  State<_StudentBioBuilder> createState() => _StudentBioBuilderState();
}

class _StudentBioBuilderState extends State<_StudentBioBuilder> {
  late final Set<String> _selected = {...widget.initialSelection};

  String _bio(BuildContext context) => [for (final entry in _bioPhrases.entries) if (_selected.contains(entry.key)) context.t(entry.value)].join('\n');

  @override
  Widget build(BuildContext context) {
    final bio = _bio(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.t('social.bioBuilderTitle'), style: AppText.h2),
            const SizedBox(height: 6),
            Text(context.t('social.bioBuilderHint'), style: AppText.bodyMuted),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in _bioPhrases.entries)
                  ChoiceChip(
                    label: Text(context.t(entry.value)),
                    selected: _selected.contains(entry.key),
                    onSelected: (selected) => setState(() {
                      if (selected && _selected.length >= 3) return;
                      if (selected) {
                        _selected.add(entry.key);
                      } else {
                        _selected.remove(entry.key);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(14)),
              child: Text(bio.isEmpty ? context.t('social.bioBuilderPreviewEmpty') : bio, style: bio.isEmpty ? AppText.bodyMuted : AppText.body),
            ),
            const SizedBox(height: 12),
            Row(children: [
              TextButton(onPressed: () => Navigator.pop(context, ''), child: Text(context.t('social.clearBio'))),
              const Spacer(),
              TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
              const SizedBox(width: 8),
              Expanded(child: PrimaryButton(label: context.t('common.save'), onPressed: bio.isEmpty ? null : () => Navigator.pop(context, bio))),
            ]),
          ],
        ),
      ),
    );
  }
}

class _ProfileEdit {
  const _ProfileEdit({this.bio, this.avatar});

  final String? bio;
  final String? avatar;
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({required this.person, required this.bio});

  final PersonInfo person;
  final String bio;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final _bio = TextEditingController(text: widget.bio);
  String? _avatar;

  @override
  void dispose() {
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final ref = await pickMedia(context);
    if (ref != null && mounted) setState(() => _avatar = ref);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.t('social.editProfile'), style: AppText.h2),
            const SizedBox(height: 12),
            Center(
              child: GestureDetector(
                onTap: _pick,
                child: Stack(
                  children: [
                    UserAvatar(name: widget.person.displayName, imagePath: _avatar ?? widget.person.avatar, radius: 46),
                    PositionedDirectional(
                      end: 0,
                      bottom: 0,
                      child: CircleAvatar(radius: 14, backgroundColor: AppColors.wine, child: Icon(Icons.camera_alt, size: 15, color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ),
            if ((_avatar ?? widget.person.avatar ?? '').isNotEmpty)
              Center(
                child: TextButton.icon(
                  onPressed: () => setState(() => _avatar = ''),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text(context.t('social.removePhoto')),
                ),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _bio,
              maxLength: 150,
              maxLines: 3,
              minLines: 2,
              enableInteractiveSelection: studentTextSelectionEnabled(context),
              contextMenuBuilder: studentPasteRestrictedContextMenu(context),
              decoration: InputDecoration(
                labelText: context.t('social.bio'),
                helperText: context.me.isStudent ? context.t('input.typeYourself') : null,
                filled: true,
                fillColor: AppColors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 8),
            PrimaryButton(
              label: context.t('common.save'),
              onPressed: () => Navigator.pop(context, _ProfileEdit(bio: _bio.text, avatar: _avatar)),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Friends and pending requests of the signed-in user.
class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key});

  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage> {
  final SocialRepository _repo = sl<SocialRepository>();
  FriendsOverview? _data;
  Failure? _failure;
  int _tab = 0;

  final _search = TextEditingController();
  List<PersonInfo> _found = const [];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _find() async {
    final r = await _repo.searchStudents(context.me, _search.text);
    if (mounted) setState(() => _found = r.valueOrNull ?? const []);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await _repo.overview(context.me);
    if (!mounted) return;
    setState(() {
      _data = r.valueOrNull;
      _failure = r.failureOrNull;
    });
  }

  Future<void> _do(Future<Result<void>> Function() action) async {
    final r = await action();
    if (!mounted) return;
    final f = r.failureOrNull;
    if (f != null) showFailure(context, f);
    await _load();
  }

  Widget _row(PersonInfo p, {List<Widget> trailing = const []}) => SaleebCard(
    margin: const EdgeInsets.only(bottom: 8),
    onTap: () => context.push(AppRoutes.profile(p.id)),
    child: Row(
      children: [
        UserAvatar(name: p.displayName, imagePath: p.avatar, radius: 22),
        const SizedBox(width: 10),
        Expanded(child: Text(p.name, style: AppText.h3, overflow: TextOverflow.ellipsis)),
        ...trailing,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final me = context.me;
    final pending = d == null ? 0 : d.incoming.length;
    return SaleebPage(
      title: context.t('social.friends'),
      onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.profile(me.id)),
      child: _failure != null
          ? failureView(context, _failure, _load)
          : d == null
          ? const SkeletonList(count: 4, itemHeight: 64)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                Row(
                  children: [
                    for (final (i, label) in [
                      context.t('social.friends'),
                      '${context.t('social.requests')}${pending > 0 ? ' ($pending)' : ''}',
                      context.t('acct.discover'),
                    ].indexed)
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => _tab = i),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              border: Border(bottom: BorderSide(color: _tab == i ? AppColors.wine : Colors.transparent, width: 2.5)),
                            ),
                            child: Text(label, style: AppText.chip.copyWith(color: _tab == i ? AppColors.wine : AppColors.textMuted)),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_tab == 0) ...[
                  if (d.friends.isEmpty) ConstrainedBox(constraints: const BoxConstraints(minHeight: 180), child: EmptyState(title: context.t('social.noFriends'))),
                  for (final p in d.friends)
                    _row(
                      p,
                      trailing: [
                        IconButton(
                          tooltip: context.t('social.unfriend'),
                          onPressed: () async {
                            if (!await AppDialogs.confirm(context, message: context.t('acct.unfriendConfirm', {'name': p.displayName}))) return;
                            await _do(() => _repo.unfriend(me, p.id));
                          },
                          icon: const Icon(Icons.person_remove_outlined),
                        ),
                      ],
                    ),
                ] else if (_tab == 2) ...[
                  TextField(
                    controller: _search,
                    onChanged: (_) => _find(),
                    decoration: InputDecoration(
                      hintText: context.t('acct.searchHint'),
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: AppColors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_found.isEmpty && _search.text.isNotEmpty) ConstrainedBox(constraints: const BoxConstraints(minHeight: 120), child: EmptyState(title: context.t('acct.noResults'))),
                  for (final p in _found)
                    if (!d.friends.any((f) => f.id == p.id))
                      _row(
                        p,
                        trailing: [
                          if (d.sent.any((x) => x.id == p.id))
                            Text(context.t('social.requestSent'), style: AppText.caption)
                          else if (d.incoming.any((x) => x.from.id == p.id))
                            Text(context.t('social.requests'), style: AppText.caption)
                          else
                            IconButton(tooltip: context.t('social.addFriend'), onPressed: () => _do(() => _repo.sendRequest(me, p.id)), icon: Icon(Icons.person_add_alt_1_outlined, color: AppColors.wine)),
                        ],
                      ),
                ] else ...[
                  if (d.incoming.isEmpty && d.sent.isEmpty) ConstrainedBox(constraints: const BoxConstraints(minHeight: 180), child: EmptyState(title: context.t('social.noRequests'))),
                  for (final r in d.incoming)
                    _row(
                      r.from,
                      trailing: [
                        IconButton(
                          tooltip: context.t('social.accept'),
                          onPressed: () => _do(() => _repo.accept(me, r.from.id)),
                          icon: const Icon(Icons.check_circle, color: AppColors.success),
                        ),
                        IconButton(
                          tooltip: context.t('social.decline'),
                          onPressed: () => _do(() => _repo.decline(me, r.from.id)),
                          icon: const Icon(Icons.cancel_outlined, color: AppColors.danger),
                        ),
                      ],
                    ),
                  if (d.sent.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(context.t('social.sentRequests'), style: AppText.caption)),
                  for (final p in d.sent)
                    _row(
                      p,
                      trailing: [TextButton(onPressed: () => _do(() => _repo.cancelRequest(me, p.id)), child: Text(context.t('common.cancel')))],
                    ),
                ],
              ],
            ),
    );
  }
}
