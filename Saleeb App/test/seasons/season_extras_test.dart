import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/app_design.dart';
import 'package:saleeb_app/core/theme/app_look.dart';
import 'package:saleeb_app/core/theme/app_theme.dart';
import 'package:saleeb_app/core/theme/saleeb_palette.dart';
import 'package:saleeb_app/core/theme/season_palette.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_header.dart';
import 'package:saleeb_app/features/seasons/domain/season_models.dart';
import 'package:saleeb_app/features/seasons/domain/season_resolver.dart';
import 'package:saleeb_app/features/seasons/domain/season_theme.dart';
import 'package:saleeb_app/features/seasons/presentation/season_decorations.dart';
import 'package:saleeb_app/features/seasons/presentation/season_effects.dart';

List<Map<String, dynamic>> _read(String name) => [
  for (final j in jsonDecode(File('test/fixtures/seasons/$name.json').readAsStringSync()) as List)
    Map<String, dynamic>.from(j as Map),
];

void main() {
  tearDown(() => AppColors.applyPalette(SeasonPalette.classic));

  group('theme shape tokens', () {
    test('shape defaults and bad values fall back to the classic look', () {
      expect(ThemeShape.classic.card, ThemeShape.rounded);
      expect(ThemeShape.classic.header, ThemeShape.gradient);
      final bad = ThemeShape.fromJson({'card': 'banana', 'header': 7});
      expect(bad, ThemeShape.classic);
      const shape = ThemeShape(card: ThemeShape.paper, header: ThemeShape.image);
      expect(ThemeShape.fromJson(shape.toJson()), shape);
      expect(shape.toJson(), {'card': 'paper', 'header': 'image'});
    });

    test('season theme keeps shape fields through JSON', () {
      const theme = SeasonTheme(
        id: 't1',
        nameAr: 'ثيم',
        nameEn: 'Theme',
        palette: {},
        shape: ThemeShape(card: ThemeShape.glass, header: ThemeShape.solid),
      );
      final back = SeasonTheme.fromJson(jsonDecode(jsonEncode(theme.toJson())) as Map<String, dynamic>);
      expect(back.shape, theme.shape);
      final legacy = SeasonTheme.fromJson({'id': 'old', 'palette': {}});
      expect(legacy.shape, ThemeShape.classic);
    });
  });

  group('effects and decorations', () {
    test('effect glyph value round-trips and empty values are dropped', () {
      const fx = ThemeEffect(type: 'icons', value: 'redeem', intensity: 0.4, speed: 1.2);
      final back = ThemeEffect.fromJson(jsonDecode(jsonEncode(fx.toJson())) as Map<String, dynamic>);
      expect(back.value, 'redeem');
      expect(back.toJson()['value'], 'redeem');
      const plain = ThemeEffect(type: 'snow');
      expect(plain.toJson().containsKey('value'), isFalse);
      expect(ThemeEffect.fromJson({'type': 'icons', 'value': '  '}).value, isNull);
    });

    test('every fixture theme uses known effect types and icon glyphs', () {
      for (final j in _read('themes')) {
        final t = SeasonTheme.fromJson(j);
        for (final e in t.effects) {
          expect(seasonEffectTypes.contains(e.type), isTrue, reason: '${t.id}: ${e.type}');
          if (e.type == 'icons') {
            expect(seasonIcons.containsKey(e.value), isTrue, reason: '${t.id}: ${e.value}');
          }
        }
        for (final d in t.decorations) {
          expect(seasonDecorationKinds.contains(d.kind), isTrue, reason: '${t.id}: ${d.kind}');
          if (d.kind == 'pattern' || d.kind == 'border') {
            expect(seasonIcons.containsKey(d.value), isTrue, reason: '${t.id}: ${d.value}');
          }
        }
      }
    });

    test('new effects and decorations ship with the built-in occasions', () {
      final themes = [for (final j in _read('themes')) SeasonTheme.fromJson(j)];
      final occasions = themes.where((t) => t.id.startsWith('occasion_')).toList();
      expect(occasions, hasLength(5));
      final types = {for (final t in occasions) for (final e in t.effects) e.type};
      expect(types, containsAll(['lanterns', 'stars', 'bokeh', 'icons', 'doves', 'petals', 'dust']));
      final kinds = {for (final t in occasions) for (final d in t.decorations) d.kind};
      expect(kinds, containsAll(['icon', 'pattern', 'border', 'ribbon']));
      final shapes = {for (final t in occasions) t.shape.card};
      expect(shapes, containsAll([ThemeShape.rounded, ThemeShape.paper, ThemeShape.glass, ThemeShape.sharp]));
    });
  });

  group('occasion seasons', () {
    final seasons = [for (final j in _read('seasons')) SeasonDefinition.fromJson(j)];

    test('occasions are shipped off by default and wait for the admin', () {
      final all = [for (final j in _read('seasons')) SeasonDefinition.fromJson(j)];
      final occasions = all.where((s) => s.kind == SeasonKind.occasion).toList();
      expect(occasions, hasLength(5));
      expect(occasions.every((s) => !s.enabled && s.builtIn), isTrue);
      final r = SeasonResolver(seasons: all);
      expect(r.resolve(DateTime.utc(2026, 9, 10)).season.id, isNot(startsWith('occasion_')));
      expect(r.resolve(DateTime.utc(2027, 2, 20)).season.id, isNot(startsWith('occasion_')));
    });

    test('an enabled occasion wins on its day when its priority is raised, and every day stays valid', () {
      // Occasions ship with a low priority so the Church calendar wins by
      // default; an admin who wants an occasion to show during Lent or a feast
      // raises its priority.
      final enabled = [for (final s in seasons) s.kind == SeasonKind.occasion ? s.copyWith(enabled: true, priority: 90) : s];
      final r = SeasonResolver(seasons: enabled);
      expect(r.resolve(DateTime.utc(2026, 9, 10)).season.id, 'occasion_back_to_school');
      expect(r.resolve(DateTime.utc(2027, 3, 21)).season.id, 'occasion_mothers_day');
      expect(r.resolve(DateTime.utc(2027, 2, 20)).season.id, 'occasion_ramadan');
      for (var i = 0; i < 366 * 2; i++) {
        final day = DateTime.utc(2026, 1, 1).add(Duration(days: i));
        expect(r.resolve(day).season.id, isNotEmpty);
      }
    });
  });

  group('shape look and palette blend', () {
    test('card styles map to tokens without changing text sizes', () {
      final rounded = SaleebLook.ofPalette(dark: false);
      expect(rounded.cardRadius, AppRadii.card);
      final sharp = SaleebLook.ofPalette(dark: false, shape: const ThemeShape(card: ThemeShape.sharp));
      final glass = SaleebLook.ofPalette(dark: false, shape: const ThemeShape(card: ThemeShape.glass));
      final paper = SaleebLook.ofPalette(dark: false, shape: const ThemeShape(card: ThemeShape.paper));
      expect(sharp.cardRadius, lessThan(rounded.cardRadius));
      expect(paper.cardRadius, lessThan(rounded.cardRadius));
      expect(sharp.controlRadius, lessThan(rounded.controlRadius));
      expect(glass.cardBorder, isNot(rounded.cardBorder));
      expect(paper.cardBorder, isNot(rounded.cardBorder));
      expect(paper.cardShadow.first.blurRadius, lessThan(rounded.cardShadow.first.blurRadius));
      expect(glass.headerStyle, ThemeShape.gradient);
    });

    test('theme builder exposes the theme shape in the extension', () {
      final theme = AppTheme.lightFor(const ThemeShape(card: ThemeShape.paper, header: ThemeShape.glass), headerImage: 'assets/x.png');
      final look = theme.extension<SaleebLook>()!;
      expect(look.cardStyle, ThemeShape.paper);
      expect(look.headerStyle, ThemeShape.glass);
      expect(look.headerImage, 'assets/x.png');
      expect(look.isDark, isFalse);
      expect(AppTheme.darkFor(const ThemeShape(card: ThemeShape.sharp)).brightness, Brightness.dark);
    });

    test('palette and look interpolate colour by colour', () {
      final a = SeasonPalette.classic;
      final b = SeasonPalette.darkFrom(a);
      final mid = SeasonPalette.lerp(a, b, 0.5);
      expect(mid.primary, Color.lerp(a.primary, b.primary, 0.5));
      expect(mid.textDark, Color.lerp(a.textDark, b.textDark, 0.5));
      final ext = SaleebPalette(palette: a, isDark: false).lerp(SaleebPalette(palette: b, isDark: true), 0.25);
      expect(ext.palette.background, Color.lerp(a.background, b.background, 0.25));
      expect(ext.isDark, isFalse);
      final lookA = SaleebLook.ofPalette(dark: false);
      final lookB = SaleebLook.ofPalette(dark: true, shape: const ThemeShape(card: ThemeShape.sharp));
      final lookMid = lookA.lerp(lookB, 0.25);
      expect(lookMid.cardRadius, lessThan(lookA.cardRadius));
      expect(lookMid.cardStyle, lookA.cardStyle);
    });
  });

  group('responsive widgets', () {
    Widget host(Widget child, {Size size = const Size(320, 568), double textScale = 2.0, ThemeData? theme}) => MaterialApp(
      theme: theme ?? AppTheme.light,
      builder: (context, inner) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: inner ?? const SizedBox.shrink(),
      ),
      home: Scaffold(body: SizedBox(width: size.width, height: size.height, child: child)),
    );

    testWidgets('paper card is flat with a sharper radius', (tester) async {
      await tester.pumpWidget(
        host(
          const SaleebCard(child: Text('paper card')),
          size: const Size(390, 844),
          textScale: 1.0,
          theme: AppTheme.lightFor(const ThemeShape(card: ThemeShape.paper)),
        ),
      );
      final ink = tester.widget<Ink>(find.descendant(of: find.byType(SaleebCard), matching: find.byType(Ink)).first);
      final decoration = ink.decoration! as BoxDecoration;
      expect(decoration.borderRadius, BorderRadius.circular(14));
      expect(decoration.gradient, isNull);
      expect(decoration.color, isNotNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('glass header fits a 320 px screen with 2x text', (tester) async {
      await tester.pumpWidget(
        host(
          SaleebHeader(title: 'عنوان طويل للاختبار على شاشة صغيرة', subtitle: 'وصف قصير', onBack: () {}),
          theme: AppTheme.lightFor(const ThemeShape(card: ThemeShape.glass, header: ThemeShape.glass)),
        ),
      );
      expect(find.text('عنوان طويل للاختبار على شاشة صغيرة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('image header falls back cleanly with and without art', (tester) async {
      for (final art in [null, 'assets/missing.png']) {
        await tester.pumpWidget(
          host(
            SaleebHeader(title: 'Title', onBack: () {}),
            size: const Size(320, 568),
            textScale: 1.0,
            theme: AppTheme.lightFor(const ThemeShape(header: ThemeShape.image), headerImage: art),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('every effect type paints on a phone and on a wide screen', (tester) async {
      final effects = [
        for (final t in seasonEffectTypes)
          if (t != 'none') ThemeEffect(type: t, intensity: 0.8, speed: 1.0, value: t == 'icons' ? 'star' : null),
      ];
      for (final size in [const Size(320, 568), const Size(1024, 768)]) {
        addTearDown(tester.view.reset);
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SeasonEffectsOverlay(effects: effects, enabled: true),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 40));
        expect(tester.takeException(), isNull, reason: '$size');
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets('effects render nothing when disabled or animations are off', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SeasonEffectsOverlay(effects: const [ThemeEffect(type: 'snow')], enabled: false),
          ),
        ),
      );
      expect(find.descendant(of: find.byType(SeasonEffectsOverlay), matching: find.byType(CustomPaint)), findsNothing);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: SeasonEffectsOverlay(effects: const [ThemeEffect(type: 'snow')], enabled: true),
            ),
          ),
        ),
      );
      expect(find.descendant(of: find.byType(SeasonEffectsOverlay), matching: find.byType(CustomPaint)), findsNothing);
    });

    testWidgets('all decoration kinds fit 320 px with 2x text', (tester) async {
      const decorations = [
        ThemeDecoration(kind: 'icon', value: 'redeem', size: 64),
        ThemeDecoration(kind: 'cross', value: '', size: 48),
        ThemeDecoration(kind: 'pattern', value: 'star', size: 42, opacity: 0.06),
        ThemeDecoration(kind: 'border', value: 'palm', alignment: 'bottomEnd', size: 20, opacity: 0.1),
        ThemeDecoration(kind: 'ribbon', value: '', alignment: 'topStart', size: 56, opacity: 0.2),
        ThemeDecoration(kind: 'ribbon', value: '', alignment: 'bottomEnd', size: 56, opacity: 0.2),
      ];
      for (final rtl in [false, true]) {
        await tester.pumpWidget(
          host(
            const SeasonDecorationLayer(decorations: decorations),
          ).withDirection(rtl ? TextDirection.rtl : TextDirection.ltr),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'rtl=$rtl');
      }
    });
  });
}

extension on Widget {
  Widget withDirection(TextDirection direction) => Directionality(textDirection: direction, child: this);
}
