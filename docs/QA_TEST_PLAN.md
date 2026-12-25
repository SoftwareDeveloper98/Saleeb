# QA test plan and coverage

Last verified: 2026-12-24 on Windows (Flutter 3.50.4 / Dart 3.14.4, .NET 10
target with SDK 11.0.101, SQLite test provider). The full backend and Flutter
offline gates were re-run on that date; the end-to-end live-HTTP runs were last
exercised on 2026-12-20 against a freshly seeded database.

## 1. Strategy

The app has **no mock data layer** in production: every repository registered in
`lib/app/injection_container.dart` talks to the API. Fakes exist only under
`test/helpers/` for offline tests.

| Layer | What it proves | Where |
|---|---|---|
| Pure rules / domain units | Permission matrices, password policy, QR payloads, pagination/async state, wheel/season/hot-campaign engines, formatters | `test/core`, `test/*/*_pure_test.dart`, `test/*/*_core_test.dart`, `test/*/*_rules_test.dart`, `test/features/bible_test.dart`, `test/features/agpeya_test.dart` |
| Repository contracts | Every `Remote*Repository` maps real HTTP requests/responses/errors correctly through Dio, using a scripted `HttpClientAdapter` (no sockets) | `test/*/*_flow_test.dart`, `test/accounts/accounts_rules_test.dart`, `test/families/family_isolation_test.dart`, `test/features/*_repository_test.dart` |
| Presentation logic | BLoC/Cubit state machines (`bloc_test` + `mocktail`), loading/submitting/busy guards, stale-response handling, failure paths, timer-driven cubits | `test/auth`, `test/attendance`, `test/bible`, `test/community`, `test/competition`, `test/home`, `test/home_config`, `test/hot_campaigns`, `test/lucky_wheel`, `test/profile`, `test/reels`, `test/rewards`, `test/seasons`, `test/splash`, `test/onboarding`, `test/features/notifications_bloc_test.dart` |
| Widgets / design system | Error boundary, password strength meter, floating draggable hit-testing, dialog theme | `test/widgets`, `test/dialogs` |
| Architecture guards | Domain purity (no Flutter/Dio/storage in `domain/`), layer boundaries, no `BuildContext` in logic layers, no bare `print` | `test/architecture/domain_purity_test.dart`, `test/architecture/layer_lint_test.dart` |
| Live HTTP E2E | The real Flutter data layer against a real API, real SQLite migrations/seed, real JWT/refresh/RBAC/validation pipeline, and idempotency across two runs | `test/**/*live*_test.dart` (20 files, 25 tests) |
| Backend unit | Domain rules/options, audit stamping, storage health check, JWT error mapping, ops hardening, scripture parsing | `Saleeb Backend/tests/Saleeb.UnitTests` (100 tests) |
| Backend integration | Real request pipeline via `TestApp` on SQLite: status codes, ProblemDetails, permissions, family isolation, uniqueness/delete guards, pagination/validation, demo seed | `Saleeb Backend/tests/Saleeb.IntegrationTests` (149 tests) |
| Backend architecture | NetArchTest dependency direction and sealed controller/service rules | `Saleeb Backend/tests/Saleeb.ArchitectureTests` (11 tests) |

## 2. Running the suite

### Offline (default, no backend needed)

From `Saleeb App`:

```powershell
flutter pub get
flutter analyze --no-pub lib
flutter test --no-pub --reporter compact
```

From `Saleeb Backend`:

```powershell
dotnet build Saleeb.sln -c Release --nologo
dotnet test Saleeb.sln -c Release --no-build --nologo
node tools/generate-api-docs.mjs --check
```

Without `LIVE_*` dart-defines the 25 live tests report as skipped; the 1306
offline tests still run in full.

### One-command QA (offline + optional live)

`Saleeb App/scripts/run_qa.ps1` and `Saleeb App/scripts/run_qa.sh` run the
backend build/tests and the Flutter gates, and with `-Live` / `--live` also run
the live HTTP suite twice.

