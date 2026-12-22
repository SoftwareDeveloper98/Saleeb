import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/l10n/translations_ar.dart';
import 'package:saleeb_app/core/l10n/translations_en.dart';

void main() {
  test('Arabic and English define exactly the same keys', () {
    expect(arStrings.keys.toSet(), enStrings.keys.toSet());
  });

  test('placeholders match between languages', () {
    final ph = RegExp(r'\{(\w+)\}');
    for (final k in arStrings.keys) {
      final a = ph.allMatches(arStrings[k]!).map((m) => m.group(1)).toSet();
      final e = ph.allMatches(enStrings[k]!).map((m) => m.group(1)).toSet();
      expect(a, e, reason: k);
    }
  });

  test('every translation key used in lib/ exists', () {
    final used = RegExp(
      r"'((?:common|mod|feed|report|block|media|reels|agpeya|chat|state|content|settings|about|profile|staff|shop|events|event|achievements|challenges|challenge|spin|bible|time|role|safety|community|input)\.[A-Za-z0-9_.]+)'",
    );
    final missing = <String>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart') || f.path.contains('translations_') || f.path.endsWith('permission_catalog.dart') || f.path.endsWith('management_catalog.dart')) continue; // permission keys are not UI strings
      for (final m in used.allMatches(f.readAsStringSync())) {
        final key = m.group(1)!;
        if (!arStrings.containsKey(key) && key != 'shop.offer' && key != 'shop.banner') missing.add(key); // those two are media-field scope names
      }
    }
    expect(missing, isEmpty);
  });
}
