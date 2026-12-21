import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Architecture guard for cross-layer rules in Saleeb App.
///
/// 1. `BuildContext` must never appear in domain, use-case, BLoC or Cubit
///    code (widgets/pages own context, business logic does not).
/// 2. No bare `print(...)` anywhere in `lib/` - failures go through the
///    structured error/failure channel and debug logging goes through
///    `debugPrint`/`LoggerService`-style helpers.
/// 3. Presentation and shared widgets never import transport/storage client
///    packages directly (`dio`, `shared_preferences`,
///    `flutter_secure_storage`, `sqflite`, `path_provider`) - repositories in
///    `data/` do.
/// 4. Presentation and shared widgets never import a feature's `data/`
///    directory; they depend on domain interfaces plus the DI container.
void main() {
  final RegExp barePrint = RegExp(r'(?<![\w.])print\(');
  final RegExp directive = RegExp(
    r"""^\s*(?:import|export)\s+['"]([^'"]+)['"]""",
  );
  const List<String> bannedClientPackages = <String>[
    'dio',
    'shared_preferences',
    'flutter_secure_storage',
    'sqflite',
    'path_provider',
  ];

  List<String> dartFilesUnder(String root) {
    final Directory dir = Directory(root);
    if (!dir.existsSync()) return const <String>[];
    return dir
        .listSync(recursive: true)
        .whereType<File>()
        .map((File f) => f.path.replaceAll(r'\', '/'))
        .where(
          (String p) =>
              p.endsWith('.dart') &&
              !p.endsWith('.g.dart') &&
              !p.endsWith('.freezed.dart') &&
              !p.contains('/gen/'),
        )
        .toList();
  }

  /// Removes line comments so documentation mentioning a banned construct is
  /// not a false positive.
  String codeOnly(String line) {
    final int idx = line.indexOf('//');
    return idx == -1 ? line : line.substring(0, idx);
  }

  group('layer lint', () {
    test('no BuildContext in domain, use-case, BLoC or Cubit code', () {
      final RegExp logicLayer = RegExp(r'/(domain|usecases?|bloc|cubit)/');
      final List<String> violations = <String>[];
      for (final String path in dartFilesUnder('lib')) {
        if (!logicLayer.hasMatch(path)) continue;
        final List<String> lines = File(path).readAsLinesSync();
        for (int i = 0; i < lines.length; i++) {
          if (codeOnly(lines[i]).contains('BuildContext')) {
            violations.add('$path:${i + 1}: ${lines[i].trim()}');
          }
        }
      }
      expect(
        violations,
        isEmpty,
        reason:
            'BuildContext in domain/usecase/bloc/cubit code violates the '
            'layer rules - pass data, not widget context:\n'
            '${violations.join('\n')}',
      );
    });

    test('no bare print() in lib', () {
      final List<String> violations = <String>[];
      for (final String path in dartFilesUnder('lib')) {
        final List<String> lines = File(path).readAsLinesSync();
        for (int i = 0; i < lines.length; i++) {
          if (barePrint.hasMatch(codeOnly(lines[i]))) {
            violations.add('$path:${i + 1}: ${lines[i].trim()}');
          }
        }
      }
      expect(
        violations,
        isEmpty,
        reason: 'print() is banned in lib/:\n${violations.join('\n')}',
      );
    });

    test('presentation and widgets do not import client packages', () {
      final List<String> violations = <String>[];
      for (final String path in dartFilesUnder('lib')) {
        if (!path.contains('/presentation/') &&
            !path.contains('/core/widgets/')) {
          continue;
        }
        final List<String> lines = File(path).readAsLinesSync();
        for (int i = 0; i < lines.length; i++) {
          final Match? match = directive.firstMatch(codeOnly(lines[i]));
          if (match == null) continue;
          final String uri = match.group(1)!;
          if (!uri.startsWith('package:')) continue;
          final String package = uri.substring('package:'.length).split('/').first;
          if (bannedClientPackages.contains(package)) {
            violations.add('$path:${i + 1}: ${lines[i].trim()}');
          }
        }
      }
      expect(
        violations,
        isEmpty,
        reason:
            'Presentation/widgets must go through repositories in data/ '
            'instead of importing client packages directly:\n'
            '${violations.join('\n')}',
      );
    });

    test('presentation and widgets do not import feature data/ files', () {
      final RegExp featureData = RegExp(
        r'^package:saleeb_app/features/[^/]+/data/',
      );
      final List<String> violations = <String>[];
      for (final String path in dartFilesUnder('lib')) {
        if (!path.contains('/presentation/') &&
            !path.contains('/core/widgets/')) {
          continue;
        }
        final List<String> lines = File(path).readAsLinesSync();
        for (int i = 0; i < lines.length; i++) {
          final Match? match = directive.firstMatch(codeOnly(lines[i]));
          if (match == null) continue;
          if (featureData.hasMatch(match.group(1)!)) {
            violations.add('$path:${i + 1}: ${lines[i].trim()}');
          }
        }
      }
      expect(
        violations,
        isEmpty,
        reason:
            'Presentation/widgets must depend on domain interfaces (and the '
            'DI container), not feature data/ classes:\n'
            '${violations.join('\n')}',
      );
    });
  });
}
