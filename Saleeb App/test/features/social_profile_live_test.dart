@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/core/permissions/remote_permission_repository.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/community/data/remote_feed_repository.dart';
import 'package:saleeb_app/features/my_account/data/remote_my_account_repository.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart';
import 'package:saleeb_app/features/profile/data/remote_profile_repository.dart';
import 'package:saleeb_app/features/reels/data/remote_reels_repository.dart';
import 'package:saleeb_app/features/social/data/remote_social_repository.dart';
import 'package:saleeb_app/features/social/domain/social_domain.dart';

const _student = String.fromEnvironment('LIVE_USER');
const _student2 = String.fromEnvironment('LIVE_USER2');
const _staff = String.fromEnvironment('LIVE_STAFF');
const _admin = String.fromEnvironment('LIVE_ADMIN');
const _pw = String.fromEnvironment('LIVE_PASSWORD');
const _adminPw = String.fromEnvironment('LIVE_ADMIN_PASSWORD');

Future<(Dio, AppUser)> _login(String id, String pw) async {
  final tokens = InMemoryTokenStore();
  final dio = DioClient.create(tokenStore: tokens, refreshHandler: ApiRefreshHandler(tokens));
  final user = (await RemoteAuthRepository(dio, tokens).logIn(identifier: id, password: pw)).valueOrNull!;
  return (dio, user);
}

