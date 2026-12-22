import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/features/agpeya/data/asset_agpeya_repository.dart';
import 'package:saleeb_app/features/agpeya/domain/agpeya_domain.dart';
import 'package:saleeb_app/features/agpeya/presentation/pages/agpeya_pages.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Synthetic bundle: the prayer text in these tests is NOT liturgical text,
/// only placeholders to exercise the loader and the reader.
class _Bundle extends CachingAssetBundle {
  _Bundle(this.files);

  final Map<String, String> files;

  /// Decode on this isolate: the default uses `compute` for big files, which never completes under FakeAsync.
  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final d = await load(key);
    return utf8.decode(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes));
  }

  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage({for (final k in files.keys) k: <Object>[]})!;
    }
    final s = files[key];
    if (s == null) throw FlutterError('missing $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(s)));
  }
}

Map<String, String> _files({bool withText = false}) => {
  'assets/content/agpeya/agpeya_hours.json': jsonEncode([
    {'id': 'prime', 'order': 1, 'nameAr': 'باكر', 'nameEn': 'Prime', 'time': '06:00', 'titleAr': 'صلاة باكر', 'titleEn': 'Morning Prayer'},
    {'id': 'midnight', 'order': 2, 'nameAr': 'نصف الليل', 'nameEn': 'Midnight', 'time': '00:00', 'titleAr': 'صلاة نصف الليل', 'titleEn': 'Midnight Prayer', 'services': 3},
  ]),
  if (withText)
    'assets/content/agpeya/midnight.json': jsonEncode({
      'hour': 'midnight',
      'source': 'test source',
      'sections': [
        {'title': 'T0', 'paragraphs': ['common'], },
        {'title': 'T1', 'paragraphs': ['one'], 'service': 1},
        {'title': 'T2', 'paragraphs': ['two'], 'service': 2},
      ],
    }),
};

/// The real mock + content files, served from disk (rootBundle never completes under FakeAsync).
Map<String, String> _diskFiles() => {
  for (final dir in ['assets/content/agpeya', 'assets/content/agpeya'])
    for (final f in Directory(dir).listSync().whereType<File>().where((f) => f.path.endsWith('.json')))
      f.path.replaceAll('\\', '/'): f.readAsStringSync(),
};

DateTime _utc(int y, int m, int d, int h, [int min = 0]) => DateTime.utc(y, m, d, h, min);

