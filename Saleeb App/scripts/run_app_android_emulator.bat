@echo off
rem Android emulator or a phone on USB against the API on this PC.
rem adb reverse makes 127.0.0.1:5299 on the device reach port 5299 on this PC
rem (the debug build also does this by itself; this line covers a device connected later).
adb reverse tcp:5299 tcp:5299
flutter run -t lib/main_production.dart --dart-define-from-file=env/production.emulator.json
