import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/home_config/domain/home_config.dart';
import 'package:saleeb_app/features/home_config/domain/home_routes.dart';

HomeConfig sample() => const HomeConfig([
  HomeSection(id: 'a', type: HomeSectionType.verse),
  HomeSection(id: 'b', type: HomeSectionType.shortcuts, audience: ['student']),
  HomeSection(id: 'c', type: HomeSectionType.banner, enabled: false),
]);

void main() {
  final noon = DateTime(2026, 6, 1, 12);

  group('visibility', () {
    test('disabled sections never show', () {
      expect([for (final s in sample().visibleFor('student', noon)) s.id], equals(['a', 'b']));
    });

    test('audience filters by role, empty means everyone', () {
      expect([for (final s in sample().visibleFor('servant', noon)) s.id], equals(['a']));
    });

    test('schedule window is respected', () {
      final s = HomeSection(id: 'x', type: HomeSectionType.banner, startsAt: DateTime(2026, 6, 2), endsAt: DateTime(2026, 6, 10));
      expect(s.visibleTo('student', noon), isFalse);
      expect(s.visibleTo('student', DateTime(2026, 6, 5)), isTrue);
      expect(s.visibleTo('student', DateTime(2026, 6, 10)), isFalse);
    });
  });

  group('editing', () {
    test('move reorders', () {
      expect([for (final s in sample().move(0, 2).sections) s.id], equals(['b', 'c', 'a']));
      expect([for (final s in sample().move(2, 0).sections) s.id], equals(['c', 'a', 'b']));
    });

    test('add, remove and unique ids', () {
      final c = sample();
      final id = c.newId('banner');
      expect(c.sections.any((s) => s.id == id), isFalse);
      expect(c.add(HomeSection(id: id, type: HomeSectionType.banner)).sections.length, equals(4));
      expect(c.remove('b').sections.length, equals(2));
    });
  });

  group('json', () {
    test('round trips', () {
      final c = HomeConfig([
        HomeSection(
          id: 's',
          type: HomeSectionType.featured,
          source: FeaturedSource.events,
          titleAr: 'ع',
          titleEn: 'E',
          startsAt: DateTime(2026, 1, 1),
          audience: const ['student'],
          items: const [HomeItem(id: 'i', refId: 'EV-01', titleEn: 'x')],
        ),
      ]);
      final back = HomeConfig.fromJson(jsonDecode(jsonEncode(c.toJson())));
      expect(back == c, isTrue);
      expect(back.sections.first.items.first.refId, equals('EV-01'));
    });

    test('broken entries are skipped and duplicate ids dropped', () {
      final c = HomeConfig.fromJson({
        'sections': [
          {'id': 'a', 'type': 'verse'},
          {'id': 'a', 'type': 'banner'},
          {'id': 'b', 'type': 'nope'},
          'junk',
          {'type': 'verse'},
        ],
      });
      expect(c.sections.length, equals(1));
      expect(HomeConfig.fromJson(null).sections.isEmpty, isTrue);
    });

    test('localized text falls back to the other language', () {
      const i = HomeItem(id: 'i', titleEn: 'Only English');
      expect(i.title(true), equals('Only English'));
      expect(i.title(false), equals('Only English'));
    });
  });

  group('routes', () {
    test('only presets and internal paths are accepted', () {
      expect(homeRouteValid('shop'), isTrue);
      expect(homeRouteValid('/shared/events'), isTrue);
      expect(homeRouteValid('https://evil.example'), isFalse);
      expect(homeRouteValid('//evil.example'), isFalse);
      expect(homeRouteValid('javascript:alert(1)'), isFalse);
    });
  });

  group('shipped default', () {
    final raw = jsonDecode(File('test/fixtures/home/home_config.json').readAsStringSync());
    final cfg = HomeConfig.fromJson(raw);

    test('parses completely', () {
      expect(cfg.sections.length, equals((raw['sections'] as List).length));
      expect(cfg.sections.any((s) => s.type == HomeSectionType.verse && s.enabled), isTrue);
    });

    test('every link is a valid route', () {
      for (final s in cfg.sections) {
        for (final i in s.items) {
          if (i.route != null) expect(homeRouteValid(i.route!), isTrue, reason: '${s.id}/${i.id}');
          if (s.type == HomeSectionType.featured) expect(i.refId != null, isTrue);
        }
      }
    });
  });
}
