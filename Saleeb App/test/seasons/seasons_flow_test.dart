import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/seasons/data/remote_season_repository.dart';
import 'package:saleeb_app/features/seasons/domain/season_content.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';

import '../helpers/test_harness.dart';

Map<String, Object?> _season(String id, {String kind = 'season'}) => {
  'id': id,
  'nameAr': 'Name $id',
  'nameEn': 'Name EN $id',
  'kind': kind,
  'priority': 20,
  'enabled': true,
  'themeId': 'default',
  'rule': {'type': 'coptic', 'startMonth': 1, 'startDay': 1, 'endMonth': 1, 'endDay': 1},
  'builtIn': false,
};

Map<String, Object?> _theme(String id) => {
  'id': id,
  'nameAr': 'Theme',
  'nameEn': 'Theme EN',
  'enabled': true,
  'builtIn': false,
  'palette': {'primary': '#FF0000'},
};

Map<String, Object?> _content(String seasonId) => {
  'seasonId': seasonId,
  'greetingAr': 'Hello',
  'greetingEn': 'Hello EN',
  'announcements': [
    {'id': 'an1', 'titleAr': 'A', 'titleEn': 'A EN', 'bodyAr': 'B', 'bodyEn': 'B EN', 'route': '/shared'},
  ],
};

