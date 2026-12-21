import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/performance/paging.dart';
import 'package:saleeb_app/features/accounts/data/remote_accounts_repository.dart';
import 'package:saleeb_app/features/accounts/data/remote_reset_repository.dart';
import 'package:saleeb_app/features/accounts/domain/account_models.dart';
import 'package:saleeb_app/features/accounts/domain/user_export.dart';
import 'package:saleeb_app/features/accounts/domain/user_profile.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _row(
  String id, {
  String role = 'student',
  String fullName = 'Student Name',
  String? familyId = 'fam-1',
  String familyName = 'St Mary',
  bool active = true,
  List<String> groups = const ['Group A'],
  String? phone = '01000000001',
  String? email,
}) => {
  'id': id,
  'accountId': 'ACC-$id',
  'fullName': fullName,
  'role': role,
  'active': active,
  'email': email,
  'phone': phone,
  'familyId': familyId,
  'familyName': familyName,
  'groupNames': groups,
  'mustChangePassword': false,
};

Map<String, Object?> _page(List<Map<String, Object?>> items, {bool hasNext = false, int? total}) => {
  'items': items,
  'hasNext': hasNext,
  'totalCount': total ?? items.length,
};

Map<String, Object?> _detail(String id, {String? nationalId, String role = 'student'}) => {
  'row': _row(id, role: role),
  'displayName': 'Display $id',
  'avatar': null,
  'birthDate': '2010-05-01T00:00:00Z',
  'nationalId': nationalId,
  'confessionFather': 'Fr. John',
  'confessionChurch': 'St Mary',
  'isDeacon': false,
  'bio': 'Quiet student',
  'fatherPhone': '01000000010',
  'motherPhone': '01000000011',
};

const _texts = ExportTexts(
  label: _label,
  role: _role,
  yesNo: _yesNo,
  area: _area,
  status: _status,
);

String _label(ExportField field) => field.name;
String _role(String id) => 'role:$id';
String _yesNo(bool v) => v ? 'yes' : 'no';
String _area(bool inside) => inside ? 'inside' : 'outside';
String _status(bool active) => active ? 'active' : 'inactive';

