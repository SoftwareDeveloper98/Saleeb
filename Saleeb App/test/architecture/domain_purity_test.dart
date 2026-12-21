import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Architecture guard for the domain layer of Saleeb App.
///
/// Files under any `lib/**/domain/` directory may import only:
/// - Dart SDK libraries (`dart:`),
/// - relative files inside the same directory,
/// - this package (`package:saleeb_app/...`) as long as the target is not a
///   feature's `data/` or `presentation/` directory,
/// - `package:equatable/equatable.dart`, `package:meta/meta.dart` and
///   `package:flutter/foundation.dart` (used by domain contracts that expose
///   `Listenable` / `ChangeNotifier`).
///
/// Everything else - Flutter UI, Dio, shared_preferences, state management,
/// the service locator - must stay out of the domain layer. Add a domain
/// interface and implement it in `data/` instead.
void main() {
  const Set<String> allowedPackagePrefixes = <String>{
    'package:saleeb_app/',
    'package:equatable/',
    'package:meta/',
    'package:flutter/foundation.dart',
  };
  final RegExp directive = RegExp(
    r"""^\s*(?:import|export)\s+['"]([^'"]+)['"]""",
  );

  String codeOnly(String line) {
    final int idx = line.indexOf('//');
    return idx == -1 ? line : line.substring(0, idx);
  }

  String normalize(String path) => path.replaceAll(r'\', '/');

  group('architecture guard', () {
    test('domain layer imports only allow-listed packages and layers', () {
      final List<String> violations = <String>[];
      final Directory libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue, reason: 'lib/ directory not found');

      int scanned = 0;
      for (final FileSystemEntity entity in libDir.listSync(recursive: true)) {
        if (entity is! File) continue;
        final String path = normalize(entity.path);
        if (!path.endsWith('.dart')) continue;
        if (!path.contains('/domain/')) continue;
        if (path.endsWith('.g.dart') || path.endsWith('.freezed.dart')) {
          continue;
        }
        scanned++;

        final List<String> lines = entity.readAsLinesSync();
        for (int i = 0; i < lines.length; i++) {
          final Match? match = directive.firstMatch(codeOnly(lines[i]));
          if (match == null) continue;
          final String uri = match.group(1)!;
          final String? violation = _checkUri(uri, allowedPackagePrefixes);
          if (violation != null) {
            violations.add('$path:${i + 1}: $violation (${uri.trim()})');
          }
        }
      }

      expect(
        scanned,
        greaterThan(0),
        reason: 'No domain files found - the guard should scan something.',
      );
      expect(
        violations,
        isEmpty,
        reason:
            'Domain files must not depend on transport, storage or UI layers. '
            'Declare a domain interface and implement it in data/ instead:\n'
            '${violations.join('\n')}',
      );
    });
  });
}

String? _checkUri(String uri, Set<String> allowedPackagePrefixes) {
  if (uri.startsWith('dart:')) return null;
  // Relative imports stay inside the same domain directory.
  if (!uri.contains(':')) return null;

  if (uri.startsWith('package:saleeb_app/features/')) {
    if (uri.contains('/data/') || uri.contains('/presentation/')) {
      return 'domain may not import feature data/presentation';
    }
    return null;
  }
  if (uri.startsWith('package:saleeb_app/')) return null;

  for (final String prefix in allowedPackagePrefixes) {
    if (prefix == 'package:saleeb_app/') continue;
    if (prefix.endsWith('/') ? uri.startsWith(prefix) : uri == prefix) {
      return null;
    }
  }
  return 'package not allow-listed for the domain layer';
}
