import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/constants/app_colors.dart';
import 'package:saleeb_app/core/theme/app_look.dart';
import 'package:saleeb_app/core/theme/app_theme.dart';
import 'package:saleeb_app/core/theme/season_palette.dart';
import 'package:saleeb_app/core/theme/time_of_day_tint.dart';
import 'package:saleeb_app/core/widgets/animations.dart';
import 'package:saleeb_app/core/widgets/saleeb_card.dart';
import 'package:saleeb_app/core/widgets/saleeb_segmented.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';

void main() {
  tearDown(() => AppColors.applyPalette(SeasonPalette.classic));

  group('raw colour guard', () {
    test('screens and widgets use AppColors tokens, never raw colours', () {
      final root = Directory('lib');
      expect(root.existsSync(), isTrue);
      final violations = <String>[];
      final patterns = [
        RegExp(r'\bColors\.[A-Za-z0-9_]+'),
        RegExp(r'\bColor\(\s*0x'),
        RegExp(r'\bColor\.fromARGB'),
        RegExp(r'\bColor\.fromRGBO'),
      ];
      for (final entity in root.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final path = entity.path.replaceAll('\\', '/');
        if (path.startsWith('lib/core/constants/') ||
            path.startsWith('lib/core/theme/')) {
          continue;
        }
        final lines = entity.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i].replaceAll('Colors.transparent', '');
          for (final pattern in patterns) {
            if (pattern.hasMatch(line)) {
              violations.add('$path:${i + 1}: ${lines[i].trim()}');
            }
          }
        }
      }
      expect(violations, isEmpty, reason: violations.join('\n'));
    });
  });

  group('palette scoping', () {
    test('withPalette builds under the requested mode and restores state', () {
      AppColors.applyPalette(SeasonPalette.classic);
      final seen = AppColors.withPalette(
        SeasonPalette.classic,
        dark: true,
        build: () => (AppColors.isDark, AppColors.wine.toARGB32()),
      );
      expect(seen.$1, isTrue);
      expect(
        seen.$2,
        SeasonPalette.darkFrom(SeasonPalette.classic).primary.toARGB32(),
      );
      expect(AppColors.isDark, isFalse);
      expect(identical(AppColors.palette, SeasonPalette.classic), isTrue);

      expect(
        () => AppColors.withPalette<void>(
          SeasonPalette.classic,
          dark: true,
          build: () => throw StateError('boom'),
        ),
        throwsStateError,
      );
      expect(AppColors.isDark, isFalse);
      expect(identical(AppColors.palette, SeasonPalette.classic), isTrue);
    });

    test('light and dark themes each see their own palette', () {
      AppColors.applyPalette(SeasonPalette.classic);
      final light = AppTheme.light;
      final dark = AppTheme.dark;
      expect(
        light.colorScheme.primary.toARGB32(),
        SeasonPalette.classic.primary.toARGB32(),
      );
      expect(
        dark.colorScheme.primary.toARGB32(),
        SeasonPalette.darkFrom(SeasonPalette.classic).primary.toARGB32(),
      );
      expect(light.extension<SaleebLook>()?.isDark, isFalse);
      expect(dark.extension<SaleebLook>()?.isDark, isTrue);
      // Building both did not leave the static tokens in dark mode.
      expect(AppColors.isDark, isFalse);
      expect(AppColors.wine.toARGB32(), SeasonPalette.classic.primary.toARGB32());
    });

    test('dark mode applies through the static tokens and switches back', () {
      AppColors.applyPalette(SeasonPalette.classic, dark: true);
      final dark = SeasonPalette.darkFrom(SeasonPalette.classic);
      expect(AppColors.wine.toARGB32(), dark.primary.toARGB32());
      expect(AppColors.cream.toARGB32(), dark.background.toARGB32());
      AppColors.setDark(false);
      expect(AppColors.wine.toARGB32(), SeasonPalette.classic.primary.toARGB32());
    });
  });

  group('surfaces and controls', () {
    testWidgets('featured SaleebCard gets the accent border', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: SaleebCard(featured: true, child: Text('featured')),
          ),
        ),
      );
      final ink = tester.widget<Ink>(
        find
            .descendant(of: find.byType(SaleebCard), matching: find.byType(Ink))
            .first,
      );
      final decoration = ink.decoration! as BoxDecoration;
      final border = decoration.border! as Border;
      expect(border.top.color, SeasonPalette.classic.accent);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SaleebSegmented wraps on narrow screens at 2x text', (
      tester,
    ) async {
      ThemeMode selected = ThemeMode.light;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(2),
              ),
              child: StatefulBuilder(
                builder: (context, setState) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: SaleebSegmented<ThemeMode>(
                    selected: selected,
                    segments: const [
                      SaleebSegment(
                        value: ThemeMode.system,
                        label: 'System',
                        icon: Icons.brightness_auto_outlined,
                      ),
                      SaleebSegment(
                        value: ThemeMode.light,
                        label: 'Light',
                        icon: Icons.light_mode_outlined,
                      ),
                      SaleebSegment(
                        value: ThemeMode.dark,
                        label: 'Dark',
                        icon: Icons.dark_mode_outlined,
                      ),
                    ],
                    onChanged: (mode) => setState(() => selected = mode),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('System'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);

      Semantics semanticsOf(String label) => tester
          .widgetList<Semantics>(
            find.ancestor(of: find.text(label), matching: find.byType(Semantics)),
          )
          .firstWhere((s) => s.properties.button == true);
      expect(semanticsOf('Light').properties.selected, isTrue);
      expect(semanticsOf('Dark').properties.selected, isFalse);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(selected, ThemeMode.dark);
      expect(semanticsOf('Dark').properties.selected, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TapScale still fires taps with reduced motion', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Center(
              child: TapScale(
                onTap: () => taps++,
                semanticLabel: 'Press me',
                child: const SizedBox(width: 80, height: 48),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TapScale));
      await tester.pump();
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SkeletonBox shimmers using the dark palette without leaks', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(body: SkeletonBox(height: 40)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(SkeletonBox), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });
  });

  group('time-of-day tint', () {
    test('maps each part of the day deterministically', () {
      DayPhase phaseAt(int hour) =>
          TimeOfDayTint.forTime(DateTime(2026, 6, 1, hour)).phase;
      expect(phaseAt(6), DayPhase.dawn);
      expect(phaseAt(9), DayPhase.morning);
      expect(phaseAt(13), DayPhase.midday);
      expect(phaseAt(17), DayPhase.afternoon);
      expect(phaseAt(20), DayPhase.evening);
      expect(phaseAt(23), DayPhase.night);
      expect(phaseAt(2), DayPhase.night);
    });

    test('tint is subtle and gentler on dark surfaces', () {
      const base = Color(0xFFF5F3FF);
      final tint = TimeOfDayTint.forTime(DateTime(2026, 6, 1, 20));
      final light = tint.apply(base);
      final dark = tint.apply(base, dark: true);
      expect(light, isNot(base));
      expect(
        _distance(light, base),
        greaterThan(_distance(dark, base)),
      );
      expect(tint.strength, lessThanOrEqualTo(0.1));
    });

    testWidgets('AmbientTimeScope is ignored when animations are disabled', (
      tester,
    ) async {
      TimeOfDayTint? seen;
      Widget probe() => Builder(
        builder: (context) {
          seen = AmbientTimeScope.maybeOf(context);
          return const SizedBox();
        },
      );
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: false),
          child: AmbientTimeScope(
            now: DateTime(2026, 6, 1, 20),
            enabled: true,
            child: probe(),
          ),
        ),
      );
      expect(seen?.phase, DayPhase.evening);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: AmbientTimeScope(
            now: DateTime(2026, 6, 1, 20),
            enabled: true,
            child: probe(),
          ),
        ),
      );
      expect(seen, isNull);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: false),
          child: AmbientTimeScope(
            now: DateTime(2026, 6, 1, 20),
            enabled: false,
            child: probe(),
          ),
        ),
      );
      expect(seen, isNull);
    });
  });
}

double _distance(Color a, Color b) =>
    (a.r - b.r).abs() + (a.g - b.g).abs() + (a.b - b.b).abs();
