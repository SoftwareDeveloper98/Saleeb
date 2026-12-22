import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';
import 'package:saleeb_app/features/agpeya/presentation/cubit/agpeya_reading_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalStorage storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = LocalStorage(await SharedPreferences.getInstance());
  });

  test('Agpeya font size is persisted and bounded', () async {
    final first = AgpeyaReadingCubit(storage: storage);
    for (var i = 0; i < 20; i++) {
      first.increase();
    }
    expect(first.state, AgpeyaReadingCubit.maxFontSize);
    await Future<void>.delayed(Duration.zero);

    final restored = AgpeyaReadingCubit(storage: storage);
    await Future<void>.delayed(Duration.zero);
    expect(restored.state, AgpeyaReadingCubit.maxFontSize);

    for (var i = 0; i < 20; i++) {
      restored.decrease();
    }
    expect(restored.state, AgpeyaReadingCubit.minFontSize);
    restored.reset();
    expect(restored.state, AgpeyaReadingCubit.defaultFontSize);

    await first.close();
    await restored.close();
  });
}