void main() {
  final skip = _student.isEmpty || _student2.isEmpty ? 'needs LIVE_USER, LIVE_USER2' : null;

  test('live profile + my-account + social + reels + permissions', skip: skip, () async {
    final (d1, u1) = await _login(_student, _pw);
    final (d2, u2) = await _login(_student2, _pw);
    final (dm, um) = await _login(_staff, _pw);
    final (da, ua) = await _login(_admin, _adminPw);

    // ---- profile + my account
    final prof = RemoteProfileRepository(d1, () => u1.id);
    final p0 = (await prof.getProfile(u1.id)).valueOrNull!;
    expect(p0.familyName, isNotEmpty);
    expect((await prof.getProfile(u2.id)).isErr, isTrue, reason: 'another student is not readable');

    final acct = RemoteMyAccountRepository(d1);
    var view = (await acct.myAccount(u1)).valueOrNull!;
    expect(view.layout.familyId, view.familyId);

    // Students edit bio and hobbies through their dedicated route; protected
    // account data on PUT me/profile stays forbidden for them.
    final s1 = RemoteSocialRepository(d1);
    final s2 = RemoteSocialRepository(d2);
    expect((await s1.updateStudentProfile(u1, phraseIds: const ['not-a-phrase'], talents: const [], isArabic: false)).isErr, isTrue, reason: 'unknown phrases are rejected');
    expect((await s1.updateStudentProfile(u1, phraseIds: const ['reading', 'music'], talents: const ['music', 'football'], isArabic: false)).failureOrNull, isNull);
    final p1 = (await prof.getProfile(u1.id)).valueOrNull!;
    expect(p1.bio, 'I enjoy reading and discovering stories.\nMusic and singing make me happy.');
    expect(p1.talents, ['music', 'football']);
    view = (await acct.myAccount(u1)).valueOrNull!;
    expect(view.bio, p1.bio);
    expect(view.talents, ['music', 'football']);
    expect((await acct.updateProfile(u1, {AccountField.bio: 'نبذة اختبار'})).isErr, isTrue, reason: 'students cannot edit protected account data');

    // Staff edit their own account through PUT me/profile.
    final macct = RemoteMyAccountRepository(dm);
    final staffView = (await macct.myAccount(um)).valueOrNull!;
    expect((await macct.updateProfile(um, {AccountField.bio: 'نبذة اختبار'})).valueOrNull!.bio, 'نبذة اختبار');
    expect((await macct.updateProfile(um, {AccountField.bio: staffView.bio})).valueOrNull!.bio, staffView.bio);

    // manager edits the family layout: draft -> publish; the student sees it
    final fam = view.familyId;
    final pair = (await macct.layouts(um, fam)).valueOrNull!;
    final draft = pair.working.copyWith(editable: {AccountField.picture, AccountField.bio, AccountField.talents}, bioMaxLength: 40);
    expect((await macct.saveDraft(um, draft)).failureOrNull, isNull);
    expect((await macct.publish(um, fam)).failureOrNull, isNull);
    final published = (await acct.myAccount(u1)).valueOrNull!.layout;
    expect(published.bioMaxLength, 40);
    expect(published.canEdit(AccountField.bio), isTrue);
    expect(published.canEdit(AccountField.fullName), isFalse);
    expect((await macct.restoreDefault(um, fam)).failureOrNull, isNull);
    expect((await macct.publish(um, fam)).failureOrNull, isNull);
    expect((await acct.myAccount(u1)).valueOrNull!.layout.bioMaxLength, 150);

    // ---- social
    final found = (await s1.searchFamilyMembers(u1, '')).valueOrNull!;
    expect(found.any((p) => p.id == u2.id), isTrue);
    expect((await s1.sendRequest(u1, u2.id)).failureOrNull, isNull);
    expect((await s1.sendRequest(u1, u2.id)).isErr, isTrue, reason: 'duplicate request');
    expect((await s2.profile(u2, u1.id)).valueOrNull!.status, FriendStatus.requestReceived);
    expect((await s2.overview(u2)).valueOrNull!.incoming.map((r) => r.from.id), contains(u1.id));
    expect((await s2.accept(u2, u1.id)).failureOrNull, isNull);
    final seen = (await s1.profile(u1, u2.id)).valueOrNull!;
    expect(seen.status, FriendStatus.friends);
    expect(seen.canViewMedia, isTrue);
    expect((await s1.overview(u1)).valueOrNull!.friends.map((p) => p.id), contains(u2.id));
    expect((await s1.unfriend(u1, u2.id)).failureOrNull, isNull);
    expect((await s1.profile(u1, u2.id)).valueOrNull!.canViewMedia, isFalse, reason: 'media hidden from non-friends');
    expect((await s1.sendRequest(u1, u2.id)).failureOrNull, isNull);
    expect((await s2.decline(u2, u1.id)).failureOrNull, isNull);
    expect((await s1.sendRequest(u1, u1.id)).isErr, isTrue);

    // ---- reels (video/photo posts) + permissions
    final feed = RemoteFeedRepository(dm);
    final reels = RemoteReelsRepository(d1);
    expect((await feed.createPost(um, text: 'ريل اختبار', media: const ['https://example.com/a.mp4'])).failureOrNull, isNull);
    final list = (await reels.feed(u1)).valueOrNull!;
    final reel = list.firstWhere((r) => r.title == 'ريل اختبار');
    expect(reel.isVideo, isTrue);
    expect((await reels.toggleLike(u1, reel.id)).failureOrNull, isNull);
    expect((await reels.feed(u1)).valueOrNull!.firstWhere((r) => r.id == reel.id).liked, isTrue);
    expect((await reels.toggleSave(u1, reel.id)).failureOrNull, isNull);
    final post = (await feed.getFeed(um)).valueOrNull!.firstWhere((p) => p.text == 'ريل اختبار');
    expect((await feed.deletePost(um, post.id)).failureOrNull, isNull);

    final perms = RemotePermissionRepository(da);
    expect((await perms.catalog()), isNotEmpty);
    expect((await RemotePermissionRepository(d1).mine()).contains('community.view'), isFalse);
    final mine = await RemotePermissionRepository(dm).mine(familyId: fam);
    expect(mine, isNotEmpty);
    final ws = await perms.fetchWorkspace();
    await perms.save(ws);
    expect(perms.load().templates, isNotEmpty);
    final grants = await perms.setUserGrants(um.id, familyId: fam, grants: [(key: 'home_page.view', effect: 'allow', expiresAt: null)]);
    expect(grants.any((g) => g['key'] == 'home_page.view'), isTrue);
  });
}