| Option (PowerShell / Bash) | Effect |
|---|---|
| `-SkipBackend` / `--skip-backend` | Skip backend build + tests |
| `-SkipFlutter` / `--skip-flutter` | Skip pub get, analyze and offline tests |
| `-SkipPubGet` / `--skip-pub-get` | Skip `flutter pub get` |
| `-Port N` / `--port N` | Live API port (default `5299`) |
| `-Live` / `--live` | Start throw-away API and run the live suite (twice) |

Examples:

```powershell
scripts\run_qa.ps1          # backend + Flutter offline gates
scripts\run_qa.ps1 -Live    # everything, including 2x live HTTP
```

```bash
bash scripts/run_qa.sh         # backend + Flutter offline gates
bash scripts/run_qa.sh --live  # everything, including 2x live HTTP
```

(Use `./scripts/run_qa.sh` when the executable bit is preserved.)

What `-Live` does:

1. Fails fast if `127.0.0.1:<port>` is already in use.
2. Creates a private temp folder with a fresh SQLite file and API logs.
3. Generates a random 48-byte JWT signing key (never written to the repo).
4. Starts `Saleeb.Api` in `Development` with `Seed__DemoData=true`, admin
   `01000000000 / ChangeMe123`, demo password `Demo12345`, and raised
   `RateLimit__AuthPerMinute=1000` / `RateLimit__WritePerMinute=10000`.
5. Waits for `GET /health/ready` (up to 120 s) before running tests.
6. Finds every `test/**/*live*_test.dart` file (both `*_live_test.dart` and
   `test/core/network/live_api_test.dart`) and runs them serially (`-j 1`) with
   `LIVE_USER=STU-0001`, `LIVE_USER2=STU-0002`, `LIVE_STAFF=SEC-1001`,
   `LIVE_ADMIN=01000000000` and the passwords above.
7. Runs the same live suite a second time against the **same** database to
   catch order/state assumptions (the suite is designed to be idempotent).
8. Always stops the API process and removes the temp folder, even on failure.
   On startup failure the script prints the API log tail.

The `-Live` switch requires the Release API binary from step 1
(`dotnet build Saleeb.sln -c Release`).

### Manual live command

Equivalent to one live run in the script (the 20 live files are listed below):

```powershell
$files = Get-ChildItem -Recurse test -Filter '*live*_test.dart' |
  ForEach-Object { $_.FullName.Substring((Get-Location).Path.Length + 1).Replace('\', '/') }
flutter test --no-pub --reporter compact -j 1 @files `
  --dart-define=API_BASE_URL=http://127.0.0.1:5299/api/v1/ `
  --dart-define=LIVE_USER=STU-0001 --dart-define=LIVE_USER2=STU-0002 `
  --dart-define=LIVE_STAFF=SEC-1001 --dart-define=LIVE_ADMIN=01000000000 `
  --dart-define=LIVE_PASSWORD=Demo12345 --dart-define=LIVE_ADMIN_PASSWORD=ChangeMe123
