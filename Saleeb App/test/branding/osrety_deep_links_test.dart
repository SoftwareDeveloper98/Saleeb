import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/routing/deep_links.dart';

void main() {
  test('new share links use the Osrety scheme', () {
    expect(DeepLinks.scheme('/shared/events/EV-01'), 'osrety://open/shared/events/EV-01');
    expect(DeepLinks.toPath('osrety://open/shared/events/EV-01'), '/shared/events/EV-01');
  });

  test('legacy Saleeb scheme links remain compatible', () {
    expect(DeepLinks.toPath('saleeb://open/shared/events/EV-01'), '/shared/events/EV-01');
  });
}
