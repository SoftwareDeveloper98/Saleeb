@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/network/api_refresh_handler.dart';
import 'package:saleeb_app/core/network/dio_client.dart';
import 'package:saleeb_app/core/network/token_store.dart';
import 'package:saleeb_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:saleeb_app/features/org/data/remote_org_repository.dart';
import 'package:saleeb_app/features/org/domain/org_models.dart';
import 'package:saleeb_app/features/org/domain/org_repository.dart';

const _student = String.fromEnvironment('LIVE_USER');
const _staff = String.fromEnvironment('LIVE_STAFF');
const _pw = String.fromEnvironment('LIVE_PASSWORD');

Future<(Dio, RemoteOrgRepository, dynamic)> _login(String id) async {
  final tokens = InMemoryTokenStore();
  final dio = DioClient.create(tokenStore: tokens, refreshHandler: ApiRefreshHandler(tokens));
  final user = (await RemoteAuthRepository(dio, tokens).logIn(identifier: id, password: _pw)).valueOrNull!;
  return (dio, RemoteOrgRepository(dio), user);
}

void main() {
  test('live org: status, servant link, move with students, announce, audit, placement', skip: _student.isEmpty || _staff.isEmpty ? 'needs LIVE_* defines' : null, () async {
    final (_, stu, su) = await _login(_student);
    final (_, sec, au) = await _login(_staff);
    final fam = au.familyId as String;

    final suffix = DateTime.now().millisecondsSinceEpoch % 100000;
    final stage = (await sec.createStage(au, fam, 'Live stage $suffix')).valueOrNull!;
    await sec.tree(au, familyId: fam); // learn ids
    final g1 = (await sec.createGroup(au, stage, 'LG1 $suffix')).valueOrNull!;
    final g2 = (await sec.createGroup(au, stage, 'LG2 $suffix')).valueOrNull!;
    await sec.tree(au, familyId: fam);
    final servants = (await sec.candidates(au, familyId: fam, kind: OrgCandidateKind.servant)).valueOrNull!;
    final students = (await sec.candidates(au, familyId: fam, kind: OrgCandidateKind.student)).valueOrNull!;
    final sv = servants.first.person.id;
    final st = students.firstWhere((s) => s.person.id == su.id).person.id;

    expect((await sec.assignServant(au, g1, sv)).failureOrNull, isNull);
    expect((await sec.placeStudent(au, st, g1, servantId: sv)).failureOrNull, isNull);
    var node = (await sec.tree(au, familyId: fam)).valueOrNull!.single.stages.firstWhere((s) => s.stage.id == stage).groups.firstWhere((g) => g.group.id == g1);
    expect(node.servants.single.students.map((p) => p.id), [st]);
    expect(node.unassigned, isEmpty);

    // placement as the student
    final pl = (await stu.placement(su)).valueOrNull!;
    expect(pl.group, 'LG1 $suffix');
    expect(pl.servant, isNotNull);

    // move servant together with the student
    expect((await sec.moveServant(au, sv, g1, g2, withStudents: true)).failureOrNull, isNull);
    node = (await sec.tree(au, familyId: fam)).valueOrNull!.single.stages.firstWhere((s) => s.stage.id == stage).groups.firstWhere((g) => g.group.id == g2);
    expect(node.servants.single.students.map((p) => p.id), [st]);

    // announce reaches the student in that group
    final reached = (await sec.notify(au, audience: 'group:$g2', title: 'Live hello', body: 'x')).valueOrNull!;
    expect(reached, greaterThanOrEqualTo(1));
    expect((await stu.notify(su, audience: 'group:$g2', title: 'a', body: 'b')).failureOrNull, isNotNull);

    // status + audit
    expect((await sec.setGroupStatus(au, g2, OrgStatus.archived)).failureOrNull, isNull);
    expect((await sec.setStageStatus(au, stage, OrgStatus.inactive)).failureOrNull, isNull);
    final tree = (await sec.tree(au, familyId: fam)).valueOrNull!.single.stages.firstWhere((s) => s.stage.id == stage);
    expect(tree.stage.status, OrgStatus.inactive);
    expect(tree.groups.firstWhere((g) => g.group.id == g2).group.status, OrgStatus.archived);
    final log = (await sec.audit(au, familyId: fam)).valueOrNull!.map((e) => e.action).toSet();
    expect(log, containsAll(['stage.status', 'group.status', 'group.moveServant', 'org.notify']));
    expect((await stu.audit(su, familyId: fam)).failureOrNull, isNotNull);

    // unassigning the servant moves his student to the other group and clears the link
    expect((await sec.unassignServant(au, g2, sv, moveStudentsTo: g1)).failureOrNull, isNull);
    final after = (await sec.tree(au, familyId: fam)).valueOrNull!.single.stages.firstWhere((s) => s.stage.id == stage).groups.firstWhere((g) => g.group.id == g1);
    expect(after.unassigned.map((p) => p.id), [st]);
  });
}
