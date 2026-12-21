import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/my_account/data/remote_my_account_repository.dart';
import 'package:saleeb_app/features/my_account/domain/my_account_core.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _profileJson({String? familyId = 'fam-1'}) => {
  'id': 'stu-1',
  'familyId': familyId,
  'fullName': 'Mina Samir',
  'displayName': 'Mina',
  'avatar': '/a.png',
  'bio': 'Loves singing',
  'birthDate': '2012-05-06T00:00:00Z',
  'familyName': 'St Mary',
  'stageName': 'Preparatory',
  'groupName': 'Grade 7',
  'confessionFather': 'Fr. Bishoy',
  'confessionChurch': 'St Mary',
  'talents': ['singing', 'drawing'],
  'friendCount': 12,
};

Map<String, Object?> _layoutJson({
  String familyId = 'fam-1',
  String status = 'published',
  bool wallet = false,
  List<String> editable = const ['bio', 'fullName'],
}) => {
  'familyId': familyId,
  'status': status,
  'sections': [
    {'id': 'basicInformation', 'visible': true},
    {'id': 'talents', 'visible': true},
    {'id': 'walletBalance', 'visible': wallet},
  ],
  'bioMaxLength': 200,
  'walletTransactions': false,
  'basicFields': ['fullName', 'family'],
  'editable': editable,
  'talents': [
    {'id': 'singing', 'nameAr': '', 'nameEn': 'Singing', 'active': true},
  ],
  'publishedAt': '2026-12-19T10:00:00Z',
  'updatedBy': 'admin-1',
  'version': 3,
};

