import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/community/presentation/widgets/feed_video_tile.dart';

void main() {
  test('autoplay chooses only a sufficiently visible video and favors the most visible', () {
    expect(mostVisibleFeedVideo({'below': 0.54}), isNull);
    expect(
      mostVisibleFeedVideo({'first': 0.7, 'second': 0.9, 'third': 0.3}),
      'second',
    );
    expect(mostVisibleFeedVideo({'visible': 0.55}), 'visible');
  });
}