void main() {
  late FakeApi fake;

  setUp(() => fake = FakeApi());

  group('RemoteAccountsRepository listing', () {
    late RemoteAccountsRepository repo;
    setUp(() => repo = RemoteAccountsRepository(testDio(fake)));

    test('list walks every page and forwards the active query filters', () async {
      fake.json('GET', 'accounts', _page([_row('u1')], hasNext: true, total: 2));
      fake.json('GET', 'accounts', _page([_row('u2', role: 'servant', fullName: 'Servant')], total: 2));

      final result = await repo.list(adminUser, query: const AccountQuery(search: '  student ', role: UserRole.student, familyId: 'fam-1', groupId: 'g1', active: true));

      expect(result.isOk, isTrue);
      expect(result.valueOrNull!.map((r) => r.id), ['u1', 'u2']);
      expect(result.valueOrNull!.first.placement, 'Group A');
      final requests = fake.sent('GET', 'accounts');
      expect(requests, hasLength(2));
      expect(requests[0].queryParameters, {'page': 1, 'pageSize': 100, 'q': 'student', 'role': 'student', 'familyId': 'fam-1', 'groupId': 'g1', 'active': true});
      expect(requests[1].queryParameters['page'], 2);
    });

    test('list omits blank filters and accepts an empty page', () async {
      fake.json('GET', 'accounts', _page([]));
      final result = await repo.list(adminUser, query: const AccountQuery(search: '   '));
      expect(result.valueOrNull, isEmpty);
      expect(fake.last('GET', 'accounts').queryParameters, {'page': 1, 'pageSize': 100});
    });

    test('page maps the server page into a cursor PageResult', () async {
      fake.json('GET', 'accounts', _page([_row('u1'), _row('u2')], hasNext: true, total: 7));

      final result = await repo.page(adminUser, const AccountQuery(role: UserRole.servant), const PageRequest(size: 2, page: 3, query: 'mar'));

      final page = result.valueOrNull!;
      expect(page.items.map((r) => r.id), ['u1', 'u2']);
      expect(page.hasMore, isTrue);
      expect(page.nextCursor, '4');
      expect(page.total, 7);
      expect(fake.last('GET', 'accounts').queryParameters, {'page': 3, 'pageSize': 2, 'q': 'mar', 'role': 'servant'});
    });

    test('page continues from a cursor and reports the last page', () async {
      fake.json('GET', 'accounts', _page([_row('u5')], hasNext: false));

      final result = await repo.page(adminUser, const AccountQuery(), const PageRequest(cursor: '5'));

      final page = result.valueOrNull!;
      expect(page.hasMore, isFalse);
      expect(page.nextCursor, isNull);
      expect(fake.last('GET', 'accounts').queryParameters['page'], 5);
    });

    test('facets aggregates families, roles and the names present on account rows', () async {
      fake.json('GET', 'accounts', _page([
        _row('u1', role: 'student', familyId: 'fam-1', familyName: 'St Mary'),
        _row('u2', role: 'servant', familyId: 'fam-1', familyName: 'St Mary'),
      ]));

      final facets = (await repo.facets(adminUser, role: UserRole.servant)).valueOrNull!;

      expect(facets.families, {'fam-1': 'St Mary'});
      expect(facets.roles, {UserRole.student, UserRole.servant});
      expect(facets.groups, isEmpty);
      expect(fake.last('GET', 'accounts').queryParameters['role'], 'servant');
    });

    test('options loads families, stages, groups, servants and scopes roles per actor', () async {
      fake.json('GET', 'families', _page([{'id': 'fam-1', 'name': 'St Mary'}]));
      fake.json('GET', 'families/fam-1/stages', [
        {'id': 'st-1', 'name': 'Primary'},
      ]);
      fake.json('GET', 'families/fam-1/groups', _page([{'id': 'g-1', 'name': 'Group A', 'stageId': 'st-1'}]));
      fake.json('GET', 'accounts', _page([_row('sv-1', role: 'servant', fullName: 'Servant One', familyId: 'fam-1')]));

      final secretaryOptions = (await repo.options(staffUser)).valueOrNull!;

      expect(secretaryOptions.roles, [UserRole.assistantSecretary, UserRole.servant, UserRole.student]);
      expect(secretaryOptions.families.single.label, 'St Mary');
      expect(secretaryOptions.stages.single.parentId, 'fam-1');
      expect(secretaryOptions.groups.single.parentId, 'st-1');
      expect(secretaryOptions.groups.single.extra, ['fam-1']);
      expect(secretaryOptions.servants.single.id, 'sv-1');
      expect(secretaryOptions.fixedFamilyId, 'fam-1');
      expect(secretaryOptions.fixedServantId, isNull);
    });

    test('options for a servant fixes both family and servant and offers only students', () async {
      const servant = AppUser(id: 'sv-1', role: UserRole.servant, fullName: 'Servant', displayName: 'Servant', familyId: 'fam-1');
      fake.json('GET', 'families', _page([{'id': 'fam-1', 'name': 'St Mary'}, {'id': 'fam-2', 'name': 'Other'}]));
      fake.json('GET', 'families/fam-1/stages', []);
      fake.json('GET', 'families/fam-1/groups', _page([]));
      fake.json('GET', 'families/fam-2/stages', []);
      fake.json('GET', 'families/fam-2/groups', _page([]));
      fake.json('GET', 'accounts', _page([]));

      final options = (await repo.options(servant)).valueOrNull!;

      expect(options.roles, [UserRole.student]);
      expect(options.families.single.id, 'fam-1');
      expect(options.fixedFamilyId, 'fam-1');
      expect(options.fixedServantId, 'sv-1');
    });

    test('a server error becomes Err with the mapped failure', () async {
      fake.problem('GET', 'accounts', 403, 'forbidden');
      final result = await repo.list(adminUser);
      expect(result.failureOrNull, isA<UnauthorizedFailure>());
    });

    test('history formats the audit trail and strips the account. prefix', () async {
      fake.json('GET', 'accounts/history', [
        {
          'id': 'h1',
          'at': '2026-12-19T09:00:00Z',
          'action': 'account.created',
          'targetName': 'New Student',
          'targetAccountId': 'STU-0003',
          'targetRole': 'student',
          'actorName': 'Admin',
          'detail': 'created',
        },
      ]);

      final entries = (await repo.history(adminUser)).valueOrNull!;

      expect(entries.single.action, 'created');
      expect(entries.single.createdUserName, 'New Student');
      expect(entries.single.createdRole, UserRole.student);
      expect(entries.single.byName, 'Admin');
      expect(entries.single.at, DateTime.utc(2026, 12, 19, 9));
    });
  });

  group('RemoteAccountsRepository mutations', () {
    late RemoteAccountsRepository repo;
    setUp(() => repo = RemoteAccountsRepository(testDio(fake)));

    test('create trims the draft, maps the reply and notifies listeners', () async {
      var notified = 0;
      repo.changes.addListener(() => notified++);
      fake.json('POST', 'accounts', {
        'id': 'u-new',
        'accountId': 'STU-0042',
        'fullName': 'New Student',
        'role': 'student',
        'loginIdentifiers': ['STU-0042', '01000000042'],
        'generatedPassword': 'Temp#1234',
      });

      final created = (await repo.create(adminUser, const AccountDraft(
        role: UserRole.student,
        fullName: '  New Student ',
        phone: ' 01000000042 ',
        email: ' ',
        accountId: '',
        password: '',
        groupId: 'g-1',
        groupIds: ['g-1', 'g-2'],
      ))).valueOrNull!;

      expect(created.id, 'u-new');
      expect(created.role, UserRole.student);
      expect(created.loginIdentifiers, ['STU-0042', '01000000042']);
      expect(created.initialPassword, 'Temp#1234');
      expect(notified, 1);
      final body = FakeApi.bodyOf(fake.last('POST', 'accounts'));
      expect(body['fullName'], 'New Student');
      expect(body['phone'], '01000000042');
      expect(body['email'], isNull);
      expect(body['accountId'], isNull);
      expect(body['password'], isNull);
      expect(body['familyId'], isNull);
      expect(body['groupId'], 'g-1');
      expect(body['groupIds'], ['g-1', 'g-2']);
      expect(body['active'], isTrue);
    });

    test('create maps known duplicate business codes to field validation failures', () async {
      fake.problem('POST', 'accounts', 409, 'duplicate_phone');
      final phone = await repo.create(adminUser, const AccountDraft(role: UserRole.student, fullName: 'A', phone: '1'));

      expect(phone.failureOrNull, const ValidationFailure('accounts.err.phone'));

      fake.routes.clear();
      fake.problem('POST', 'accounts', 409, 'duplicate_email');
      final email = await repo.create(adminUser, const AccountDraft(role: UserRole.student, fullName: 'A'));
      expect(email.failureOrNull, const ValidationFailure('accounts.err.email'));

      fake.routes.clear();
      fake.problem('POST', 'accounts', 409, 'duplicate_account_id');
      final account = await repo.create(adminUser, const AccountDraft(role: UserRole.student, fullName: 'A'));
      expect(account.failureOrNull, const ValidationFailure('accounts.err.accountId'));
    });

    test('details maps the profile and capability flags', () async {
      fake.json('GET', 'accounts/u-9', _detail('u-9', nationalId: '29001011234567'));

      final details = (await repo.details(staffUser, 'u-9')).valueOrNull!;

      expect(details.row.fullName, 'Student Name');
      expect(details.profile.confessionFather, 'Fr. John');
      expect(details.profile.notes, 'Quiet student');
      expect(details.profile.fatherPhone, '01000000010');
      expect(details.profile.birthDate, DateTime.utc(2010, 5, 1));
      expect(details.isSelf, isFalse);
      expect(details.canEditSensitive, isTrue);
      expect(details.canViewNationalId, isTrue);
      expect(details.canSetStatus, isTrue);
    });

    test('details marks the actor viewing themselves as self and without sensitive view', () async {
      fake.json('GET', 'accounts/${studentUser.id}', _detail(studentUser.id));

      final details = (await repo.details(studentUser, studentUser.id)).valueOrNull!;

      expect(details.isSelf, isTrue);
      expect(details.canEditSensitive, isFalse);
      expect(details.canViewNationalId, isFalse);
      expect(details.canSetStatus, isFalse);
    });

    test('updateProfile merges unchanged values from the current record before PUT', () async {
      fake.json('GET', 'accounts/u-9', _detail('u-9'));
      fake.noContent('PUT', 'accounts/u-9');

      final result = await repo.updateProfile(
        staffUser,
        'u-9',
        const UserProfile(
          userId: 'u-9',
          fullName: 'Updated Name',
          phone: '',
          nationalId: '',
          confessionFather: 'Fr. Mark',
          isDeacon: true,
        ),
      );

      expect(result.isOk, isTrue);
      final body = FakeApi.bodyOf(fake.last('PUT', 'accounts/u-9'));
      expect(body['fullName'], 'Updated Name');
      expect(body['phone'], '01000000001');
      expect(body['nationalId'], isNull);
      expect(body['birthDate'], '2010-05-01T00:00:00Z');
      expect(body['confessionFather'], 'Fr. Mark');
      expect(body['isDeacon'], isTrue);
      expect(body['bio'], '');
      expect(body['displayName'], 'Display u-9');
    });

    test('update keeps current values for omitted arguments', () async {
      fake.json('GET', 'accounts/u-9', _detail('u-9'));
      fake.noContent('PUT', 'accounts/u-9');

      final result = await repo.update(staffUser, 'u-9', email: 'new@example.com');

      expect(result.isOk, isTrue);
      final body = FakeApi.bodyOf(fake.last('PUT', 'accounts/u-9'));
      expect(body['fullName'], 'Student Name');
      expect(body['email'], 'new@example.com');
      expect(body['phone'], '01000000001');
    });

    test('setActive sends the status flag and bumps changes', () async {
      var notified = 0;
      repo.changes.addListener(() => notified++);
      fake.noContent('PUT', 'accounts/u-9/status');

      final result = await repo.setActive(adminUser, 'u-9', active: false);

      expect(result.isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('PUT', 'accounts/u-9/status')), {'active': false});
      expect(notified, 1);
    });

    test('setActiveMany updates every id and stops at the first failure', () async {
      fake.noContent('PUT', 'accounts/u1/status');
      fake.problem('PUT', 'accounts/u2/status', 403, 'forbidden');
      fake.noContent('PUT', 'accounts/u3/status');

      final failed = await repo.setActiveMany(adminUser, ['u1', 'u2', 'u3'], active: false);

      expect(failed.failureOrNull, isA<UnauthorizedFailure>());
      expect(fake.sent('PUT', 'accounts/u1/status'), hasLength(1));
      expect(fake.sent('PUT', 'accounts/u2/status'), hasLength(1));
      expect(fake.sent('PUT', 'accounts/u3/status'), isEmpty);

      fake.routes.clear();
      fake.noContent('PUT', 'accounts/u1/status');
      fake.noContent('PUT', 'accounts/u2/status');
      final ok = await repo.setActiveMany(adminUser, ['u1', 'u2'], active: true);
      expect(ok.isOk, isTrue);
    });

    test('reassignStudents posts the student list and group', () async {
      fake.noContent('POST', 'accounts/reassign');

      final result = await repo.reassignStudents(adminUser, ['u1', 'u2'], groupId: 'g-9', servantId: 'sv-1');

      expect(result.isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'accounts/reassign')), {
        'studentIds': ['u1', 'u2'],
        'groupId': 'g-9',
      });
    });

    test('export rejects an empty selection without calling the API', () async {
      final result = await repo.export(adminUser, const [], ExportFormat.table, texts: _texts);
      expect(result.failureOrNull, const ValidationFailure('prof.err.nothingSelected'));
      expect(fake.requests, isEmpty);
    });

    test('export loads each account, logs the copy with the sensitive flag and builds the text', () async {
      fake.json('GET', 'accounts/u1', _detail('u1', nationalId: '29001011234567'));
      fake.json('GET', 'accounts/u2', _detail('u2', role: 'servant'));
      fake.noContent('POST', 'accounts/copy-log');

      final result = await repo.export(staffUser, ['u1', 'u2', 'u1'], ExportFormat.profiles, texts: _texts);

      final out = result.valueOrNull!;
      expect(out.count, 2);
      expect(out.includesSensitive, isTrue);
      expect(out.text, contains('Student Name'));
      expect(out.text, contains('29001011234567'));
      expect(FakeApi.bodyOf(fake.last('POST', 'accounts/copy-log')), {
        'ids': ['u1', 'u2'],
        'format': 'profiles',
        'sensitive': true,
      });
      expect(fake.sent('POST', 'accounts/copy-log'), hasLength(1));
    });

    test('export stops and returns the failure when a detail cannot be loaded', () async {
      fake.json('GET', 'accounts/u1', _detail('u1'));
      fake.problem('GET', 'accounts/u2', 404, 'not_found');

      final result = await repo.export(staffUser, ['u1', 'u2'], ExportFormat.table, texts: _texts);

      expect(result.failureOrNull, isA<NotFoundFailure>());
      expect(fake.sent('POST', 'accounts/copy-log'), isEmpty);
    });
  });

  group('RemoteResetRepository', () {
    late RemoteResetRepository repo;
    setUp(() => repo = RemoteResetRepository(testDio(fake)));

    Map<String, Object?> request(String id, {String status = 'pending'}) => {
      'id': id,
      'targetUserId': 'u-1',
      'targetName': 'Mina Samir',
      'targetAccountId': 'STU-0001',
      'targetRole': 'student',
      'status': status,
      'requestedAt': '2026-12-19T08:00:00Z',
      'identifierType': 'phone',
      'familyName': 'St Mary',
      'managerNames': ['Secretary One'],
      'notes': [
        {'at': '2026-12-19T08:30:00Z', 'byName': 'Secretary One', 'text': 'Called the family'},
      ],
      'canProcess': true,
      'expiresAt': '2026-12-20T08:00:00Z',
    };

    test('submit posts the identifier and student mode', () async {
      fake.noContent('POST', 'password-resets');
      final result = await repo.submit(identifier: '01000000001', studentMode: true);
      expect(result.isOk, isTrue);
      expect(FakeApi.bodyOf(fake.last('POST', 'password-resets')), {'identifier': '01000000001', 'studentMode': true});
    });

    test('list sends only the supplied filters and maps the request fields', () async {
      fake.json('GET', 'password-resets', [request('r1')]);

      final rows = (await repo.list(staffUser, status: ResetStatus.pending, query: 'mina')).valueOrNull!;

      expect(fake.last('GET', 'password-resets').queryParameters, {'status': 'pending', 'q': 'mina'});
      final r = rows.single;
      expect(r.id, 'r1');
      expect(r.targetName, 'Mina Samir');
      expect(r.targetRole, UserRole.student);
      expect(r.requestedAt, DateTime.utc(2026, 12, 19, 8));
      expect(r.managerNames, ['Secretary One']);
      expect(r.notes.single.text, 'Called the family');
      expect(r.canProcess, isTrue);
      expect(r.expiresAt, DateTime.utc(2026, 12, 20, 8));

      fake.routes.clear();
      fake.json('GET', 'password-resets', []);
      await repo.list(staffUser);
      expect(fake.last('GET', 'password-resets').queryParameters, isEmpty);
    });

    test('detail and pendingCount read their endpoints', () async {
      fake.json('GET', 'password-resets/r1', request('r1', status: 'inReview'));
      final detail = (await repo.detail(staffUser, 'r1')).valueOrNull!;
      expect(detail.status, ResetStatus.inReview);

      fake.json('GET', 'password-resets/pending-count', {'count': 4});
      expect((await repo.pendingCount(staffUser)).valueOrNull, 4);
    });

    test('workflow actions hit their endpoints with the right payloads and bump changes', () async {
      var notified = 0;
      repo.changes.addListener(() => notified++);

      fake.noContent('POST', 'password-resets/r1/review');
      fake.noContent('POST', 'password-resets/r1/approve');
      fake.noContent('POST', 'password-resets/r1/reject');
      fake.noContent('POST', 'password-resets/r1/set-password');
      fake.noContent('POST', 'password-resets/r1/notes');
      fake.noContent('POST', 'password-resets/r1/cancel');
      fake.json('POST', 'password-resets/r1/temporary', {'password': 'Tmp#9988'});

      expect((await repo.startReview(staffUser, 'r1')).isOk, isTrue);
      expect((await repo.approve(staffUser, 'r1')).isOk, isTrue);
      expect((await repo.reject(staffUser, 'r1', note: 'not the owner')).isOk, isTrue);
      expect((await repo.setPassword(staffUser, 'r1', 'NewPass#1')).isOk, isTrue);
      expect((await repo.addNote(staffUser, 'r1', 'called again')).isOk, isTrue);
      expect((await repo.cancel(staffUser, 'r1')).isOk, isTrue);
      expect((await repo.generateTemporary(staffUser, 'r1')).valueOrNull, 'Tmp#9988');

      expect(fake.last('POST', 'password-resets/r1/reject').data, {'note': 'not the owner'});
      expect(fake.last('POST', 'password-resets/r1/set-password').data, {'password': 'NewPass#1'});
      expect(fake.last('POST', 'password-resets/r1/notes').data, {'text': 'called again'});
      expect(fake.sent('POST', 'password-resets/r1/review'), hasLength(1));
      expect(notified, 7);
    });

    test('history maps audit rows onto the request id', () async {
      fake.json('GET', 'password-resets/r1/history', [
        {'id': 'a1', 'actorName': 'Secretary One', 'action': 'submitted', 'at': '2026-12-19T08:00:00Z', 'detail': 'via phone'},
      ]);

      final entries = (await repo.history(staffUser, 'r1')).valueOrNull!;

      expect(entries.single.requestId, 'r1');
      expect(entries.single.actorName, 'Secretary One');
      expect(entries.single.action, 'submitted');
      expect(entries.single.detail, 'via phone');
    });

    test('server problems surface as failures', () async {
      fake.problem('POST', 'password-resets', 429, 'rate_limited');
      expect((await repo.submit(identifier: 'x', studentMode: false)).isErr, isTrue);

      fake.problem('POST', 'password-resets/r1/approve', 403, 'forbidden');
      expect((await repo.approve(staffUser, 'r1')).failureOrNull, isA<UnauthorizedFailure>());

      fake.problem('POST', 'password-resets/r1/temporary', 404, 'not_found');
      expect((await repo.generateTemporary(staffUser, 'r1')).failureOrNull, isA<NotFoundFailure>());
    });
  });
}
