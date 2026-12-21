import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/onboarding/domain/onboarding_config.dart';

OnboardingConfig base() => const OnboardingConfig(
  pages: [
    OnboardingPageConfig(id: 'p1', titleAr: 'أ', titleEn: 'A', image: 'img1'),
    OnboardingPageConfig(id: 'p2', titleAr: 'ب', titleEn: 'B', image: 'img2'),
    OnboardingPageConfig(id: 'p3', titleEn: 'C', enabled: false),
  ],
  seasonal: {
    'easter': SeasonOnboarding(patches: {'p1': PagePatch(titleEn: 'Risen', image: 'easter.jpg')}),
    'lent': SeasonOnboarding(patches: {'p1': PagePatch(enabled: false), 'p2': PagePatch(enabled: false)}),
    'off': SeasonOnboarding(enabled: false, patches: {'p1': PagePatch(titleEn: 'Never')}),
  },
);

void main() {
  group('resolve', () {
    test('default shows only enabled pages in order', () {
      expect([for (final p in base().resolve()) p.id], equals(['p1', 'p2']));
    });

    test('a season patches only what it sets and inherits the rest', () {
      final r = base().resolve(seasonId: 'easter');
      expect(r.first.titleEn, equals('Risen'));
      expect(r.first.titleAr, equals('أ'));
      expect(r.first.image, equals('easter.jpg'));
      expect(r[1].image, equals('img2'));
    });

    test('a season can enable a page that is off by default', () {
      final c = base().copyWith(seasonal: {'x': const SeasonOnboarding(patches: {'p3': PagePatch(enabled: true)})});
      expect([for (final p in c.resolve(seasonId: 'x')) p.id], equals(['p1', 'p2', 'p3']));
    });

    test('a disabled season override or unknown season falls back to default', () {
      expect(base().resolve(seasonId: 'off').first.titleEn, equals('A'));
      expect(base().resolve(seasonId: 'nope').first.titleEn, equals('A'));
    });

    test('master switch turns seasons off', () {
      expect(base().copyWith(seasonalEnabled: false).resolve(seasonId: 'easter').first.titleEn, equals('A'));
    });

    test('a season that hides every page falls back to default', () {
      expect(base().resolve(seasonId: 'lent').length, equals(2));
    });
  });

  group('editing', () {
    test('movePage reorders', () {
      expect([for (final p in base().movePage(0, 1).pages) p.id], equals(['p2', 'p1', 'p3']));
    });

    test('removing a page also drops its seasonal patches', () {
      final c = base().removePage('p1');
      expect(c.pages.length, equals(2));
      expect(c.seasonal['easter']!.patches.containsKey('p1'), isFalse);
    });

    test('newPageId is unique', () {
      expect(base().pages.any((p) => p.id == base().newPageId()), isFalse);
    });

    test('empty patches are not stored', () {
      expect(const SeasonOnboarding().withPatch('p1', const PagePatch()).patches.isEmpty, isTrue);
    });
  });

  group('json', () {
    test('round trips', () {
      final c = base().copyWith(revision: 4);
      final back = OnboardingConfig.fromJson(jsonDecode(jsonEncode(c.toJson())));
      expect(back == c, isTrue);
      expect(back.revision, equals(4));
    });

    test('invalid enums and junk fall back safely', () {
      final c = OnboardingConfig.fromJson({
        'pages': [
          {'id': 'a', 'animation': 'spin', 'layout': 'weird', 'align': 'x'},
          {'id': 'a'},
          'junk',
        ],
      });
      expect(c.pages.length, equals(1));
      expect(c.pages.first.animation, equals('slide'));
      expect(c.pages.first.layout, equals('imageTop'));
      expect(OnboardingConfig.fromJson(null).pages.isEmpty, isTrue);
    });
  });

  group('shipped default', () {
    final cfg = OnboardingConfig.fromJson(jsonDecode(File('assets/content/onboarding/onboarding_config.json').readAsStringSync()));

    test('has pages and every seasonal patch targets a real page', () {
      expect(cfg.pages.length, equals(3));
      final ids = cfg.pages.map((p) => p.id).toSet();
      for (final s in cfg.seasonal.values) {
        expect(s.patches.keys.every(ids.contains), isTrue);
      }
    });

    test('every page has a title in both languages', () {
      for (final p in cfg.pages) {
        expect(p.titleAr.isNotEmpty && p.titleEn.isNotEmpty, isTrue, reason: p.id);
      }
    });
  });
}