void main() {
  late FakeApi fake;
  late RemoteMyAccountRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteMyAccountRepository(testDio(fake));
  });

  group('myAccount', () {
    test('maps the profile and the published family layout', () async {
      fake.json('GET', 'me/profile', _profileJson());
      fake.json('GET', 'families/fam-1/profile-layout', {'layout': _layoutJson()});

      final view = (await repo.myAccount(studentUser)).valueOrNull!;

      expect(view.studentId, 'stu-1');
      expect(view.familyId, 'fam-1');
      expect(view.fullName, 'Mina Samir');
      expect(view.displayName, 'Mina');
      expect(view.avatar, '/a.png');
      expect(view.bio, 'Loves singing');
      expect(view.birthDate, DateTime.utc(2012, 5, 6));
      expect(view.familyName, 'St Mary');
      expect(view.stageName, 'Preparatory');
      expect(view.groupName, 'Grade 7');
      expect(view.confessionFather, 'Fr. Bishoy');
      expect(view.confessionChurch, 'St Mary');
      expect(view.talents, ['singing', 'drawing']);
      expect(view.friendCount, 12);
      expect(view.layout.familyId, 'fam-1');
      expect(view.layout.status, LayoutStatus.published);
      expect(view.layout.bioMaxLength, 200);
      expect(view.layout.version, 3);
      expect(view.layout.updatedBy, 'admin-1');
      expect(view.layout.visibleSections, [ProfileSection.basicInfo, ProfileSection.talents]);
      expect(view.layout.talents.single.nameEn, 'Singing');
      expect(view.canEdit(AccountField.bio), isTrue);
      expect(view.canEdit(AccountField.birthDate), isFalse);
    });

    test('falls back to the viewer family, empty optional fields and default layout', () async {
      fake.json('GET', 'me/profile', {
        'id': 'stu-2',
        'fullName': 'John',
        'displayName': 'John',
        'friendCount': 0,
      });
      fake.json('GET', 'families/fam-1/profile-layout', {'layout': null});

      final view = (await repo.myAccount(studentUser)).valueOrNull!;

      expect(view.familyId, 'fam-1');
      expect(view.avatar, isNull);
      expect(view.bio, '');
      expect(view.birthDate, isNull);
      expect(view.familyName, '');
      expect(view.confessionFather, '');
      expect(view.talents, isEmpty);
      expect(view.layout.status, LayoutStatus.published);
      expect(view.layout.visibleSections, isNot(contains(ProfileSection.offers)));
      expect(view.layout.visibleSections, contains(ProfileSection.basicInfo));
    });

    test('errors on the profile or layout request surface as failures', () async {
      fake.problem('GET', 'me/profile', 403, 'forbidden');
      expect((await repo.myAccount(studentUser)).failureOrNull, isA<UnauthorizedFailure>());

      fake.routes.clear();
      fake.json('GET', 'me/profile', _profileJson());
      fake.problem('GET', 'families/fam-1/profile-layout', 404, 'not_found');
      expect((await repo.myAccount(studentUser)).failureOrNull, isA<NotFoundFailure>());
    });
  });

  group('updateProfile', () {
    test('rejects empty changes and protected or unknown fields locally', () async {
      final empty = await repo.updateProfile(studentUser, const {});
      expect(empty.failureOrNull, const ValidationFailure('acct.err.nothing'));

      for (final key in ['familyId', 'role', 'points', 'phone', 'communityCanPublish', 'notAField']) {
        final result = await repo.updateProfile(studentUser, {key: 'x'});
        expect(result.failureOrNull, const ValidationFailure('acct.err.protected'), reason: key);
      }
      expect(fake.requests, isEmpty);
    });

    test('sends only mapped fields and re-reads the account', () async {
      fake.noContent('PUT', 'me/profile');
      fake.json('GET', 'me/profile', _profileJson());
      fake.json('GET', 'families/fam-1/profile-layout', {'layout': _layoutJson()});

      final result = await repo.updateProfile(studentUser, {
        AccountField.fullName: 'Mina S.',
        AccountField.bio: 'New bio',
        AccountField.birthDate: DateTime.utc(2012, 5, 7),
        AccountField.confessionFather: 'Fr. John',
        AccountField.confessionChurch: 'St Mark',
        AccountField.talents: ['singing'],
        AccountField.picture: '/new.png',
      });

      expect(result.isOk, isTrue);
      final body = FakeApi.bodyOf(fake.last('PUT', 'me/profile'));
      expect(body.keys.toSet(), {'fullName', 'bio', 'birthDate', 'confessionFather', 'confessionChurch', 'talents', 'avatar'});
      expect(body['fullName'], 'Mina S.');
      expect(body['bio'], 'New bio');
      expect(body['birthDate'], DateTime.utc(2012, 5, 7).toIso8601String());
      expect(body['confessionFather'], 'Fr. John');
      expect(body['confessionChurch'], 'St Mark');
      expect(body['talents'], ['singing']);
      expect(body['avatar'], '/new.png');
      expect(result.valueOrNull!.studentId, 'stu-1');
      expect(fake.sent('GET', 'me/profile'), hasLength(1));
    });

    test('accepts string birth dates and empty picture clears the avatar', () async {
      fake.noContent('PUT', 'me/profile');
      fake.json('GET', 'me/profile', _profileJson());
      fake.json('GET', 'families/fam-1/profile-layout', {'layout': _layoutJson()});

      final result = await repo.updateProfile(studentUser, {
        AccountField.birthDate: '2011-01-02T00:00:00.000Z',
        AccountField.picture: null,
      });

      expect(result.isOk, isTrue);
      final body = FakeApi.bodyOf(fake.last('PUT', 'me/profile'));
      expect(body.keys.toSet(), {'birthDate', 'avatar'});
      expect(body['birthDate'], '2011-01-02T00:00:00.000Z');
      expect(body['avatar'], '');
    });

    test('server errors are returned and skip the follow-up read', () async {
      fake.problem('PUT', 'me/profile', 400, 'validation_failed', errors: {
        'bio': ['Too long'],
      });

      final result = await repo.updateProfile(studentUser, {AccountField.bio: 'x'});

      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(fake.sent('GET', 'me/profile'), isEmpty);
    });
  });

  group('managedFamilies', () {
    test('maps family ids and names with pageSize 100', () async {
      fake.json('GET', 'families', {
        'items': [
          {'id': 'fam-1', 'name': 'St Mary'},
          {'id': 'fam-2', 'name': 'St Mark'},
        ],
        'hasNext': false,
      });

      final families = await repo.managedFamilies(staffUser);

      expect(families, [(id: 'fam-1', name: 'St Mary'), (id: 'fam-2', name: 'St Mark')]);
      expect(fake.last('GET', 'families').queryParameters, {'pageSize': 100});
    });

    test('swallows failures into an empty list', () async {
      fake.problem('GET', 'families', 403, 'forbidden');
      expect(await repo.managedFamilies(staffUser), isEmpty);
    });
  });

  group('layouts and drafts', () {
    test('layouts returns the published layout and null draft when the draft matches', () async {
      fake.json('GET', 'families/fam-1/profile-layout', {'layout': _layoutJson()});
      fake.json('GET', 'families/fam-1/profile-layout/draft', {'layout': _layoutJson(status: 'draft')});

      final pair = (await repo.layouts(staffUser, 'fam-1')).valueOrNull!;

      expect(pair.published.status, LayoutStatus.published);
      expect(pair.draft, isNull);
      expect(pair.working.status, LayoutStatus.draft);
      expect(pair.working.familyId, 'fam-1');
    });

    test('layouts returns a differing draft', () async {
      fake.json('GET', 'families/fam-1/profile-layout', {'layout': _layoutJson()});
      fake.json('GET', 'families/fam-1/profile-layout/draft', {
        'layout': _layoutJson(status: 'draft', wallet: true),
      });

      final pair = (await repo.layouts(staffUser, 'fam-1')).valueOrNull!;

      expect(pair.draft, isNotNull);
      expect(pair.draft!.status, LayoutStatus.draft);
      expect(pair.draft!.shows(ProfileSection.wallet), isTrue);
      expect(pair.published.shows(ProfileSection.wallet), isFalse);
    });

    test('layouts builds the default draft when the server has none', () async {
      fake.json('GET', 'families/fam-1/profile-layout', {'layout': null});
      fake.on('GET', 'families/fam-1/profile-layout/draft', (_) => FakeApi.jsonBody({'layout': null}));

      final pair = (await repo.layouts(staffUser, 'fam-1')).valueOrNull!;

      expect(pair.published.status, LayoutStatus.published);
      expect(pair.draft, isNull);
      expect(pair.published.visibleSections, contains(ProfileSection.basicInfo));
    });

    test('saveDraft wraps the layout, publish posts, discard deletes', () async {
      fake.noContent('PUT', 'families/fam-1/profile-layout/draft');
      fake.noContent('POST', 'families/fam-1/profile-layout/publish');
      fake.noContent('DELETE', 'families/fam-1/profile-layout/draft');

      final draft = ProfileLayout.defaults('fam-1').copyWith(status: LayoutStatus.draft);

      expect((await repo.saveDraft(staffUser, draft)).isOk, isTrue);
      final body = FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/profile-layout/draft'));
      expect(body.keys, ['layout']);
      expect((body['layout'] as Map)['familyId'], 'fam-1');
      expect((body['layout'] as Map)['status'], 'draft');

      expect((await repo.publish(staffUser, 'fam-1')).isOk, isTrue);
      expect(fake.sent('POST', 'families/fam-1/profile-layout/publish'), hasLength(1));

      expect((await repo.discardDraft(staffUser, 'fam-1')).isOk, isTrue);
      expect(fake.sent('DELETE', 'families/fam-1/profile-layout/draft'), hasLength(1));
    });

    test('restoreDefault saves the built-in defaults as the draft', () async {
      fake.noContent('PUT', 'families/fam-1/profile-layout/draft');

      final result = await repo.restoreDefault(staffUser, 'fam-1');

      expect(result.isOk, isTrue);
      final layout = FakeApi.bodyOf(fake.last('PUT', 'families/fam-1/profile-layout/draft'))['layout'] as Map;
      expect(layout['status'], 'draft');
      expect(layout['bioMaxLength'], 150);
      expect((layout['editable'] as List).toSet(), AccountField.defaults);
    });

    test('layout errors map to failures', () async {
      fake.problem('PUT', 'families/fam-1/profile-layout/draft', 400, 'validation_failed');
      expect((await repo.saveDraft(staffUser, ProfileLayout.defaults('fam-1'))).failureOrNull, isA<ValidationFailure>());

      fake.problem('POST', 'families/fam-1/profile-layout/publish', 403, 'forbidden');
      expect((await repo.publish(staffUser, 'fam-1')).failureOrNull, isA<UnauthorizedFailure>());

      fake.problem('DELETE', 'families/fam-1/profile-layout/draft', 404, 'not_found');
      expect((await repo.discardDraft(staffUser, 'fam-1')).failureOrNull, isA<NotFoundFailure>());

      fake.problem('GET', 'families/fam-1/profile-layout/draft', 500, 'server_error');
      fake.json('GET', 'families/fam-1/profile-layout', {'layout': _layoutJson()});
      expect((await repo.layouts(staffUser, 'fam-1')).failureOrNull, isA<UnexpectedFailure>());
    });
  });
}

