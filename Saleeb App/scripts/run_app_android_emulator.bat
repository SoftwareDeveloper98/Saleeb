@echo off
rem Android emulator against the API on the host machine (10.0.2.2 = host).
flutter run -t lib/main_production.dart --dart-define-from-file=env/production.emulator.json