```

## 3. Offline test harness conventions

* **`test/helpers/test_harness.dart`** provides `FakeApi`, a Dio
  `HttpClientAdapter` that routes requests by `'METHOD path'` (including query
  parameters where needed). Each route holds a FIFO queue of handlers; handlers
  repeat their last entry, `json` / `noContent` / `problem` build responses
  (RFC 7807), and every request is recorded for assertions. Helpers:
  `testDio(api, token: ...)`, `studentUser`, `otherStudentUser`, `staffUser`,
  `adminUser`, `fixedNow`.
  * Queue rule: if a route was already called and has a single handler, adding
    another handler makes the next call serve the old one first. Tests that
    re-stub a used route do `fake.routes.clear()` or
    `fake.routes.remove('GET path')` first.
* **`test/helpers/fake_repositories.dart`** holds scriptable fakes for wide
  interfaces (`FakeAuthRepository`, `FakeAttendanceRepository`), plus `okVoid`
  and `unscripted<T>()`. Unscripted calls return an explicit failure instead
  of silently succeeding.
* **Mocktail rules**: `registerFallbackValue(...)` in `setUpAll` for any type
  passed to `any()`; use `thenAnswer` (not `thenReturn`) for `Future`s; prefer
  exact argument matchers; pass concrete values for `AppUser`/enum arguments.
* **Async state tests**: `Cubit.emit` reaches stream listeners asynchronously,
  so after calling a cubit method without awaiting it, tests pump
  `Future<void>.delayed(Duration.zero)` before checking collected states. Cubits
  with real timers (QR expiry, hot-campaign dispatch, seasons midnight refresh)
  use `testWidgets` and `tester.pump(Duration)` instead of wall-clock sleeps.
* **Repository contract tests** build bare `Dio(BaseOptions(baseUrl:
  'http://saleeb.test/api/v1/'))` with `FakeApi`, so they verify paths, methods,
  query parameters, headers, camelCase parsing and failure mapping without a
  running server.
* **Fixtures**: season definitions/themes/content live in
  `test/fixtures/seasons/*.json` and are loaded the same way the app loads
  shipped JSON; fixtures are matched by id fields rather than display strings.

## 4. Live suite design rules

Live tests run against the real seeded API and must be repeatable:

* Clean up state you create in `finally` blocks (moderation/community blocking,
  follows, draft/edit overrides). Seed rows that must survive are restored to
  their seeded value rather than deleted.
* Use per-run unique keys where the schema enforces uniqueness (for example the
  wheel spin idempotency key includes `DateTime.now().microsecondsSinceEpoch`).
* Do not rely on cached session state across sub-flows; build a fresh
  `Remote*Repository` or `Dio` when testing login/restore/refresh.
* Prefer assertions on relative changes (`before + 1`, `>= 1`) over hard-coded
  global counts so the suite tolerates prior runs.
* Do not print Arabic/UI strings to the console; assert enum/status values or
  use `\uXXXX` escapes.

## 5. Coverage matrix

Live file names below are shortened; all live files start with `test/features/`
unless noted.

| Area | Flutter offline suites | Flutter live (25 tests) | Backend suites |
|---|---|---|---|
| Architecture / core / diagnostics | `architecture/*`, `core/{l10n,password_policy,qr_payload,rbac,validators}_test`, `core/network/*` (retry, auth), `performance/*`, `dialogs/*`, `widgets/*` | `core/network/live_api_test.dart` | `Saleeb.ArchitectureTests`, `OpsHardeningTests` (unit + integration), `PaginationValidationTests` |
| Auth, refresh, splash, onboarding | `auth/auth_bloc_test`, `features/auth_repository_test`, `core/network/remote_auth_repository_test`, `splash/*`, `onboarding/*` | `live_api_test`, `accounts_reset_live_test` | `AuthTests`, `PasswordResetTests`, `AccountExtrasTests`, `OnboardingTests` |
| Accounts, permissions, roles, my account, profile | `accounts/accounts_flow_test`, `permissions/*`, `my_account/*`, `profile/*`, `dashboard/rbac_dashboard_test` | `community_org_live_test` (accounts + org, home-config + user-admin), `accounts_reset_live_test` | `AccountExtrasTests`, `ChurchManagementTests`, `NewFeatureTests`, `IsolationTests` |
| Organisation, families, staff | `org/*`, `families/*`, `staff/staff_flow_test`, `families/family_context_test` | `community_org_live_test`, `org_extras_live_test`, `remaining_live_test` | `ChurchManagementTests`, `OrgExtrasTests`, `IsolationTests` |
| Attendance / QR | `attendance/attendance_cubits_test`, `features/attendance_repository_test` | `notif_attendance_live_test`, `misc_live_test` | `FeatureTests`, `NewFeatureTests`, `ChurchManagementTests` |
| Community, feed, chat, moderation, social | `community/community_cubit_test`, `community/interaction_core_test`, `community/interaction_flow_test`, `chat/chat_flow_test`, `social/social_flow_test` | `chat_live_test`, `interaction_live_test`, `moderation_live_test`, `social_profile_live_test`, `community_org_live_test` | `ChatTests`, `InteractionTests`, `ModerationTests`, `SocialProfileTests`, `MediaTests` |
| Reels | `reels/reels_flow_test`, `reels/reels_cubit_test` | `reels_live_test` | `ReelsTests`, `MediaTests` |
| Gamification, engagement, points, rewards | `gamification/gami_flow_test`, `gamification/gami_pure_test`, `competition/*`, `engagement/events_flow_test`, `rewards/rewards_flow_test`, `rewards/points_cubit_test` | `gami_live_test`, `misc_live_test` (rewards + attendance reopen), `remaining_live_test`, `interaction_live_test` | `GamiExtrasTests`, `NewFeatureTests`, `DemoSeedTests` |
| Lucky wheel | `lucky_wheel/wheel_engine_test`, `lucky_wheel/family_wheel_core_test`, `lucky_wheel/family_wheel_flow_test`, `lucky_wheel/wheel_cubit_test` | `wheel_live_test` | `WheelTests` |
| Hot campaigns | `hot_campaigns/hot_campaign_engine_test`, `hot_campaigns/hot_campaign_cubit_test`, `hot_campaigns/hot_campaign_flow_test` | `hot_live_test` | `HotTests` |
| Shop | `shop/shop_core_test`, `shop/shop_flow_test`, `shop/category_banner_test`, `shop/category_banner_flow_test` | `shop_live_test`, `shop_extras_live_test` | `ShopExtrasTests`, `FeatureTests` |
| Home, home config, family content, about, tours | `home/home_cubits_test`, `home_config/*`, `family_content/*`, `settings/*`, `internal_onboarding/*` | `community_org_live_test`, `misc_live_test` (onboarding editor), `seasons_live_test` (content policy), `tour_live_test`, `remaining_live_test` | `HomeWorkflowTests`, `DailyVerseTests`, `TourTests`, `ContentPolicyAuditTests` |
| Seasons / liturgical calendar | `seasons/season_calendar_test`, `seasons/season_data_test`, `seasons/seasons_flow_test` | `seasons_live_test` | `SeasonsTests` |
| Notifications, events, dashboard | `features/notifications_bloc_test`, `engagement/events_flow_test`, `dashboard/*`, `features/router_redirect_test` | `notif_attendance_live_test`, `community_org_live_test`, `remaining_live_test` | `EventsAdminTests`, `NewFeatureTests`, `DemoSeedTests` |
| Bible / Agpeya / Daily Verse | `features/bible_test`, `bible/bible_cubits_test`, `features/agpeya_test` | `verse_live_test` (Daily Verse) | `ScriptureTests`, `ScriptureUnitTests` |
| Ops, branding, media, seed, docs | `architecture/layer_lint_test`, `core/network/*`, `media/media_library_test` | `remaining_live_test`, `misc_live_test`, `community_org_live_test` | `BrandingTests`, `MediaTests`, `OpsHardeningTests`, `DemoSeedTests`, `node tools/generate-api-docs.mjs --check` |

## 6. Defects found and fixed by QA

These were production-code defects surfaced while writing QA coverage (test
expectations were kept; the code was fixed):

* `RemoteAccountsRepository._run` lost a returned `Failure` by wrapping the
  result incorrectly.
* `RemoteMyAccountRepository.myAccount` failed when optional name fields
  (`displayName`, `familyName`, `stageName`, `groupName`) were absent; they now
  default to `''`.
* `RemoteHotCampaignRepository.analytics` crashed when `byPrize` was missing or
  null; it now tolerates both.
* `SessionDetailCubit.visibleRows` filtered student names case-sensitively;
  search is now case-insensitive.
* `FloatingDraggable` hit-testing missed the visible widget; fixed so drags and
  taps target the rendered position.
* Password policy was aligned between client and server (8-128 characters,
  Unicode letter + digit; client `Validators.passwordIssue` and strength meter).
* The retry interceptor was restricted to idempotent methods and transient
  errors (writes and `401` are never retried), with backoff/`Retry-After` and
  cancellation.
* Removed 59 comment-only stub files left over from the retired mock layer and
  the empty `lib/core/mock` directory (all 109 offline/20 live test files and
  `flutter analyze --no-pub lib` pass without them).

## 7. Known gaps and limitations

* **SQL Server integration job** is defined in `Saleeb Backend/.github/workflows/ci.yml`
  but was not executed here; all 260 backend tests ran on SQLite. Schema
  application was verified earlier against SQL Server LocalDB; the 39-migration
  idempotent script is drift-clean (`has-pending-model-changes` reports none).
* **No device/emulator, camera QR or golden tests** in this suite. The Flutter
  widget tests cover the error boundary, password meter, dialogs and draggable
  hit-test; everything else is exercised through repository/cubit/live tests.
* **Live suite requires the sibling backend** at `../Saleeb Backend` and is
  skipped when `LIVE_*` defines are absent. It uses development demo seeds and a
  throw-away database, never a production endpoint.
* **Analyzer scope**: `flutter analyze --no-pub --fatal-infos lib` is clean (0
  findings, infos fatal). Test sources are compiled and executed by
  `flutter test`, which is the enforced test gate; full-repo analyzer style
  lints in test files are not gating and were not re-measured in this pass.
* `dart format --set-exit-if-changed` is not enforced because of pre-existing
  formatting drift in legacy files.
* GitHub workflows (`.github/workflows/flutter-checks.yml` and backend
  `ci.yml`) were not executed on GitHub from this workspace because the
  workspace is not a git repository; the same commands were run locally.

## 8. Latest verification record (2026-12-24)

| Gate | Command | Result |
|---|---|---|
| Backend build | `dotnet build Saleeb.sln -c Release --nologo --no-restore` | 0 errors, 4 known warnings (2 x CS0618 in `FirebasePushSender.cs`, 2 x CS8600 in generated migrations) |
| Backend tests | `dotnet test Saleeb.sln -c Release --no-build --nologo` | **260 passed** (11 architecture + 100 unit + 149 integration), 0 failed |
| EF model sync | `dotnet ef migrations has-pending-model-changes` (Release) | clean; 39 migrations, 90 application tables, 173 indexes, 55 unique indexes in `Saleeb_idempotent.sql` |
| API docs sync | `node tools/generate-api-docs.mjs --check` | passed (360 paths, 458 operations, 38 tags) |
| Flutter analyzer (production) | `flutter analyze --no-pub --fatal-infos lib` | No issues found |
| Flutter offline tests | `flutter test --no-pub --reporter compact` | **1306 passed**, 25 skipped (live), 0 failed |
| Release preflight Python tests | `python -X utf8 -m unittest discover -s test -p "*_test.py"` | 7 passed |
| Flutter live HTTP / one-command QA | `scripts/run_qa.ps1 -Live` (last exercised 2026-12-20) | 25 passed per run, both runs green |

Counts: 129 Flutter test files (109 offline + 20 live), **1306 offline passing
tests + 25 live skipped** without defines, **260 backend tests**, 25 live HTTP
scenarios. Architecture guards run inside both suites.

The bash script was previously validated from Git Bash on Windows (`bash -n`
clean, `--live` 25/25 on both runs with the same temp SQLite database and clean
shutdown/cleanup); the live suite was not re-run in this verification pass.
