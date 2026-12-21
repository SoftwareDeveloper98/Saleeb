import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/dialogs/dialog_config.dart';
import 'package:saleeb_app/core/dialogs/dialog_theme_manager.dart';

void main() {
  const lent = DialogSeasonInfo(seasonId: 'great_lent', primary: Color(0xFF442266), surface: Color(0xFFF3EEF8));
  const easter = DialogSeasonInfo(seasonId: 'easter', primary: Color(0xFFB8860B), surface: Color(0xFFFFF8E1));

  group('DialogThemeManager', () {
    test('error keeps its semantic red in every season', () {
      final m = DialogThemeManager(null);
      for (final s in [lent, easter]) {
        final r = m.resolve(DialogKind.error, season: s);
        expect(r.accent.toARGB32(), equals(0xFFC62828));
      }
    });

    test('season changes background and animation', () {
      final m = DialogThemeManager(null);
      final a = m.resolve(DialogKind.info, season: lent);
      final b = m.resolve(DialogKind.info, season: easter);
      expect(a.background.toARGB32(), equals(0xFFF3EEF8));
      expect(b.background.toARGB32(), equals(0xFFFFF8E1));
      expect(a.animation, equals('fade'));
      expect(b.animation, equals('scale'));
      expect(a.ornament != null, isTrue);
    });

    test('followSeason=false ignores the season', () async {
      final m = DialogThemeManager(null);
      await m.save(m.config.withFollow(false));
      final r = m.resolve(DialogKind.info, season: lent);
      expect(r.background.toARGB32(), equals(0xFFFFFFFF));
      expect(r.ornament == null, isTrue);
    });

    test('admin global override beats season, seasonal override beats global', () async {
      final m = DialogThemeManager(null);
      await m.save(m.config.withGlobal(DialogKind.success, const KindStyle(accent: 0xFF112233, radius: 8)));
      expect(m.resolve(DialogKind.success, season: lent).accent.toARGB32(), equals(0xFF112233));
      expect(m.resolve(DialogKind.success, season: lent).radius, equals(8));
      await m.save(m.config.withSeasonal('great_lent', DialogKind.success, const KindStyle(accent: 0xFF445566)));
      expect(m.resolve(DialogKind.success, season: lent).accent.toARGB32(), equals(0xFF445566));
      expect(m.resolve(DialogKind.success, season: easter).accent.toARGB32(), equals(0xFF112233));
    });

    test('dark mode uses a dark background', () {
      final m = DialogThemeManager(null);
      expect(m.resolve(DialogKind.warning, dark: true).background.toARGB32(), equals(0xFF2B2229));
    });

    test('reset restores defaults', () async {
      final m = DialogThemeManager(null);
      await m.save(m.config.withGlobal(DialogKind.error, const KindStyle(accent: 0xFF000000)));
      await m.reset();
      expect(m.resolve(DialogKind.error).accent.toARGB32(), equals(0xFFC62828));
    });
  });

  group('DialogConfig json', () {
    test('round trips', () {
      final c = const DialogConfig().withGlobal(DialogKind.info, const KindStyle(accent: 0xFF010203, icon: 'star', animation: 'slide', haptic: true)).withSeasonal('easter', DialogKind.error, const KindStyle(radius: 12)).withFollow(false);
      final back = DialogConfig.fromJson(c.toJson());
      expect(back.followSeason, isFalse);
      expect(back.globalOf(DialogKind.info)!.icon, equals('star'));
      expect(back.globalOf(DialogKind.info)!.animation, equals('slide'));
      expect(back.seasonalOf('easter', DialogKind.error)!.radius, equals(12));
    });

    test('garbage input falls back to defaults', () {
      expect(DialogConfig.fromJson('x').followSeason, isTrue);
      final c = DialogConfig.fromJson({'global': {'error': {'animation': 'bogus', 'radius': 999}}});
      expect(c.globalOf(DialogKind.error)!.animation, isNull);
      expect(c.globalOf(DialogKind.error)!.radius, equals(40));
    });

    test('empty style removes the entry', () {
      final c = const DialogConfig().withGlobal(DialogKind.info, const KindStyle(accent: 1)).withGlobal(DialogKind.info, const KindStyle());
      expect(c.global.isEmpty, isTrue);
    });
  });
}
