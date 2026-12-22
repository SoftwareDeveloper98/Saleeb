import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';

/// Device-local font size for Agpeya reading. It is stored independently from
/// the Bible's reading appearance so each reader can be tuned separately.
class AgpeyaReadingCubit extends Cubit<double> {
  AgpeyaReadingCubit({required LocalStorage storage})
    : _storage = storage,
      super(defaultFontSize) {
    unawaited(_load());
  }

  static const double defaultFontSize = 20;
  static const double minFontSize = 16;
  static const double maxFontSize = 34;
  static const double step = 2;

  final LocalStorage _storage;
  bool _changed = false;

  static const _key = 'agpeya_prefs';

  Future<void> _load() async {
    final data = _storage.readJson(_key);
    if (isClosed || _changed || data is! Map<String, dynamic>) return;
    final stored = (data['fontSize'] as num?)?.toDouble();
    if (stored == null) return;
    emit(stored.clamp(minFontSize, maxFontSize).toDouble());
  }

  void increase() =>
      _set((state + step).clamp(minFontSize, maxFontSize).toDouble());

  void decrease() =>
      _set((state - step).clamp(minFontSize, maxFontSize).toDouble());

  void reset() => _set(defaultFontSize);

  void _set(double value) {
    if (value == state) return;
    _changed = true;
    emit(value);
    unawaited(_storage.writeJson(_key, {'fontSize': value}));
  }
}
