import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all registration clubs have a bundled logo asset', () async {
    final manifest = jsonDecode(
      await rootBundle.loadString(
        'assets/images/football/club_logos_manifest.json',
      ),
    ) as List<dynamic>;

    expect(manifest, hasLength(185));
    final ids = <String>{};
    for (final entry in manifest) {
      final club = entry as Map<String, dynamic>;
      expect(ids.add(club['id'] as String), isTrue, reason: 'duplicate club ID');
      await rootBundle.load(club['asset'] as String);
    }
    expect(
      manifest.where((entry) => (entry as Map)['type'] == 'club-crest'),
      hasLength(168),
    );
    expect(
      manifest.where((entry) => (entry as Map)['type'] == 'generated-monogram'),
      hasLength(6),
    );
    expect(
      manifest.where((entry) => (entry as Map)['type'] == 'user-provided-crest'),
      hasLength(11),
    );
  });
}
