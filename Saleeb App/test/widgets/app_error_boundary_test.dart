import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/l10n/translations_ar.dart';
import 'package:saleeb_app/core/l10n/translations_en.dart';
import 'package:saleeb_app/core/widgets/app_error_boundary.dart';

Widget _host(Widget child, {Locale locale = const Locale('en')}) =>
    MaterialApp(
      locale: locale,
      supportedLocales: AppLocales.supported,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(body: child),
    );

class _Flaky extends StatelessWidget {
  const _Flaky({required this.shouldThrow});

  final bool Function() shouldThrow;

  @override
  Widget build(BuildContext context) {
    if (shouldThrow()) throw StateError('boom');
    return const Text('SAFE');
  }
}

void main() {
  testWidgets('renders child and restores previous FlutterError.onError on dispose', (tester) async {
    final original = FlutterError.onError;
    void sentinel(FlutterErrorDetails details) {}
    FlutterError.onError = sentinel;
    try {
      await tester.pumpWidget(
        _host(const AppErrorBoundary(child: Text('HELLO'))),
      );
      await tester.pump();
      expect(find.text('HELLO'), findsOneWidget);
      expect(FlutterError.onError, isNot(sentinel));

      await tester.pumpWidget(const SizedBox.shrink());
      expect(FlutterError.onError, sentinel);
    } finally {
      FlutterError.onError = original;
    }
  });

  testWidgets('shows the localized fallback on a build error and retry remounts the child', (tester) async {
    var shouldThrow = true;
    await tester.pumpWidget(
      _host(
        AppErrorBoundary(child: _Flaky(shouldThrow: () => shouldThrow)),
      ),
    );
    // Frame 2 loads localizations and hits the failing build; the boundary
    // records the error and schedules its fallback for the next frame.
    await tester.pump();
    await tester.pump();

    expect(find.text(enStrings['state.error']!), findsOneWidget);
    expect(find.text(enStrings['state.errorMsg']!), findsOneWidget);
    expect(find.text(enStrings['common.retry']!), findsOneWidget);
    expect(tester.takeException(), isA<StateError>());

    shouldThrow = false;
    await tester.tap(find.text(enStrings['common.retry']!));
    await tester.pump();

    expect(find.text('SAFE'), findsOneWidget);
    expect(find.text(enStrings['state.error']!), findsNothing);
  });

  testWidgets('custom fallbackBuilder receives the error and can reset', (tester) async {
    var shouldThrow = true;
    Object? captured;
    StackTrace? capturedStack;
    await tester.pumpWidget(
      _host(
        AppErrorBoundary(
          fallbackBuilder: (context, error, stackTrace, reset) {
            captured = error;
            capturedStack = stackTrace;
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('CUSTOM FALLBACK'),
                  TextButton(onPressed: reset, child: const Text('RESET')),
                ],
              ),
            );
          },
          child: _Flaky(shouldThrow: () => shouldThrow),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('CUSTOM FALLBACK'), findsOneWidget);
    expect(captured, isA<StateError>());
    expect(capturedStack, isNotNull);
    expect(tester.takeException(), isA<StateError>());

    shouldThrow = false;
    await tester.tap(find.text('RESET'));
    await tester.pump();

    expect(find.text('SAFE'), findsOneWidget);
    expect(find.text('CUSTOM FALLBACK'), findsNothing);
  });

  testWidgets('default fallback follows the Arabic locale', (tester) async {
    await tester.pumpWidget(
      _host(
        AppErrorBoundary(child: _Flaky(shouldThrow: () => true)),
        locale: AppLocales.ar,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text(arStrings['state.error']!), findsOneWidget);
    expect(find.text(arStrings['common.retry']!), findsOneWidget);
    expect(find.text(arStrings['state.errorMsg']!), findsOneWidget);
    expect(tester.takeException(), isA<StateError>());
  });
}
