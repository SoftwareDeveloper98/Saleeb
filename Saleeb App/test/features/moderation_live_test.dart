@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/community/data/remote_feed_repository.dart';
import 'package:saleeb_app/features/management/domain/management_domain.dart';

const _student = String.fromEnvironment('LIVE_USER');
const _staff = String.fromEnvironment('LIVE_STAFF');
const _pw = String.fromEnvironment('LIVE_PASSWORD');

Future<(Dio, RemoteFeedRepository, dynamic)> _login(String id) async {
  final tokens = InMemoryTokenStore();
  final dio = DioClient.create(tokenStore: tokens, refreshHandler: ApiRefreshHandler(tokens));
  final user = (await RemoteAuthRepository(dio, tokens).logIn(identifier: id, password: _pw)).valueOrNull!;
  return (dio, RemoteFeedRepository(dio), user);
}

void main() {
  test('live feed: reactions, comment like, report -> notes -> warn + remove -> log, block', skip: _student.isEmpty || _staff.isEmpty ? 'needs LIVE_* defines' : null, () async {
    final (sd, stu, su) = await _login(_student);
    final (md, sec, au) = await _login(_staff);

    expect((await sec.createPost(au, text: 'live moderation ${DateTime.now().millisecondsSinceEpoch}')).failureOrNull, isNull);
    final feed = (await stu.getFeed(su)).valueOrNull!;
    final post = feed.firstWhere((p) => p.author.id == au.id);

    // reactions keep per-kind counts
    expect((await stu.react(su, post.id, 'love')).failureOrNull, isNull);
    var thread = (await stu.getThread(su, post.id)).valueOrNull!;
    expect(thread.post.myReaction, 'love');
    expect(thread.post.reactions['love'], 1);
    expect((await stu.react(su, post.id, null)).failureOrNull, isNull);

    // staff comments, student likes it, then reports it
    expect((await sec.addComment(au, 'post', post.id, 'staff says hi')).failureOrNull, isNull);
    thread = (await stu.getThread(su, post.id)).valueOrNull!;
    final c = thread.comments.firstWhere((x) => x.text == 'staff says hi');
    expect((await stu.likeComment(su, c.id)).failureOrNull, isNull);
    thread = (await stu.getThread(su, post.id)).valueOrNull!;
    final liked = thread.comments.firstWhere((x) => x.id == c.id);
    expect(liked.likes, 1);
    expect(liked.liked, isTrue);

    expect((await stu.report(su, 'comment', c.id, 'live reason')).failureOrNull, isNull);
    expect((await stu.report(su, 'comment', c.id, 'live reason')).failureOrNull, isNotNull); // duplicate
    final queue = (await sec.moderationReports(au, status: ReportStatus.pending)).valueOrNull!;
    final rep = queue.firstWhere((r) => r.targetId == c.id);
    expect(rep.excerpt, 'staff says hi');
    expect(rep.ownerId, au.id);

    expect((await sec.addNote(au, rep.id, 'checking')).failureOrNull, isNull);
    expect((await sec.review(au, rep.id, approve: true, removeContent: true, warnOwner: true, note: 'removed')).failureOrNull, isNull);
    final done = (await sec.moderationReports(au, status: ReportStatus.actioned)).valueOrNull!.firstWhere((r) => r.id == rep.id);
    expect(done.contentRemoved, isTrue);
    expect(done.userWarned, isTrue);
    expect(done.notes.length, 2);
    final log = (await sec.history(au)).valueOrNull!.where((e) => e.reportId == rep.id).map((e) => e.action).toSet();
    expect(log, containsAll(['removed', 'warned', 'noted', 'approved']));
    // students can't read the log
    expect((await stu.history(su)).failureOrNull, isNotNull);

    // blocking (always lifted again so the shared demo data stays reusable)
    expect((await stu.blockUser(su, au.id)).failureOrNull, isNull);
    try {
      expect((await stu.getFeed(su)).valueOrNull!.any((p) => p.author.id == au.id), isFalse);
    } finally {
      final unblocked = await sd.delete<Map<String, dynamic>>('community/blocks/${au.id}');
      expect(unblocked.data?['blocked'], isFalse);
    }
    expect((await stu.getFeed(su)).valueOrNull!.any((p) => p.author.id == au.id), isTrue, reason: 'feed restored after unblocking');
  });
}
