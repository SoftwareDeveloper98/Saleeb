# Contributing to Saleeb

1. Create a feature branch from `main`.
2. Keep the feature-first Clean Architecture (see `docs/ARCHITECTURE.md`): no business logic in
   widgets, no `Dio` or storage packages in the UI, no repository calls from widgets, and no hard-coded
   or faked demo data. The import guards in `test/architecture/` enforce domain purity and layer
   boundaries.
3. Demo data belongs to the backend seed
   (`Saleeb Backend/src/Saleeb.Infrastructure/Seed/Data/*.json`); the app has no mock layer. Operations
   without a backend counterpart return `ApiUnsupportedFailure` (see `docs/API_INTEGRATION_STATUS.md`).
4. Preserve the HTTP contract and error model: existing paths and status codes, camelCase DTOs, and
   RFC 7807 errors. Make API/DTO changes additive, and keep backend docs in sync when endpoints change.
5. Run before opening a PR:
   ```bash
   flutter pub get

   # Same gates as .github/workflows/flutter-checks.yml
   flutter analyze --no-pub --fatal-infos lib
   flutter test --no-pub

   # Optional full-stack gate from the workspace (backend build/tests + Flutter
   # gates; add -Live for 2x live HTTP tests against a throw-away SQLite API)
   scripts\run_qa.ps1          # or: scripts\run_qa.ps1 -Live
   ```

   The offline suite must stay green (1306 passed, 25 live tests skipped without `LIVE_*` defines, 0 failed) and `flutter analyze --no-pub --fatal-infos lib` must stay clean. Run `scripts\run_qa.ps1 -Live` when you change repositories, endpoints or backend services. See `docs/QA_TEST_PLAN.md` for the coverage matrix, harness rules and known non-gating test-file lints. Do not add new analyzer findings or test failures, and add or update tests for every behavior change.
6. UI text goes through the two l10n tables (`lib/core/l10n/translations_en.dart` and
   `translations_ar.dart`) with identical keys and placeholders (`test/core/l10n_test.dart`). Keep new
   code ASCII except intentional Arabic strings.
7. Match the visual language in `docs/DESIGN_SYSTEM.md` and the references in
   `docs/design_reference/`.