void main() {
  group('suggested hour (Cairo time)', () {
    final s = AgpeyaSchedule.standard();
    String at(int h, int m) => s.suggestedHourId(h, m)!;

    test('time boundaries are inclusive at the start of each slot', () {
      expect(at(8, 59), 'prime');
      expect(at(9, 0), 'terce');
      expect(at(11, 59), 'terce');
      expect(at(12, 0), 'sext');
      expect(at(14, 59), 'sext');
      expect(at(15, 0), 'none');
      expect(at(16, 59), 'none');
      expect(at(17, 0), 'vespers');
      expect(at(20, 59), 'vespers');
      expect(at(21, 0), 'compline');
    });

    test('night: compline until midnight, midnight prayer after, prime at dawn', () {
      expect(at(23, 59), 'compline');
      expect(at(0, 0), 'midnight');
      expect(at(4, 59), 'midnight');
      expect(at(5, 0), 'prime');
    });

    test('a plan whose first slot is later than 00:00 wraps to the last slot', () {
      final custom = AgpeyaSchedule(const [PrayerSlot('prime', 360), PrayerSlot('compline', 1260)]);
      expect(custom.suggestedHourId(3, 0), 'compline');
      expect(custom.suggestedHourId(6, 0), 'prime');
      expect(AgpeyaSchedule(const []).suggestedHourId(1, 1), isNull);
    });

    test('the plan is configurable from JSON and never suggests the veil', () {
      final c = AgpeyaSchedule.fromJson({
        'slots': [
          {'hour': 'terce', 'start': '08:30'},
          {'hour': 'prime', 'start': '05:15'},
        ],
      });
      expect(c.suggestedHourId(8, 29), 'prime');
      expect(c.suggestedHourId(8, 30), 'terce');
      expect(AgpeyaSchedule.standard().slots.any((x) => x.hourId == 'veil'), isFalse);
    });
  });

  group('Africa/Cairo clock', () {
    test('winter is UTC+2', () => expect(cairoWallClock(_utc(2026, 12, 14, 12)).hour, 14));

    test('summer time is UTC+3', () => expect(cairoWallClock(_utc(2026, 7, 1, 12)).hour, 15));

    test('DST starts on the last Friday of April 00:00 and ends the last Thursday of October at 24:00', () {
      // 2026: last Friday of April = 24 Apr; last Thursday of October = 29 Oct.
      expect(cairoWallClock(_utc(2026, 4, 23, 21, 59)).hour, 23); // still +2
      expect(cairoWallClock(_utc(2026, 4, 23, 22, 0)).hour, 1); // +3 from Friday 00:00 local -> 01:00
      expect(cairoWallClock(_utc(2026, 10, 29, 20, 59)).hour, 23); // still +3
      expect(cairoWallClock(_utc(2026, 10, 29, 21, 0)).hour, 23); // +2: 23:00 again
    });

    test('a UTC instant late in the evening lands on the next Cairo day', () {
      final t = cairoWallClock(_utc(2026, 12, 14, 22, 30));
      expect((t.day, t.hour, t.minute), (15, 0, 30));
      expect(AgpeyaSchedule.standard().suggestedHourId(t.hour, t.minute), 'midnight');
    });
  });

  test('clockLabel formats 12-hour time in English and Arabic', () {
    expect(clockLabel('09:00', arabic: false), '9:00 AM');
    expect(clockLabel('15:00', arabic: false), '3:00 PM');
    expect(clockLabel('00:00', arabic: false), '12:00 AM');
    expect(clockLabel('12:00', arabic: true), '١٢:٠٠ م');
    expect(clockLabel('06:00', arabic: true), '٦:٠٠ ص');
    expect(clockLabel('', arabic: true), '');
  });

  test('previous/next follow the traditional order and stop at the ends', () {
    const h = [
      AgpeyaHour(id: 'a', order: 1, nameAr: '', nameEn: '', time: '', hasText: false),
      AgpeyaHour(id: 'b', order: 2, nameAr: '', nameEn: '', time: '', hasText: false),
      AgpeyaHour(id: 'c', order: 3, nameAr: '', nameEn: '', time: '', hasText: false),
    ];
    expect(neighbours(h, 'a').previous, isNull);
    expect(neighbours(h, 'b').previous?.id, 'a');
    expect(neighbours(h, 'b').next?.id, 'c');
    expect(neighbours(h, 'c').next, isNull);
  });

  group('repository', () {
    test('no bundled text: hours exist but the prayer reports ContentMissingFailure (nothing invented)', () async {
      final repo = AssetAgpeyaRepository(bundle: _Bundle(_files()));
      final hours = (await repo.hours()).valueOrNull!;
      expect(hours.map((h) => h.id), ['prime', 'midnight']);
      expect(hours.every((h) => !h.hasText), isTrue);
      expect(hours.first.title(true), 'صلاة باكر');
      expect(hours.first.title(false), 'Morning Prayer');
      expect((await repo.prayer('prime')).failureOrNull, isA<ContentMissingFailure>());
      expect((await repo.prayer('nope')).failureOrNull, isNotNull);
    });

    test('content files are loaded exactly as written, with services', () async {
      final repo = AssetAgpeyaRepository(bundle: _Bundle(_files(withText: true)));
      final p = (await repo.prayer('midnight')).valueOrNull!;
      expect(p.hour.services, 3);
      expect(p.source, 'test source');
      expect(p.sections.map((s) => s.paragraphs.single), ['common', 'one', 'two']);
      expect(p.sections.map((s) => s.service), [null, 1, 2]);
    });

    test('a missing schedule file falls back to the standard plan', () async {
      final repo = AssetAgpeyaRepository(bundle: _Bundle(_files()));
      expect((await repo.schedule()).valueOrNull, AgpeyaSchedule.standard());
    });
  });

  group('screens', () {
    setUp(() async {
      await sl.reset();
      SharedPreferences.setMockInitialValues({});
      sl.registerSingleton<LocalStorage>(LocalStorage(await SharedPreferences.getInstance()));
      sl.registerSingleton<AgpeyaRepository>(AssetAgpeyaRepository(bundle: _Bundle(_files(withText: true))));
    });

    tearDown(() async {
      agpeyaNow = () => DateTime.now().toUtc();
      await sl.reset();
    });

    testWidgets('home shows the bilingual suggestion for the current Cairo time and every hour stays tappable', (tester) async {
      agpeyaNow = () => _utc(2026, 12, 14, 22, 30); // 00:30 Cairo -> midnight prayer
      await tester.pumpWidget(const MaterialApp(home: AgpeyaPage()));
      await tester.pumpAndSettle();
      expect(find.text('موعد صلاة نصف الليل الآن'), findsOneWidget);
      expect(find.text('Time for the Midnight Prayer'), findsNothing, reason: 'Arabic app: Arabic only');
      expect(find.text('صلاة باكر'), findsWidgets);
      expect(find.byType(LinearProgressIndicator), findsNothing, reason: 'no progress indicators in the Agpeya');
    });

    testWidgets('reader: services switch, text shown as written, end-of-hour footer and missing hour never invents text', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: AgpeyaHourPage(hourId: 'midnight')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'the reader navigation buttons must build without competing FlexParentData');
      expect(find.text('common'), findsOneWidget);
      expect(find.text('one'), findsNothing, reason: 'prayers are pages: only the open prayer is shown');
      expect(find.text('two'), findsNothing);

      final chips = find.textContaining('الخدمة');
      expect(chips, findsNWidgets(3), reason: 'the three services of the Midnight Prayer');
      await tester.tap(chips.at(1)); // second service
      await tester.pumpAndSettle();
      expect(find.text('common'), findsOneWidget);
      expect(find.text('two'), findsNothing, reason: 'service 2 opens on its first page');

      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('T2').last);
      await tester.pumpAndSettle();
      expect(find.text('two'), findsOneWidget);
      expect(find.text('common'), findsNothing);
      // last page of the hour: source line and hour neighbours
      expect(find.textContaining('المصدر: agpeya.org'), findsOneWidget);
      expect(find.text('الساعة السابقة'), findsOneWidget);
      expect(find.text('باكر'), findsWidgets); // previous hour + hour strip
      expect(find.text('one'), findsNothing, reason: 'service 1 passage is not part of service 2');

      await tester.pumpWidget(MaterialApp(home: AgpeyaHourPage(key: const ValueKey('prime'), hourId: 'prime')));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.menu_book_outlined), findsOneWidget);
      expect(find.text('نص هذه الساعة لم يُضَف بعد.'), findsOneWidget);
      expect(find.byType(SelectableText), findsNothing);
    });
  });

  test('all 8 bundled hours are complete, clean, and keep the traditional order of sections', () {
    final dir = Directory('assets/content/agpeya');
    String bare(Object? s) => (s as String).replaceAll(RegExp('[\u064B-\u0652]'), '');
    for (final h in ['prime', 'terce', 'sext', 'none', 'vespers', 'compline', 'midnight', 'veil']) {
      final d = jsonDecode(File('${dir.path}/$h.json').readAsStringSync()) as Map<String, dynamic>;
      final sections = (d['sections'] as List<dynamic>).cast<Map<String, dynamic>>();
      expect(d['hour'], h);
      expect((d['source'] as String).contains('agpeya.org'), isTrue);
      expect(sections.length, greaterThan(20), reason: h);
      // every hour opens with the same introduction, the Lord's Prayer and the Thanksgiving, then Psalm 50
      expect(bare(sections[0]['title']), contains('مقدمة'), reason: h);
      expect(bare(sections[1]['title']), contains('الربانية'), reason: h);
      expect(bare(sections[2]['title']), contains('الشكر'), reason: h);
      expect(bare(sections[3]['title']), contains('الخمسون'), reason: h);
      expect(bare(sections.last['title']), contains('طلبة'), reason: h);
      for (final s in sections) {
        final paras = (s['paragraphs'] as List<dynamic>).cast<String>();
        expect(paras, isNotEmpty, reason: '$h ${s['title']}');
        for (final p in paras) {
          expect(p.trim(), isNotEmpty);
          expect(p.contains('<'), isFalse);
          expect(p.contains('&#'), isFalse);
          expect(p.contains('  '), isFalse, reason: 'whitespace normalised');
          if (s['lang'] != 'en') expect(RegExp('[\u0600-\u06FF]').hasMatch(p), isTrue, reason: '$h: Arabic section without Arabic text: $p');
        }
      }
    }
  });

  test('only Midnight has English-only passages and the three services', () {
    for (final h in ['prime', 'terce', 'sext', 'none', 'vespers', 'compline', 'veil']) {
      final d = jsonDecode(File('assets/content/agpeya/$h.json').readAsStringSync()) as Map<String, dynamic>;
      expect((d['sections'] as List<dynamic>).every((s) => (s as Map)['lang'] != 'en' && s['service'] == null), isTrue, reason: h);
    }
    final m = jsonDecode(File('assets/content/agpeya/midnight.json').readAsStringSync()) as Map<String, dynamic>;
    final sections = (m['sections'] as List<dynamic>).cast<Map<String, dynamic>>();
    expect(sections.map((s) => s['service']).toSet(), {null, 1, 2, 3});
    expect(sections.any((s) => s['lang'] == 'en'), isTrue);
  });

  group('single dropdown menu (real bundled text)', () {
    List<AgpeyaSection> load(String hour) {
      final d = jsonDecode(File('assets/content/agpeya/$hour.json').readAsStringSync()) as Map<String, dynamic>;
      return [
        for (final s in (d['sections'] as List<dynamic>).cast<Map<String, dynamic>>())
          AgpeyaSection(
            title: s['title'] as String,
            titleEn: (s['titleEn'] as String?) ?? '',
            lang: (s['lang'] as String?) ?? 'ar',
            service: s['service'] as int?,
            paragraphs: (s['paragraphs'] as List<dynamic>).cast<String>(),
            paragraphsEn: ((s['paragraphsEn'] as List<dynamic>?) ?? const []).cast<String>(),
          ),
      ];
    }

    test('every hour: each titled prayer is one row, exactly once, in source order; headings only group neighbours', () {
      for (final h in ['prime', 'terce', 'sext', 'none', 'vespers', 'compline', 'midnight', 'veil']) {
        final sections = load(h);
        final menu = buildAgpeyaMenu(sections);
        final rows = [for (final e in menu) if (e.index != null) e.index!];
        expect(rows, [for (var i = 0; i < sections.length; i++) if (sections[i].title.isNotEmpty) i], reason: '$h: same prayers, same order');
        for (var r = 0; r < menu.length; r++) {
          if (!menu[r].isHeading) continue;
          expect(r + 1 < menu.length && menu[r + 1].indented && menu[r + 1].kind == menu[r].kind, isTrue, reason: '$h: heading is followed by its own prayers');
        }
      }
    });

    test('Prime menu follows the prayer: introduction, Lord\'s Prayer, Thanksgiving, then the psalms under one heading', () {
      final sections = load('prime');
      final menu = buildAgpeyaMenu(sections);
      expect([for (final e in menu.take(5)) e.isHeading ? 'H:${e.kind.name}' : sections[e.index!].titleEn], ['Introduction to Every Hour', "Lord's Prayer", 'Prayer of Thanksgiving', 'H:psalms', 'Psalm 50']);
      expect(sections[menu[5].index!].titleEn, 'Come Let Us Kneel Down');
      expect(sections[menu[6].index!].titleEn, startsWith('Pauline Epistle'), reason: 'the epistle follows the first psalms in the source');
      expect(menu.where((e) => e.isHeading && e.kind == AgpeyaGroup.psalms).length, 2, reason: 'the second run of psalms comes later, in place');
    });

    test('language: English UI shows the English text, Arabic UI the Arabic; only a source gap is hidden', () {
      final prime = load('prime');
      for (final s in prime) {
        expect(s.textFor(true), s.paragraphs);
        expect(s.textFor(false), isNotNull);
        expect(s.paragraphsEn, isNotEmpty);
        expect(s.paragraphsEn.any((p) => RegExp('[؀-ۿ]').hasMatch(p)), isFalse, reason: 'English text has no Arabic');
      }
      final midnight = load('midnight');
      final gaps = midnight.where((s) => s.textFor(false) == null).toList();
      expect(gaps.every((s) => s.title.isEmpty && s.isArabic), isTrue);
      expect(midnight.where((s) => s.title.isNotEmpty).every((s) => s.textFor(false) != null && s.textFor(true) != null), isTrue);
    });
  });

  group('screens: language, one dropdown, layout on phone / tablet / desktop', () {
    setUp(() async {
      await sl.reset();
      SharedPreferences.setMockInitialValues({});
      sl.registerSingleton<LocalStorage>(LocalStorage(await SharedPreferences.getInstance()));
      sl.registerSingleton<AgpeyaRepository>(AssetAgpeyaRepository(bundle: _Bundle(_diskFiles())));
      agpeyaNow = () => _utc(2026, 12, 14, 10, 0); // 12:00 Cairo -> sext
    });

    tearDown(() async {
      agpeyaNow = () => DateTime.now().toUtc();
      await sl.reset();
    });

    Widget app(Widget home, Locale locale) => MaterialApp(
      locale: locale,
      supportedLocales: AppLocales.supported,
      localizationsDelegates: [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
      home: home,
    );

    testWidgets('reader text size controls update the prayer text', (tester) async {
      await tester.pumpWidget(app(const AgpeyaHourPage(hourId: 'midnight'), AppLocales.ar));
      await tester.pumpAndSettle();
      final text = find.byType(SelectableText).first;
      expect(tester.widget<SelectableText>(text).style?.fontSize, 20);
      await tester.tap(find.byTooltip('تكبير خط الصلاة'));
      await tester.pumpAndSettle();
      expect(tester.widget<SelectableText>(text).style?.fontSize, 22);
      await tester.tap(find.byTooltip('تصغير خط الصلاة'));
      await tester.pumpAndSettle();
      expect(tester.widget<SelectableText>(text).style?.fontSize, 20);
      expect(tester.takeException(), isNull);
    });

    final anyDropdown = find.byWidgetPredicate((w) => w is DropdownButton);
    final latin = RegExp('[A-Za-z]{3,}');
    bool hasLatinWord(WidgetTester tester, Finder within) => tester.widgetList<Text>(find.descendant(of: within, matching: find.byType(Text))).any((t) => latin.hasMatch(t.data ?? ''));
    bool hasArabic(WidgetTester tester, Finder within) => tester.widgetList<Text>(find.descendant(of: within, matching: find.byType(Text))).any((t) => RegExp('[؀-ۿ]').hasMatch(t.data ?? ''));

    const sizes = {'phone': Size(360, 740), 'tablet': Size(820, 1180), 'desktop': Size(1400, 900)};

    for (final e in sizes.entries) {
      testWidgets('home on ${e.key}: Arabic only, equal centred cards, no overflow', (tester) async {
        tester.view.physicalSize = e.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(app(const AgpeyaPage(), AppLocales.ar));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final cards = <Finder>[];
        for (final name in ['صلاة باكر', 'صلاة الساعة الثالثة', 'صلاة الساعة السادسة', 'صلاة الساعة التاسعة', 'صلاة الغروب', 'صلاة النوم']) {
          final card = find.ancestor(of: find.text(name), matching: find.byType(SaleebCard));
          expect(card, findsOneWidget, reason: name);
          cards.add(card);
          expect(hasLatinWord(tester, card), isFalse, reason: 'no English beside the Arabic: $name');
          final box = tester.getRect(card);
          final ar = tester.getRect(find.descendant(of: card, matching: find.text(name)));
          expect((ar.center.dx - box.center.dx).abs(), lessThan(1.5), reason: 'title centred: $name');
        }
        expect(cards.map((c) => tester.getSize(c)).toSet().length, 1, reason: 'one card size');
        expect(tester.getSize(cards.first).width, lessThan(300));
        expect(find.text('موعد صلاة الساعة السادسة الآن'), findsOneWidget);
        expect(find.textContaining('Time for'), findsNothing);
      });
    }

    testWidgets('home in English: English only, then switching the app language to Arabic updates the page', (tester) async {
      tester.view.physicalSize = const Size(820, 1180);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(const AgpeyaPage(), AppLocales.en));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Morning Prayer'), findsOneWidget);
      expect(find.text('Time for the Sixth Hour Prayer'), findsOneWidget);
      expect(hasArabic(tester, find.byType(SaleebCard)), isFalse, reason: 'English app: no Arabic in the Agpeya cards');
      expect(Directionality.of(tester.element(find.text('Morning Prayer'))), TextDirection.ltr);

      await tester.pumpWidget(app(const AgpeyaPage(), AppLocales.ar));
      await tester.pumpAndSettle();
      expect(find.text('Morning Prayer'), findsNothing);
      expect(find.text('صلاة باكر'), findsOneWidget);
      expect(Directionality.of(tester.element(find.text('صلاة باكر'))), TextDirection.rtl);
    });

    for (final e in sizes.entries) {
      testWidgets('reader on ${e.key}: ONE dropdown, in order, picking scrolls and stays in sync', (tester) async {
        tester.view.physicalSize = e.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(app(const AgpeyaHourPage(hourId: 'prime'), AppLocales.ar));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(find.byType(DropdownButton<int>), findsOneWidget);
        expect(anyDropdown, findsOneWidget, reason: 'only one dropdown');
        final box = find.byType(DropdownButton<int>);
        expect(tester.getRect(box).right, lessThanOrEqualTo(e.value.width));
        // Arabic only in the reader chrome
        expect(find.text('صلاة باكر'), findsWidgets);
        expect(find.textContaining('Morning'), findsNothing);
        expect(find.textContaining('Introduction'), findsNothing);

        await tester.tap(box);
        await tester.pumpAndSettle();
        // headings + prayers, in the prayer's order: the psalm heading comes after Thanksgiving, before Psalm 50
        final order = ['مقدمة كل ساعة', 'صلاة الشكر', 'المزامير', 'المزمور الخمسون', 'هلم نسجد', 'المزمور الأول']; // 'Psalm 1' is in the second run of psalms
        final ys = [for (final n in order) tester.getTopLeft(n == 'المزامير' ? find.text(n).first : find.text(n).last).dy];
        expect([...ys]..sort(), ys, reason: 'rows are in liturgical order');
        await tester.scrollUntilVisible(find.text('المزمور الثاني'), 80, scrollable: find.byType(Scrollable).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('المزمور الثاني').last);
        await tester.pumpAndSettle();

        final controller = tester.widget<PageView>(find.byType(PageView)).controller!;
        expect(controller.page, greaterThan(0), reason: 'picking a prayer opens its page');
        final title = find.descendant(of: find.byType(SaleebCard), matching: find.text('المزمور الثاني'));
        expect(title, findsOneWidget);
        expect(tester.getRect(title).top, greaterThanOrEqualTo(tester.getRect(box).bottom - 1), reason: 'not hidden under the bar');
        // the dropdown shows the prayer that is open
        expect(find.descendant(of: box, matching: find.text('المزمور الثاني')), findsWidgets);
        expect(find.text('مقدمة كل ساعة'), findsNothing, reason: 'the previous prayer is off the open page');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('reader in English: English text and labels only; swipe moves the selection; source footer on the last page', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(const AgpeyaHourPage(hourId: 'prime'), AppLocales.en));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(anyDropdown, findsOneWidget);
      expect(find.text('Morning Prayer'), findsWidgets);
      expect(find.text('Introduction to Every Hour'), findsWidgets);
      final body = find.descendant(of: find.byType(SaleebCard), matching: find.byType(SelectableText));
      expect(body, findsWidgets);
      for (final w in tester.widgetList<SelectableText>(body)) {
        expect(RegExp('[؀-ۿ]').hasMatch(w.data ?? ''), isFalse, reason: 'no Arabic prayer text in the English app');
      }
      expect(find.text('Source: agpeya.org (Coptic Orthodox Agpeya) — used with permission.', skipOffstage: false), findsNothing, reason: 'the footer belongs to the last prayer');

      DropdownButton<int> dd() => tester.widget<DropdownButton<int>>(find.byType(DropdownButton<int>));
      final before = dd().value;
      final pageRect = tester.getRect(find.byType(PageView));
      await tester.dragFrom(Offset(pageRect.right - 8, pageRect.bottom - 8), const Offset(-240, 0));
      await tester.pumpAndSettle();
      expect(tester.widget<PageView>(find.byType(PageView)).controller!.page, 1);
      expect(dd().value, isNot(before), reason: 'dropdown follows the reader');
      expect(find.descendant(of: find.byType(SaleebCard), matching: find.text("Lord's Prayer")), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);

      // Jump to the last prayer: its page carries the source line and the hour neighbours.
      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Conclusion of Every Hour'), 200, scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text('Conclusion of Every Hour').last);
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byType(SaleebCard), matching: find.text('Conclusion of Every Hour')), findsOneWidget);
      final pageScrollable = find.descendant(of: find.byType(PageView), matching: find.byType(ListView)).last;
      final scrollable = tester.state<ScrollableState>(find.descendant(of: pageScrollable, matching: find.byType(Scrollable)).first);
      expect(scrollable.position.maxScrollExtent, greaterThan(0), reason: 'the last prayer and its footer exceed the phone viewport');
      scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(find.text('Source: agpeya.org (Coptic Orthodox Agpeya) — used with permission.'), findsOneWidget);
      expect(find.text('Previous hour'), findsOneWidget);
      expect(find.text('Next hour'), findsOneWidget);
      final prev = find.ancestor(of: find.text('Previous hour'), matching: find.byType(TextButton));
      final next = find.ancestor(of: find.text('Next hour'), matching: find.byType(TextButton));
      expect(tester.widget<TextButton>(prev).onPressed, isNull, reason: 'Prime is the first hour');
      expect(tester.widget<TextButton>(next).onPressed, isNotNull, reason: 'Terce follows Prime');
    });

    testWidgets('Midnight in the Arabic app keeps the source\'s English-only passages, as English', (tester) async {
      tester.view.physicalSize = const Size(820, 1180);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(const AgpeyaHourPage(hourId: 'midnight'), AppLocales.ar));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(anyDropdown, findsOneWidget);
      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      expect(find.text('Opening Prayer'), findsWidgets);
    });
  });
}
