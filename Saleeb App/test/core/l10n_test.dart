import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/features/notifications/domain/entities/app_notification.dart';
import 'package:saleeb_app/core/l10n/translations_ar.dart';
import 'package:saleeb_app/core/l10n/translations_en.dart';

void main() {
  test('Arabic and English define exactly the same keys', () {
    expect(arStrings.keys.toSet(), enStrings.keys.toSet());
  });

  test('Agpeya other-prayer topics have Arabic and English copy', () {
    const topics = [
      'repentance',
      'beforeConfession',
      'afterConfession',
      'beforeCommunion',
      'afterCommunion',
      'beforeMeal',
      'afterMeal',
      'guidance',
    ];
    for (final topic in topics) {
      for (final suffix in ['title', 'summary']) {
        final key = 'agpeya.otherPrayers.$topic.$suffix';
        expect(arStrings[key], isNotEmpty, reason: key);
        expect(enStrings[key], isNotEmpty, reason: key);
      }
    }
    expect(arStrings['agpeya.otherPrayers.notice'], contains('ليست نصوص الصلوات'));
    expect(enStrings['agpeya.otherPrayers.notice'], contains('not the prayer texts'));
  });

  test('placeholders match between languages', () {
    final ph = RegExp(r'\{(\w+)\}');
    for (final k in arStrings.keys) {
      final a = ph.allMatches(arStrings[k]!).map((m) => m.group(1)).toSet();
      final e = ph.allMatches(enStrings[k]!).map((m) => m.group(1)).toSet();
      expect(a, e, reason: k);
    }
  });

  test('inline arrows follow the reading direction', () {
    expect(const AppLocalizations(Locale('ar')).inlineArrow, '←');
    expect(const AppLocalizations(Locale('en')).inlineArrow, '→');
  });

  test('number formatting uses Arabic-Indic digits only in Arabic', () {
    expect(const AppLocalizations(Locale('ar')).number(25), '٢٥');
    expect(const AppLocalizations(Locale('en')).number(25), '25');
  });

  test('translation placeholders receive locale-aware digits', () {
    expect(const AppLocalizations(Locale('ar')).t('time.minutesAgo', {'n': 2}), contains('٢'));
    expect(const AppLocalizations(Locale('en')).t('time.minutesAgo', {'n': 2}), contains('2'));
  });

  test('notification content digits follow the active app language', () {
    final notification = AppNotification(
      id: 'score',
      category: NotificationCategory.footballResult,
      title: 'نتيجة المباراة',
      body: 'فاز الفريق بنتيجة 2-1',
      titleEn: 'Match result',
      bodyEn: 'Your team won 2-1',
      createdAt: DateTime.utc(2026, 12, 21),
      isRead: false,
    );
    AppLocales.current = AppLocales.ar;
    expect(notification.displayBody, 'فاز الفريق بنتيجة ٢-١');
    AppLocales.current = AppLocales.en;
    expect(notification.displayBody, 'Your team won 2-1');
    AppLocales.current = AppLocales.ar;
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
