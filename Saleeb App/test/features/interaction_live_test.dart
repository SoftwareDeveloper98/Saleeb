@Tags(['live'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/community/data/remote_interaction_repository.dart';
import 'package:saleeb_app/features/community/domain/interaction_core.dart';
import 'package:dio/dio.dart';

const _student = String.fromEnvironment('LIVE_USER');
const _staff = String.fromEnvironment('LIVE_STAFF');
const _pw = String.fromEnvironment('LIVE_PASSWORD');

Future<(Dio, RemoteInteractionRepository, dynamic)> _login(String id) async {
  final tokens = InMemoryTokenStore();
  final dio = DioClient.create(tokenStore: tokens, refreshHandler: ApiRefreshHandler(tokens));
  final user = (await RemoteAuthRepository(dio, tokens).logIn(identifier: id, password: _pw)).valueOrNull!;
  return (dio, RemoteInteractionRepository(dio, () => user.familyId), user);
}

void main() {
  test('live interaction: seeded comments, reactions, save, predefined comment, templates, publishing + audit', skip: _student.isEmpty || _staff.isEmpty ? 'needs LIVE_* defines' : null, () async {
    final (ds, stu, su) = await _login(_student);
    final (dm, sec, au) = await _login(_staff);
    final fam = su.familyId as String;

    // seeded categories/templates come from the backend
    final cats = (await sec.categories(au, fam)).valueOrNull!;
    expect(cats, isNotEmpty);
    final posts = (await ds.get<Map<String, dynamic>>('families/$fam/community/posts', queryParameters: {'pageSize': 5})).data!['items'] as List;
    final postId = '${(posts.first as Map)['id']}';

    // student: choices, predefined comment with a frozen snapshot, comment list
    final choices = (await stu.choices(su, ContentKind.community, postId)).valueOrNull!;
    expect(choices, isNotEmpty);
    final tpl = choices.first.comments.first;
    final sent = (await stu.submitPredefined(su, ContentKind.community, postId, tpl.id)).valueOrNull!;
    expect(sent.textEn, contains(tpl.textEn));
    final page = (await stu.commentsPage(su, ContentKind.community, postId, const PageRequest(page: 1, size: 50))).valueOrNull!;
    expect(page.items.any((c) => c.id == sent.id && c.predefinedId == tpl.id), isTrue);
    expect((await stu.removeComment(su, sent.id)).failureOrNull, isNull);

    // reactions + save
    final rx = (await stu.reactionCatalog(su, ContentKind.community)).valueOrNull!;
    expect(rx.map((r) => r.id), contains('love'));
    expect((await stu.react(su, ContentKind.community, postId, 'love')).failureOrNull, isNull);
    expect((await stu.react(su, ContentKind.community, postId, null)).failureOrNull, isNull);
    expect((await stu.toggleSave(su, ContentKind.community, postId)).valueOrNull, isTrue);
    expect((await stu.saved(su)).valueOrNull!.any((s) => s.contentId == postId), isTrue);
    expect((await stu.toggleSave(su, ContentKind.community, postId)).valueOrNull, isFalse);
    // reels are not on the API yet: an honest failure
    expect((await stu.toggleSave(su, ContentKind.reel, 'ffffffff-ffff-ffff-ffff-ffffffffffff')).isErr, isTrue);

    // staff manage a category + template
    final suffix = DateTime.now().millisecondsSinceEpoch;
    expect((await sec.saveCategory(au, CommentCategory(id: '', familyId: fam, nameAr: 'تجربة', nameEn: 'Live $suffix', emoji: '🧪'))).failureOrNull, isNull);
    final cat = (await sec.categories(au, fam)).valueOrNull!.firstWhere((c) => c.nameEn == 'Live $suffix');
    expect((await sec.saveTemplate(au, PredefinedComment(id: '', familyId: fam, categoryId: cat.id, textAr: 'نص', textEn: 'Live text'))).failureOrNull, isNull);
    expect((await sec.previewChoices(au, fam, ContentKind.community)).valueOrNull!.any((c) => c.category.id == cat.id), isTrue);
    expect((await stu.saveCategory(su, cat)).isErr, isTrue, reason: 'a student may not manage categories');
    expect((await sec.deleteCategory(au, fam, cat.id)).failureOrNull, isNull);

    // settings + publishing
    final cfg = (await stu.settings(su)).valueOrNull!;
    expect(cfg.communityReact, isTrue);
    final nextShare = !cfg.communityShare;
    expect((await sec.saveSettings(au, cfg.copyWith(communityShare: nextShare))).failureOrNull, isNull);
    // Each signed-in repository caches settings reads for 45s; read the saved
    // values through a fresh student repository as another device would.
    expect((await RemoteInteractionRepository(ds, () => su.familyId).settings(su)).valueOrNull!.communityShare, nextShare);
    expect((await sec.saveSettings(au, cfg)).failureOrNull, isNull);
    expect((await RemoteInteractionRepository(ds, () => su.familyId).settings(su)).valueOrNull!.communityShare, cfg.communityShare);
    final students = (await sec.publishStudents(au, fam)).valueOrNull!;
    final me = students.firstWhere((s) => s.id == su.id);
    expect((await sec.setStudentPublishing(au, familyId: fam, studentId: su.id, reels: !me.reels)).failureOrNull, isNull);
    expect((await sec.publishStudents(au, fam)).valueOrNull!.firstWhere((s) => s.id == su.id).reels, !me.reels);
    await sec.setStudentPublishing(au, familyId: fam, studentId: su.id, reels: me.reels);
    final audit = (await sec.publishingAudit(au, fam)).valueOrNull!;
    expect(audit.any((a) => a.studentId == su.id && a.permission == 'reels'), isTrue);
    expect((await sec.familyPublishingDefault(au, fam)).failureOrNull, isNull);
  });
}
