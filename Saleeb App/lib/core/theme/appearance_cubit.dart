import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:saleeb_app/core/storage/local_storage.dart';

/// Holds the person's light / dark / system choice and persists it.
class AppearanceCubit extends Cubit<ThemeMode> {
  AppearanceCubit(this._storage) : super(_initial(_storage));

  final LocalStorage _storage;

  static const _key = 'app_theme_mode';

  static ThemeMode _initial(LocalStorage s) => switch (s.readJson(_key)) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  Future<void> setMode(ThemeMode mode) async {
    if (mode == state) return;
    emit(mode);
    await _storage.writeJson(_key, mode.name);
  }
}
