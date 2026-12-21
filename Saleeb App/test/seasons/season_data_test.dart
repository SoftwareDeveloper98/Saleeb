import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/seasons/domain/season_content.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';

List<Map<String, dynamic>> _read(String name) =>
    [for (final j in jsonDecode(File('test/fixtures/seasons/$name.json').readAsStringSync()) as List) Map<String, dynamic>.from(j as Map)];

void main() {
  final themes = [for (final j in _read('themes')) SeasonTheme.fromJson(j)];
  final seasons = [for (final j in _read('seasons')) SeasonDefinition.fromJson(j)];
  final contents = [for (final j in _read('season_content')) SeasonContent.fromJson(j)];

  test('every season points at an existing theme', () {
    final ids = themes.map((t) => t.id).toSet();
    for (final s in seasons) {
      expect(ids.contains(s.themeId), isTrue, reason: '${s.id} -> ${s.themeId}');
    }
  });

  test('a default theme and a regular season exist', () {
    expect(themes.any((t) => t.id == 'default'), isTrue);
    expect(seasons.any((s) => s.id == 'regular'), isTrue);
  });

  test('themes define all 20 colour slots with readable contrast', () {
    for (final t in themes) {
      expect(t.palette.length, paletteKeys.length, reason: t.id);
      if (t.id != 'default') expect(t.contrastWarnings(), isEmpty, reason: t.id);
    }
  });

  test('theme and content JSON round-trip', () {
    for (final t in themes) {
      expect(jsonEncode(SeasonTheme.fromJson(jsonDecode(jsonEncode(t.toJson())) as Map<String, dynamic>).toJson()), jsonEncode(t.toJson()));
    }
    for (final c in contents) {
      expect(jsonEncode(SeasonContent.fromJson(jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>).toJson()), jsonEncode(c.toJson()));
    }
  });

  test('content only references real seasons', () {
    final ids = seasons.map((s) => s.id).toSet();
    for (final c in contents) {
      expect(ids.contains(c.seasonId), isTrue, reason: c.seasonId);
    }
  });

  test('contrast maths', () {
    expect(contrastRatio(0xFFFFFFFF, 0xFF000000), closeTo(21, 0.05));
    expect(contrastRatio(0xFF777777, 0xFF777777), closeTo(1, 0.001));
  });

  test('bad hex is ignored', () {
    expect(parseHex('nope'), isNull);
    expect(parseHex('#FF0000'), 0xFFFF0000);
  });
}
