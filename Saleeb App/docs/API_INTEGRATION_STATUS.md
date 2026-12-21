# API integration status

**The Flutter app has no mock layer.** Every repository registered in `lib/app/injection_container.dart` is a
`Remote*` implementation that talks to the ASP.NET Core API (`API_BASE_URL`, see `env/README.md`). A failed call returns a
`Failure` that the screen shows as a loading/empty/error state; nothing falls back to local or invented data.
Demo data lives only in the backend seed (`Seed__DemoData=true`, `Saleeb Backend/src/Saleeb.Infrastructure/Seed/Data/*.json`); it covers all five user types (student, servant, assistant secretary, secretary and demo admin `ADM-1001`) with the shared `Seed__DemoPassword`.

Run: Visual Studio F5 on `Saleeb Backend\Saleeb.sln` or `scripts/run_backend.bat [production]` (SQL Server `.` → `OsretSaleeb`, secrets from user secrets), then
`scripts/run_app_local.bat` (Chrome) or `scripts/run_app_android_emulator.bat`.

## Modules (all on the API)

Auth (incl. recovery-code reset `auth/password-reset/request|confirm`), shop + wallet + shop admin (products, categories,
offers, banners, config, orders, ledger, audit), rewards CRUD, notifications, attendance (incl. re-open a closed session),
gamification (per-family config with enforced `servantMaxPoints`, competitions incl. multi-group and cross-family +
join / results publishing, challenges with extra metadata, submissions, achievements, leaderboards incl. the global
board, audit), legacy engagement (`api/v1/engagement`: achievements, challenges join/complete, daily spin, offers,
rewards, redemptions), community feed + interaction (reactions, saved, shares, post/comment `authorRole`,
reel `durationSeconds`/`thumbnailUrl`, comment categories/templates), moderation (reports, notes, warnings, log,
blocking), events (student + management), student home + home layout workflow (draft, approval, schedule, publish,
history), daily verse, in-app tours, hot campaigns, lucky wheel, chat, reels, social (friends, public profile, `canChat`,
rejected/cancelled request states), my account / profile, dashboard + user admin (incl. custom role and account breakdown
fields), accounts + password reset requests (incl. breakdown fields, custom role, reassignment, copy audit log, account
history), organisation tree + audit, about, family content approval policy + audit trail
(`families/{f}/content-policy[/audit]`), **seasons** (`api/v1/seasons`: built-in catalog + admin edits, public read),
**onboarding** (`api/v1/onboarding`: published pages public, editor admin-only), permissions (server-side enforcement:
catalogue, per-user delegation, server-backed workspace `permissions/workspace[/reset]`, custom staff roles
`permissions/custom-roles`, `permissions/users/{id}/custom-role`).

## Static content that ships inside the app (not a stand-in for server data)

* `assets/content/agpeya/*`, `assets/content/bible/bible_canon.json`: liturgical/scripture text and metadata.
* `assets/content/onboarding/onboarding_config.json`: the first-run pages shown when the server has none published or is
  unreachable (first run must never be blocked). Read through `ShippedJson`.

## Not supported by the API (returns `ApiUnsupportedFailure`, never faked)

* Community: comments on targets other than posts/reels (`community.comment.<target>`).
* Reels: uploading from a source that is neither a file nor a blob (`reels.uploadSource`).

## Verification status

Full QA strategy, coverage matrix and commands: `docs/QA_TEST_PLAN.md`.

* Backend: `dotnet build Saleeb.sln -c Release` = 0 warnings / 0 errors; `dotnet test Saleeb.sln -c Release` = 227 tests
  (11 architecture + 84 unit + 132 integration, including `DemoSeedTests` which boots the demo data set and calls the new
  APIs), all passing on SQLite. `dotnet ef migrations has-pending-model-changes`: none; 24 migrations, 85 tables,
  150 indexes; `docs/swagger.json` + `docs/API_Documentation.md` regenerated (428 operations across 36 areas) and
  `node tools/generate-api-docs.mjs --check` passes.
* Flutter: `flutter analyze --no-pub lib` reports 0 issues. Full offline `flutter test --no-pub`: 1223 passed, 25 skipped
  (live tests without `LIVE_*` defines), 0 failed across 85 offline test files (repository/cubit/bloc/unit/widget and
  architecture suites). Full-repo `flutter analyze --no-pub` additionally reports 48 non-error style lints across 15 QA
  test files (6 warnings, 42 infos; 0 errors, 0 findings in `lib/`), documented in `docs/QA_TEST_PLAN.md`. The 59
  comment-only stubs left from the retired mock layer and the empty `lib/core/mock` directory were removed; production
  still has no mock repositories.
* Live tests (`@Tags(['live'])`, real HTTP against the running backend on SQLite) cover auth/refresh/register, accounts and
  reset, chat, community/org/home/dashboard/home-config/user-admin, gamification, hot campaigns, interaction/publishing,
  rewards/attendance/onboarding, moderation, notifications/attendance QR, org extras, reels, family/staff/competition/about,
  seasons/content policy, shop/shop extras, social profile, tours, daily verse and wheel: 20 files, 25 tests. They are
  skipped without defines and are run twice against the same freshly seeded database by
  `Saleeb App/scripts/run_qa.ps1 -Live` (or `scripts/run_qa.sh --live`), which starts a throw-away SQLite API, waits for
  `/health/ready` and cleans up the process, database and logs. Last local run: both passes green (25/25 each).
* **Not verified:** the backend integration suite against a standalone SQL Server 2022/Testing server (all 227 tests ran on
  SQLite; the schema itself was verified on SQL Server LocalDB via `dotnet ef database update`, the plain EF script and
  `Saleeb Backend/database/Saleeb_idempotent.sql` applied fresh and re-run - 24 migrations, 85 application tables,
  0 errors), a real emulator/device build, the mobile camera QR flow, and the GitHub Actions workflows on GitHub (the
  workspace is not a git repository; the same commands were run locally).