void main() {
  late FakeApi fake;
  late RemoteSeasonRepository repo;

  setUp(() {
    fake = FakeApi();
    repo = RemoteSeasonRepository(testDio(fake));
  });

  test('load maps seasons, themes, content and settings', () async {
    fake.json('GET', 'seasons', {
      'seasons': [_season('s1')],
      'themes': [_theme('t1')],
      'content': [_content('s1')],
      'settings': {
        'autoEnabled': false,
        'override': {'seasonId': 's1', 'until': '2026-12-31'},
        'schedules': [
          {'id': 'sc1', 'seasonId': 's1', 'start': '2026-12-01', 'end': '2027-01-07'},
        ],
        'easterOverrides': {'2026': '2026-04-12'},
        'effectsEnabled': false,
      },
    });

    final c = (await repo.load()).valueOrNull!;
    expect(c.seasons.single.id, 's1');
    expect(c.seasons.single.nameEn, 'Name EN s1');
    expect(c.themes.single.id, 't1');
    expect(c.content['s1']!.greetingEn, 'Hello EN');
    expect(c.content['s1']!.announcements.single.route, '/shared');
    expect(c.settings.autoEnabled, isFalse);
    expect(c.settings.override!.seasonId, 's1');
    expect(c.settings.override!.until, DateTime.utc(2026, 12, 31));
    expect(c.settings.schedules.single.id, 'sc1');
    expect(c.settings.easterOverrides[2026], DateTime.utc(2026, 4, 12));
    expect(c.settings.effectsEnabled, isFalse);
  });

  test('load handles empty settings object and missing settings', () async {
    fake.json('GET', 'seasons', {'seasons': [], 'themes': [], 'content': [], 'settings': {}});
    final a = (await repo.load()).valueOrNull!;
    expect(a.settings.autoEnabled, isTrue);
    expect(a.settings.override, isNull);
    expect(a.themes, isEmpty);

    fake.routes.clear();
    fake.json('GET', 'seasons', {'seasons': [], 'themes': [], 'content': []});
    final b = (await repo.load()).valueOrNull!;
    expect(b.settings.effectsEnabled, isTrue);
  });

  test('load maps server failures', () async {
    fake.problem('GET', 'seasons', 403, 'forbidden');
    expect((await repo.load()).failureOrNull, isA<UnauthorizedFailure>());

    fake.routes.clear();
    fake.problem('GET', 'seasons', 404, 'not_found');
    expect((await repo.load()).failureOrNull, isA<NotFoundFailure>());

    fake.routes.clear();
    fake.problem('GET', 'seasons', 500, 'server_error');
    expect((await repo.load()).failureOrNull, isA<UnexpectedFailure>());
  });

  test('saveSettings validates dates locally before sending', () async {
    const badUntil = SeasonSettings(
      override: SeasonOverride(seasonId: 's1', until: null),
    );
    final past = SeasonSettings(
      override: SeasonOverride(seasonId: 's1', until: DateTime.utc(1999, 12, 31)),
    );
    expect((await repo.saveSettings(adminUser, past)).failureOrNull, const ValidationFailure('seasons.badDate'));

    final badSchedule = SeasonSettings(
      schedules: [
        SeasonSchedule(id: 'sc1', seasonId: 's1', start: DateTime.utc(2026, 12, 10), end: DateTime.utc(2026, 12, 1)),
      ],
    );
    expect((await repo.saveSettings(adminUser, badSchedule)).failureOrNull, const ValidationFailure('seasons.endBeforeStart'));
    expect(fake.requests, isEmpty);

    fake.noContent('PUT', 'seasons/settings');
    expect((await repo.saveSettings(adminUser, badUntil)).isOk, isTrue, reason: 'no override until is a valid null');
    expect(fake.sent('PUT', 'seasons/settings'), hasLength(1));
  });

  test('saveSettings sends the settings JSON', () async {
    fake.noContent('PUT', 'seasons/settings');
    final settings = SeasonSettings(
      autoEnabled: false,
      override: SeasonOverride(seasonId: 's1', until: DateTime.utc(2026, 12, 31)),
      schedules: [
        SeasonSchedule(id: 'sc1', seasonId: 's1', start: DateTime.utc(2026, 12, 1), end: DateTime.utc(2027, 1, 7)),
      ],
    );
    expect((await repo.saveSettings(adminUser, settings)).isOk, isTrue);
    final body = FakeApi.bodyOf(fake.last('PUT', 'seasons/settings'));
    expect(body['autoEnabled'], isFalse);
    expect((body['override'] as Map)['seasonId'], 's1');
    expect((body['schedules'] as List), hasLength(1));
  });

  test('saveSeason validates names and ranges, then PUTs the season', () async {
    const unnamed = SeasonDefinition(id: 's1', nameAr: ' ', nameEn: '');
    expect((await repo.saveSeason(adminUser, unnamed)).failureOrNull, const ValidationFailure('seasons.needName'));

    final badRange = SeasonDefinition(
      id: 's1',
      nameAr: 'Name',
      nameEn: 'Name',
      rule: SeasonRule(
        type: SeasonRuleType.range,
        start: DateTime.utc(2026, 12, 2),
        end: DateTime.utc(2026, 12, 1),
      ),
    );
    expect((await repo.saveSeason(adminUser, badRange)).failureOrNull, const ValidationFailure('seasons.endBeforeStart'));
    expect(fake.requests, isEmpty);

    fake.noContent('PUT', 'seasons/seasons/s1');
    const valid = SeasonDefinition(id: 's1', nameAr: 'Name', nameEn: 'Name EN', kind: SeasonKind.fast);
    expect((await repo.saveSeason(adminUser, valid)).isOk, isTrue);
    final body = FakeApi.bodyOf(fake.last('PUT', 'seasons/seasons/s1'));
    expect(body['id'], 's1');
    expect(body['kind'], 'fast');
  });

  test('saveTheme validates names and PUTs the theme', () async {
    const unnamed = SeasonTheme(id: 't1', nameAr: '', nameEn: ' ', palette: {});
    expect((await repo.saveTheme(adminUser, unnamed)).failureOrNull, const ValidationFailure('seasons.needName'));
    expect(fake.requests, isEmpty);

    fake.noContent('PUT', 'seasons/themes/t1');
    const theme = SeasonTheme(id: 't1', nameAr: 'Theme', nameEn: 'Theme', palette: {'primary': 0xFFFF0000});
    expect((await repo.saveTheme(adminUser, theme)).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('PUT', 'seasons/themes/t1'))['id'], 't1');
  });

  test('saveContent, deleteSeason, deleteTheme, resetAll and theme_in_use error', () async {
    fake.noContent('PUT', 'seasons/content/s1');
    fake.noContent('DELETE', 'seasons/seasons/s1');
    fake.noContent('DELETE', 'seasons/themes/t1');
    fake.noContent('POST', 'seasons/reset');

    expect((await repo.saveContent(adminUser, const SeasonContent(seasonId: 's1', greetingAr: 'Hi'))).isOk, isTrue);
    expect(FakeApi.bodyOf(fake.last('PUT', 'seasons/content/s1'))['greetingAr'], 'Hi');
    expect((await repo.deleteSeason(adminUser, 's1')).isOk, isTrue);
    expect((await repo.deleteTheme(adminUser, 't1')).isOk, isTrue);
    expect((await repo.resetAll(adminUser)).isOk, isTrue);

    fake.routes.clear();
    fake.problem('DELETE', 'seasons/themes/t1', 409, 'theme_in_use');
    expect((await repo.deleteTheme(adminUser, 't1')).failureOrNull, const ValidationFailure('seasons.themeInUse'));

    fake.routes.clear();
    fake.problem('PUT', 'seasons/seasons/s1', 403, 'forbidden');
    expect(
      (await repo.saveSeason(adminUser, const SeasonDefinition(id: 's1', nameAr: 'A', nameEn: 'A'))).failureOrNull,
      isA<UnauthorizedFailure>(),
    );
  });
}
