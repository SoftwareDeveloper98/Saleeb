import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/community/presentation/widgets/interaction_widgets.dart';

void main() {
  test('feed exposes familiar reaction emoji and localized names', () {
    expect(emojiOfReaction('like'), '👍');
    expect(emojiOfReaction('love'), '❤️');
    expect(emojiOfReaction('angry'), '😡');
    expect(nameOfReaction('like', arabic: false), 'Like');
    expect(nameOfReaction('love', arabic: true), 'حب');
    expect(nameOfReaction('angry', arabic: false), 'Angry');
  });
}
