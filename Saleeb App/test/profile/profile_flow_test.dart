import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/profile/data/remote_profile_repository.dart';
import 'package:saleeb_app/features/profile/domain/entities/student_profile.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _me({
  Object? familyId = 'fam-1',
  String? confessionFather = 'Fr. Bishoy',
  List<Object?> talents = const ['reading', 'service'],
  Object? birthDate = '2012-05-01',
}) => {
  'id': studentUser.id,
  'fullName': 'Mina Samir',
  'displayName': 'Mina',
  'phone': '01000000011',
  'familyId': familyId,
  'familyName': 'St Mary',
  'stageName': 'Preparatory',
  'groupName': 'Grade 7 A',
  'avatar': '/a.png',
  'birthDate': birthDate,
  'confessionFather': confessionFather,
  'talents': talents,
};

void main() {
  late FakeApi fake;
  late RemoteProfileRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteProfileRepository(testDio(fake), () => studentUser.id);
  });

  test('getProfile maps the signed-in student, points and achievements', () async {
    fake.json('GET', 'me/profile', _me());
    fake.json('GET', 'families/fam-1/gamification/me/overview', {'totalPoints': 145});
    fake.json('GET', 'families/fam-1/gamification/achievements', [
      {'id': 'a1', 'titleAr': 'Reader', 'titleEn': 'Reads daily', 'earned': true},
      {'id': 'a2', 'titleAr': 'Helper', 'titleEn': null, 'earned': false},
    ]);

    final p = (await repo.getProfile(studentUser.id)).valueOrNull!;

    expect(p.id, studentUser.id);
    expect(p.fullName, 'Mina Samir');
    expect(p.displayName, 'Mina');
    expect(p.phone, '01000000011');
    expect(p.familyName, 'St Mary');
    expect(p.gradeName, 'Preparatory');
    expect(p.className, 'Grade 7 A');
    expect(p.churchName, '');
    expect(p.avatar, '/a.png');
    expect(p.birthDate, DateTime(2012, 5, 1));
    expect(p.confessionFather, 'Fr. Bishoy');
    expect(p.talents, ['reading', 'service']);
    expect(p.points, 145);
    expect(p.achievements, hasLength(2));
    expect(p.achievements.first.id, 'a1');
    expect(p.achievements.first.title, 'Reader');
    expect(p.achievements.first.description, 'Reads daily');
    expect(p.achievements.first.icon, 'trophy');
    expect(p.achievements.first.unlocked, isTrue);
    expect(p.achievements.last.description, '');
    expect(p.achievements.last.unlocked, isFalse);
    expect(p.unlockedCount, 1);
    expect(
      fake.sent('GET', 'families/fam-1/gamification/achievements'),
      hasLength(1),
    );
  });

  test('getProfile without a family skips points/achievements and defaults missing fields', () async {
    fake.json('GET', 'me/profile', {
      'id': studentUser.id,
      'fullName': 'John',
      'displayName': 'Johnny',
      'familyId': null,
      'familyName': 'None',
      'stageName': 'None',
      'groupName': 'None',
      'confessionFather': '',
      'talents': null,
    });

    final p = (await repo.getProfile(studentUser.id)).valueOrNull!;

    expect(p.familyName, 'None');
    expect(p.phone, '');
    expect(p.points, 0);
    expect(p.achievements, isEmpty);
    expect(p.avatar, isNull);
    expect(p.birthDate, isNull);
    expect(p.confessionFather, isNull);
    expect(p.talents, isEmpty);
    expect(fake.sent('GET', 'families/fam-1/gamification/me/overview'), isEmpty);
  });

  test('another student id is not found locally without HTTP', () async {
    final r = await repo.getProfile('someone-else');
    expect(r.failureOrNull, const NotFoundFailure('profile'));
    expect(fake.requests, isEmpty);

    final u = await repo.updateProfile('someone-else', const ProfileUpdate(fullName: 'X'));
    expect(u.failureOrNull, const NotFoundFailure('profile'));
    expect(fake.requests, isEmpty);
  });

  test('updateProfile sends only present fields and reloads the profile', () async {
    fake.json('GET', 'me/profile', _me());
    fake.json('GET', 'families/fam-1/gamification/me/overview', {'totalPoints': 10});
    fake.json('GET', 'families/fam-1/gamification/achievements', []);
    fake.noContent('PUT', 'me/profile');

    final p = (await repo.updateProfile(
      studentUser.id,
      ProfileUpdate(
        fullName: 'Mina Updated',
        birthDate: DateTime.utc(2012, 5, 2, 12),
        confessionFather: 'Fr. John',
        talents: const ['music'],
      ),
    ))
        .valueOrNull!;

    expect(FakeApi.bodyOf(fake.last('PUT', 'me/profile')), {
      'fullName': 'Mina Updated',
      'birthDate': '2012-05-02T12:00:00.000Z',
      'confessionFather': 'Fr. John',
      'talents': ['music'],
    });
    expect(p.id, studentUser.id);
    expect(p.points, 10);
  });

  test('updateProfile omits absent optional fields and a minimal update sends only fullName', () async {
    fake.json('GET', 'me/profile', _me(familyId: null));
    fake.noContent('PUT', 'me/profile');

    final p = (await repo.updateProfile(
      studentUser.id,
      const ProfileUpdate(fullName: 'Only Name'),
    ))
        .valueOrNull!;
    expect(FakeApi.bodyOf(fake.last('PUT', 'me/profile')), {'fullName': 'Only Name'});
    expect(p.fullName, 'Mina Samir', reason: 'the reloaded server row is returned');
  });

  test('profile failures map API problems', () async {
    fake.problem('GET', 'me/profile', 403, 'forbidden');
    expect((await repo.getProfile(studentUser.id)).failureOrNull, isA<UnauthorizedFailure>());

    fake.routes.clear();
    fake.problem('GET', 'me/profile', 500, 'server_error');
    expect((await repo.getProfile(studentUser.id)).failureOrNull, isA<UnexpectedFailure>());

    fake.routes.clear();
    fake.json('GET', 'me/profile', _me(familyId: null));
    fake.problem('PUT', 'me/profile', 400, 'validation_failed', errors: {
      'fullName': ['Required'],
    });
    expect(
      (await repo.updateProfile(studentUser.id, const ProfileUpdate(fullName: ''))).failureOrNull,
      const ValidationFailure('Required'),
    );
  });
}
