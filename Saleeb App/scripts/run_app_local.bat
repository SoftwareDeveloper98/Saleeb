@echo off
rem Chrome against the local API on :5299 (Visual Studio F5 or scripts\run_backend.bat first).
flutter run -d chrome --web-port 8080 -t lib/main_production.dart --dart-define-from-file=env/production.localhost.json
