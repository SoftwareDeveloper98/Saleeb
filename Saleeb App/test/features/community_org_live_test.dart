@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/family_content/domain/content_core.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/accounts/data/remote_accounts_repository.dart';
import 'package:saleeb_app/features/accounts/domain/account_models.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';
import 'package:saleeb_app/features/community/data/remote_feed_repository.dart';
import 'package:saleeb_app/features/dashboard/data/remote_dashboard_repository.dart';
import 'package:saleeb_app/features/engagement/data/remote_events_repository.dart';
import 'package:saleeb_app/features/home/data/remote_home_repository.dart';
import 'package:saleeb_app/features/management/domain/management_domain.dart';
import 'package:saleeb_app/features/org/data/remote_org_repository.dart';
import 'package:saleeb_app/features/home_config/data/remote_home_config_repository.dart';
import 'package:saleeb_app/features/home_config/domain/home_config.dart';
import 'package:saleeb_app/features/dashboard/data/remote_user_admin_repository.dart';
import 'package:saleeb_app/features/accounts/data/remote_reset_repository.dart';
import 'package:saleeb_app/features/org/domain/org_models.dart';
import 'package:saleeb_app/core/performance/paging.dart';

const _student = String.fromEnvironment('LIVE_USER');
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
  final skip = _student.isEmpty ? 'needs LIVE_* defines' : null;

  test('live events + community + home + dashboard', skip: skip, () async {
    final (sd, su) = await _login(_student, _pw);
    final (md, mu) = await _login(_staff, _pw);
    String? fam(AppUser u) => u.familyId;

    // ---- events
    final admin = RemoteEventAdminRepository(md, () => fam(mu));
    final stuEvents = RemoteEngagementRepository(sd, () => fam(su), () => su.id);
    final ev = (await admin.save(mu, EventDraft(title: 'نشاط اختبار حي', startsAt: DateTime.now().toUtc().add(const Duration(days: 3)), capacity: 1, location: 'الكنيسة'))).valueOrNull!;
    expect((await stuEvents.events()).valueOrNull!.any((e) => e.id == ev.id), isFalse, reason: 'draft hidden from students');
    expect((await admin.setPublished(mu, ev.id, true)).failureOrNull, isNull);
    final listed = (await stuEvents.events()).valueOrNull!.firstWhere((e) => e.id == ev.id);
    expect(listed.capacity, 1);
    final going = (await stuEvents.toggleRsvp(su.id, ev.id)).valueOrNull!;
    expect(going.isGoing(su.id), isTrue);
    expect((await admin.registrations(mu, ev.id)).valueOrNull!, hasLength(1));
    final off = (await stuEvents.toggleRsvp(su.id, ev.id)).valueOrNull!;
    expect(off.isGoing(su.id), isFalse);
    // management extras: register on behalf, attendance, announce, archive, history
    expect((await admin.candidates(mu, ev.id)).valueOrNull!.any((c) => c.userId == su.id), isTrue);
    expect((await admin.addRegistration(mu, ev.id, su.id)).failureOrNull, isNull);
    expect((await admin.setAttended(mu, ev.id, su.id, true)).failureOrNull, isNull);
    expect((await admin.registrations(mu, ev.id)).valueOrNull!.single.attended, isTrue);
    expect((await admin.announce(mu, ev.id, 'رسالة اختبار')).valueOrNull, 1);
    expect((await admin.setArchived(mu, ev.id, true)).failureOrNull, isNull);
    expect((await stuEvents.events()).valueOrNull!.any((e) => e.id == ev.id), isFalse, reason: 'archived hidden from students');
    expect((await admin.events(mu)).valueOrNull!.firstWhere((e) => e.id == ev.id).archived, isTrue);
    expect((await admin.setArchived(mu, ev.id, false)).failureOrNull, isNull);
    expect((await admin.removeRegistration(mu, ev.id, su.id)).failureOrNull, isNull);
    final actions = (await admin.history(mu, ev.id)).valueOrNull!.map((e) => e.action).toSet();
    expect(actions, containsAll(['created', 'published', 'registered', 'attended', 'announced', 'archived', 'restored', 'unregistered']));
    expect((await stuEvents.achievements(su.id)).failureOrNull, isNull);
    expect((await stuEvents.challenges(su.id)).failureOrNull, isNull);
    expect((await admin.delete(mu, ev.id)).failureOrNull, isNull);

    // ---- community
    final feedS = RemoteFeedRepository(sd);
    final feedM = RemoteFeedRepository(md);
    expect((await feedM.createPost(mu, text: 'منشور اختبار حي')).failureOrNull, isNull);
    final posts = (await feedS.getFeed(su)).valueOrNull!;
    final post = posts.firstWhere((p) => p.text == 'منشور اختبار حي');
    expect(post.canDelete, isFalse);
    expect((await feedS.react(su, post.id, 'like')).failureOrNull, isNull);
    var thread = (await feedS.getThread(su, post.id)).valueOrNull!;
    expect(thread.post.myReaction, 'like');
    expect(thread.post.totalReactions, 1);
    expect((await feedS.react(su, post.id, 'love')).failureOrNull, isNull);
    expect((await feedS.getThread(su, post.id)).valueOrNull!.post.reactions, {'love': 1});
    expect((await feedS.addComment(su, 'post', post.id, 'تعليق')).failureOrNull, isNull);
    thread = (await feedS.getThread(su, post.id)).valueOrNull!;
    expect(thread.comments.map((c) => c.text), contains('تعليق'));
    expect((await feedS.editPost(su, post.id, 'x')).isErr, isTrue, reason: 'students cannot edit others posts');
    expect((await feedS.report(su, 'post', post.id, 'سبب الإبلاغ')).failureOrNull, isNull);
    final open = (await feedM.moderationReports(mu, status: ReportStatus.pending)).valueOrNull!;
    final rep = open.firstWhere((r) => r.targetId == post.id);
    expect(rep.excerpt, 'منشور اختبار حي');
    expect((await feedM.review(mu, rep.id, approve: true, removeContent: true)).failureOrNull, isNull);
    expect((await feedS.getFeed(su)).valueOrNull!.any((p) => p.id == post.id), isFalse, reason: 'hidden post gone for students');
    expect((await feedM.blockUser(mu, su.id)).failureOrNull, isNull);
    try {
      expect((await feedM.getFeed(mu)).valueOrNull!.any((p) => p.author.id == su.id), isFalse, reason: 'blocked student posts hidden');
    } finally {
      await md.delete<void>('community/blocks/${su.id}');
    }
    expect((await feedM.getFeed(mu)).valueOrNull!.any((p) => p.id == post.id), isTrue, reason: 'block lifted again');
    expect((await feedM.deletePost(mu, post.id)).failureOrNull, isNull);

    // ---- home + dashboard
    final home = (await RemoteHomeRepository(sd, familyId: () => fam(su), displayName: () => su.displayName).getStudentHome(su.id)).valueOrNull!;
    expect(home.displayName, su.displayName);
    final dash = (await RemoteDashboardRepository(md).summary(mu)).valueOrNull!;
    // ignore: avoid_print
    print('home next=${home.nextMeeting} dash students=${dash.students} groups=${dash.classes} sessions=${dash.sessions.length} byStage=${dash.studentsByGrade.length} top=${dash.topStudents.length}');
    expect(dash.students, greaterThan(0));
    expect((await RemoteDashboardRepository(sd).summary(su)).isErr, isTrue, reason: 'students have no reports.view');
  });

  test('live accounts + org', skip: skip, () async {
    final (ad, au) = await _login(_admin, _adminPw);
    final accounts = RemoteAccountsRepository(ad);
    final org = RemoteOrgRepository(ad);

    final opts = (await accounts.options(au)).valueOrNull!;
    expect(opts.families, isNotEmpty);
    expect(opts.groups, isNotEmpty);
    // Pick an active class of an active stage, not a leftover archived one
    // from an earlier run against the same API process.
    final tree = (await org.tree(au)).valueOrNull!;
    final active = [
      for (final f in tree)
        for (final s in f.stages)
          if (s.stage.status == OrgStatus.active)
            for (final g in s.groups)
              if (g.group.status == OrgStatus.active) (f.familyId, g.group.id),
    ];
    final (famId, groupId) = active.first;
    expect(opts.families.any((f) => f.id == famId), isTrue);
    expect(opts.groups.any((g) => g.id == groupId && g.extra.contains(famId)), isTrue);
    final page = (await accounts.page(au, const AccountQuery(), const PageRequest(size: 5))).valueOrNull!;
    expect(page.items, isNotEmpty);

    final phone = '0155${DateTime.now().millisecondsSinceEpoch % 10000000}'.padRight(11, '0').substring(0, 11);
    final created = (await accounts.create(au, AccountDraft(role: UserRole.student, fullName: 'طالب اختبار حي', phone: phone, familyId: famId, groupId: groupId))).valueOrNull!;
    expect(created.initialPassword, isNotNull);
    final det = (await accounts.details(au, created.id)).valueOrNull!;
    expect(det.row.fullName, 'طالب اختبار حي');
    expect((await accounts.setActive(au, created.id, active: false)).failureOrNull, isNull);
    expect((await accounts.list(au, query: AccountQuery(search: 'طالب اختبار حي', active: false))).valueOrNull!.any((r) => r.id == created.id), isTrue);
    expect((await accounts.update(au, created.id, fullName: 'طالب اختبار معدل')).failureOrNull, isNull);
    expect((await accounts.details(au, created.id)).valueOrNull!.row.fullName, 'طالب اختبار معدل');
    expect((await accounts.history(au)).failureOrNull, isNull);

    // org: stage -> group -> place the new student -> tree shows it -> unplace
    final stage = (await org.createStage(au, famId, 'مرحلة اختبار')).valueOrNull!;
    var nodes = (await org.tree(au, familyId: famId)).valueOrNull!;
    expect(nodes.single.stages.any((s) => s.stage.id == stage), isTrue);
    final group = (await org.createGroup(au, stage, 'فصل اختبار')).valueOrNull!;
    expect((await accounts.setActive(au, created.id, active: true)).failureOrNull, isNull);
    expect((await org.placeStudent(au, created.id, group)).failureOrNull, isNull);
    nodes = (await org.tree(au, familyId: famId)).valueOrNull!;
    final g = nodes.single.stages.firstWhere((s) => s.stage.id == stage).groups.single;
    expect(g.unassigned.map((p) => p.id), contains(created.id));
    expect((await org.placeStudent(au, created.id, group, servantId: '00000000-0000-0000-0000-000000000001')).failureOrNull, isNotNull); // not a servant of that group
    expect((await org.unplaceStudent(au, created.id)).failureOrNull, isNull);
    expect((await org.updateGroup(au, group, 'فصل اختبار معدل')).failureOrNull, isNull);
    expect((await org.setGroupStatus(au, group, OrgStatus.archived)).failureOrNull, isNull);
    // Remove the temporary structure so repeated runs start from the same state.
    await ad.delete<void>('families/$famId/groups/$group');
    await ad.delete<void>('families/$famId/stages/$stage');
  });

  test('live home-config + user-admin + reset stub', skip: skip, () async {
    final (ad, au) = await _login(_admin, _adminPw);
    final fam = (await RemoteOrgRepository(ad).tree(au)).valueOrNull!.first.familyId;
    final hc = RemoteHomeConfigRepository(ad);
    final before = (await hc.draft(au, fam)).valueOrNull!;
    expect((await hc.saveDraft(au, fam, before.config)).failureOrNull, isNull);
    expect((await hc.publish(au, fam)).failureOrNull, isNull);
    final pub = (await hc.published(au, familyId: fam)).valueOrNull!;
    expect(pub.sections.length, before.config.sections.length);
    expect((await hc.draft(au, fam)).valueOrNull!.hasChanges, isFalse);
    // workflow, schedule, history preview, picker (an edit after publishing makes it a draft again)
    expect((await hc.saveDraft(au, fam, before.config)).failureOrNull, isNull);
    expect((await hc.submit(au, fam)).failureOrNull, isNull);
    expect((await hc.workflow(au, fam)).valueOrNull!.status, ContentStatus.submitted);
    expect((await hc.review(au, fam, ReviewDecision.approve, comment: 'ok')).failureOrNull, isNull);
    expect((await hc.workflow(au, fam)).valueOrNull!.notes, isNotEmpty);
    final when = DateTime.now().add(const Duration(days: 1));
    expect((await hc.publish(au, fam, at: when)).failureOrNull, isNull);
    expect((await hc.scheduledAt(au, fam)).valueOrNull, isNotNull);
    expect((await hc.cancelSchedule(au, fam)).failureOrNull, isNull);
    expect((await hc.scheduledAt(au, fam)).valueOrNull, isNull);
    final hist = (await hc.history(au, fam)).valueOrNull!;
    expect(hist, isNotEmpty);
    expect(hist.first.config.sections, isNotEmpty);
    final opts = (await hc.options(au, FeaturedSource.events)).valueOrNull!;
    expect(opts, isNotNull);
    expect((await hc.options(au, FeaturedSource.families)).valueOrNull!, isNotEmpty);
    final fams = (await hc.options(au, FeaturedSource.families)).valueOrNull!;
    expect((await hc.resolve(FeaturedSource.families, fams.first.id)).valueOrNull!.title, fams.first.label);
    expect((await hc.resetToDefault(au, fam)).failureOrNull, isNull);
    expect((await hc.draft(au, fam)).valueOrNull!.config.sections, isNotEmpty, reason: 'seeded default layout');
    expect((await hc.publish(au, fam)).failureOrNull, isNull);
    expect((await hc.unpublish(au, fam)).failureOrNull, isNull);
    expect((await hc.published(au, familyId: fam)).valueOrNull!.sections, isEmpty);
    expect((await hc.publish(au, fam)).failureOrNull, isNull); // put the shipped layout back live
    final stats = (await hc.stats(au, fam)).valueOrNull!;
    expect(stats.totalSections, pub.sections.length);

    final ua = RemoteUserAdminRepository(ad);
    final users = (await ua.list(au)).valueOrNull!;
    expect(users, isNotEmpty);
    final lk = (await ua.lookups()).valueOrNull!;
    expect(lk.families, isNotEmpty);
    expect(lk.classes, isNotEmpty);
    final tmp = await ua.generateTemporaryPassword(users.firstWhere((u) => u.role == UserRole.student).id);
    expect(tmp.valueOrNull, isNotEmpty);
    expect((await ua.delete(au, users.first.id)).failureOrNull, isA<ValidationFailure>());

    final reset = RemoteResetRepository(ad);
    expect((await reset.submit(identifier: 'x', studentMode: true)).failureOrNull, isNull);
    expect((await reset.pendingCount(au)).valueOrNull, 0);
  });
}
