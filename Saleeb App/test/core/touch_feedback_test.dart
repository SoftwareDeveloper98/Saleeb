import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/feedback/touch_feedback.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TouchFeedback.configure(soundsEnabled: true);
  });

  test('touch sounds default on and can be persisted off', () async {
    final storage = LocalStorage(await SharedPreferences.getInstance());

    expect(storage.touchSoundsEnabled, isTrue);
    await storage.setTouchSoundsEnabled(false);
    TouchFeedback.configure(soundsEnabled: storage.touchSoundsEnabled);

    expect(storage.touchSoundsEnabled, isFalse);
    expect(TouchFeedback.soundsEnabled, isFalse);
  });

  test('touch sound setting can be re-enabled', () async {
    final storage = LocalStorage(await SharedPreferences.getInstance());
    await storage.setTouchSoundsEnabled(false);
    await storage.setTouchSoundsEnabled(true);

    TouchFeedback.configure(soundsEnabled: storage.touchSoundsEnabled);

    expect(TouchFeedback.soundsEnabled, isTrue);
  });
}
