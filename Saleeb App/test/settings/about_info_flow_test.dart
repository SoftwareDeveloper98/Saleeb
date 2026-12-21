import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/settings/data/remote_about_info_repository.dart';
import 'package:saleeb_app/features/settings/domain/about_info.dart';

import '../helpers/test_harness.dart';

void main() {
  late FakeApi fake;
  late RemoteAboutInfoRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteAboutInfoRepository(testDio(fake));
  });

  test('entries falls back to the four built-in rows when the API is unreachable', () async {
    fake.problem('GET', 'about', 500, 'server_error');
    final rows = await repo.entries();
    expect(rows.map((r) => r.id), ['flavor', 'webBase', 'bibleSource', 'agpeyaSource']);
    expect(rows.any((r) => r.id == 'mockNotice'), isFalse);
  });

  test('entries merges built-in edits, ignores branding keys and sorts custom rows by order', () async {
    fake.json('GET', 'about', [
      {'id': 'r1', 'key': 'flavor', 'titleAr': 'Flavor', 'titleEn': 'Flavor EN', 'valueAr': 'VAr', 'valueEn': 'VEn', 'order': 0},
      {'id': 'r2', 'key': 'webBase', 'titleAr': '', 'titleEn': '', 'valueAr': '', 'valueEn': '', 'order': 1},
      {'id': 'r3', 'key': 'branding.name', 'titleAr': 'Brand', 'order': 2},
      {'id': 'r4', 'key': 'customB', 'titleAr': '', 'titleEn': 'Custom B', 'valueAr': '', 'valueEn': 'Value B', 'order': 5},
      {'id': 'r5', 'key': 'customA', 'titleAr': 'Custom A', 'titleEn': '', 'valueAr': 'قيمة', 'valueEn': '', 'order': 3},
    ]);

    final rows = await repo.entries();
    expect(rows.map((r) => r.id), ['flavor', 'webBase', 'bibleSource', 'agpeyaSource', 'customA', 'customB']);
    final flavor = rows.first;
    expect(flavor.titleAr, 'Flavor');
    expect(flavor.valueEn, 'VEn');
    expect(flavor.live, AboutLive.flavor);
    expect(rows[1].titleAr, '', reason: 'an all-empty override does not overwrite built-in keys');
    expect(rows[1].titleKey, 'about.webBase');
    expect(rows[4].titleAr, 'Custom A');
    expect(rows[4].valueAr, 'قيمة');
    expect(rows[4].builtIn, isFalse);
    expect(rows[5].titleEn, 'Custom B');
    expect(rows.any((r) => r.id.contains('branding')), isFalse);
  });

  test('entries keeps built-ins unchanged when no server rows match', () async {
    fake.json('GET', 'about', []);
    final rows = await repo.entries();
    expect(rows.map((r) => r.id), ['flavor', 'webBase', 'bibleSource', 'agpeyaSource']);
    expect(rows.first.titleAr, '');
  });

  test('save validates rows locally before any request', () async {
    final dup = await repo.save(adminUser, const [
      AboutEntry(id: 'a', titleAr: 'A'),
      AboutEntry(id: 'a', titleAr: 'B'),
    ]);
    expect(dup.failureOrNull, const ValidationFailure('about.v.id'));

    final missingTitle = await repo.save(adminUser, const [AboutEntry(id: 'x')]);
    expect(missingTitle.failureOrNull, const ValidationFailure('about.v.title'));

    final long = await repo.save(adminUser, [AboutEntry(id: 'x', titleAr: 'A' * 601)]);
    expect(long.failureOrNull, const ValidationFailure('about.v.long'));
    expect(fake.requests, isEmpty);
  });

  test('save deletes removed rows, drops cleared built-in overrides and PUTs kept rows with order', () async {
    fake.json('GET', 'about', [
      {'id': 'db-flavor', 'key': 'flavor'},
      {'id': 'db-old', 'key': 'oldCustom'},
      {'id': 'db-web', 'key': 'webBase'},
      {'id': 'db-custom', 'key': 'myRow'},
    ]);
    fake.noContent('DELETE', 'about/db-old');
    fake.noContent('DELETE', 'about/db-flavor');
    fake.noContent('PUT', 'about');
    fake.noContent('PUT', 'about');

    final rows = [
      const AboutEntry(id: 'flavor', titleKey: 'about.flavor', live: AboutLive.flavor),
      const AboutEntry(id: 'webBase', titleKey: 'about.webBase', live: AboutLive.webBase, titleAr: 'Web'),
      const AboutEntry(id: 'myRow', titleAr: 'My', titleEn: 'Row', valueAr: 'V', valueEn: 'E'),
      const AboutEntry(id: 'newRow', titleAr: 'New', titleEn: 'Row'),
    ];
    final r = await repo.save(adminUser, rows);
    expect(r.isOk, isTrue);

    expect(fake.sent('DELETE', 'about/db-old'), hasLength(1));
    expect(fake.sent('DELETE', 'about/db-flavor'), hasLength(1), reason: 'cleared built-in override is removed');
    expect(fake.sent('PUT', 'about'), hasLength(3));
    final puts = fake.sent('PUT', 'about').map((r) => FakeApi.bodyOf(r)).toList();
    expect(puts[0], {
      'key': 'webBase',
      'titleAr': 'Web',
      'titleEn': '',
      'valueAr': '',
      'valueEn': '',
      'order': 1,
    });
    expect(puts[1], {
      'key': 'myRow',
      'titleAr': 'My',
      'titleEn': 'Row',
      'valueAr': 'V',
      'valueEn': 'E',
      'order': 2,
    });
    expect(puts[2], {
      'key': 'newRow',
      'titleAr': 'New',
      'titleEn': 'Row',
      'valueAr': '',
      'valueEn': '',
      'order': 3,
    });
  });

  test('restoreDefaults deletes every stored row', () async {
    fake.json('GET', 'about', [
      {'id': 'r1', 'key': 'a'},
      {'id': 'r2', 'key': 'b'},
    ]);
    fake.noContent('DELETE', 'about/r1');
    fake.noContent('DELETE', 'about/r2');

    expect((await repo.restoreDefaults(adminUser)).isOk, isTrue);
    expect(fake.sent('DELETE', 'about/r1'), hasLength(1));
    expect(fake.sent('DELETE', 'about/r2'), hasLength(1));
  });

  test('save and restoreDefaults map server errors', () async {
    fake.json('GET', 'about', []);
    fake.problem('PUT', 'about', 403, 'forbidden');
    expect((await repo.save(adminUser, const [AboutEntry(id: 'x', titleAr: 'X')])).failureOrNull, isA<UnauthorizedFailure>());

    fake.routes.clear();
    fake.problem('GET', 'about', 500, 'server_error');
    expect((await repo.restoreDefaults(adminUser)).failureOrNull, isA<UnexpectedFailure>());
  });
}
