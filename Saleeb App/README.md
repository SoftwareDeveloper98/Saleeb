# Osrety · أسرتي

> “My family” — A personal take on Osrety that gives students and servants a shared sense of belonging.

One Flutter codebase (Android, iOS, Web/PWA) for the church-student platform: QR attendance, community feed, chat, reels, Bible, Agpeya, points (Stavro), challenges, lucky wheel, shop with QR coupons, events, notifications, liturgical seasons, two onboarding systems and a role-based web admin dashboard. Arabic (RTL) and English (LTR).

> **The app runs on the ASP.NET Core backend** (`API_BASE_URL`, see `env/README.md` and `docs/API_INTEGRATION_STATUS.md`). There is no mock data layer: demo data is a backend seed. The server enforces permissions and child-safety rules; the on-device checks only shape the UI.

## 1. Architecture

* **Clean slices per feature:** `domain/` (entities, `Result<T>`, repository interfaces) → `data/` (`Remote*Repository` over Dio) → `presentation/` (BLoC/Cubit + pages).
* **State:** `bloc`/`flutter_bloc`. **DI:** `get_it` (`lib/app/injection_container.dart`, global `sl`). **Routing:** `go_router` (shell routes for student, servant and `/dash`), role redirects in `lib/app/route_guard.dart`, auth + permission changes refresh the router.
* **Errors:** `Result<T>` (`Ok`/`Err`) with `Failure` subclasses (`ValidationFailure(messageKey)`, `UnauthorizedFailure`, `NotFoundFailure`, `UnexpectedFailure`).
* **Authorization:** `core/auth/rbac.dart` (coarse role/scope matrix + route guard) extended by `core/permissions/` (granular module actions, per-role/per-user grants, live updates) — see `lib/core/permissions/README.md`.
* **Backend access:** `core/network/` (Dio client, token store, refresh handler, error mapping); set `API_BASE_URL` (`--dart-define` or `env/*.json`). Static shipped content is read through `core/assets/shipped_json.dart`.
* **Error boundary:** `AppErrorBoundary` wraps the routed app content; a build/layout/paint error shows a localized fallback with Retry (which remounts the page) instead of crashing the app.
* **Network retry:** `RetryInterceptor` retries only safe reads (`GET`/`HEAD`/`OPTIONS`) on connection errors, timeouts and `408`/`429`/`502`/`503`/`504`, with capped exponential backoff, jitter and `Retry-After`; writes and `401` are never retried (`401` still reaches the token-refresh flow). Opt out per request with `Options(extra: {RetryInterceptor.skipKey: true})` or globally with `RetryPolicy.none`.
* **Debug logging & error handlers:** debug builds of both flavors (not release/profile) print colored timestamped logs through `core/logging/LoggerService`: `[ENV]`/`[BOOT]` startup config, `[API]` readiness, `[LIFE]` lifecycle, `AppBlocObserver` BLoC events/transitions/errors, and `HttpLoggingInterceptor` request/response/error boxes. `bootstrap.dart` installs `FlutterError.onError`, `PlatformDispatcher.instance.onError` and `runZonedGuarded`, chaining previous handlers. Authorization, cookies, passwords, tokens and secrets are masked in headers/bodies/URLs and long payloads stop at 1000 characters; `--dart-define=ENABLE_LOGGING=false` silences debug logs (`docs/ARCHITECTURE.md`).
* **Password policy:** mirrors the server — at least 8 characters with a letter and a digit (Unicode-aware, so Arabic passwords work) via `Validators.passwordIssue`, plus a `PasswordStrengthIndicator` under new-password fields.
* **Architecture guards:** `test/architecture/` enforces domain purity and layer boundaries (see `docs/ARCHITECTURE.md`).
* **Authentication & accounts:** National ID + password login for every role, hierarchical account creation, personal QR access, and a hierarchical password-recovery chain with audit — see [lib/features/accounts/README.md](lib/features/accounts/README.md).
* **Organisation hierarchy:** Admin → Family → Secretary → Stages → Groups → Assistants → Servants → Students, stored as relation tables with ids, history preserved and scoped everywhere — see [lib/features/org/README.md](lib/features/org/README.md).
* More: `docs/ARCHITECTURE.md`, `docs/DESIGN_SYSTEM.md`.

## 2. Folder structure

```
lib/
  main.dart · main_production.dart   entry points (one flavor: production)
  app/        app.dart, router, routes, route guard, DI container, shells
  core/       auth (rbac, child safety), permissions, config (flavor, app config), l10n,
              logging (LoggerService, console provider, redaction), network (Dio, token store,
              refresh, retry, HTTP logging), storage, push, theme, widgets
              (design system, error boundary, password strength), dialogs, async states, result, error
  features/   one folder per feature, each with its own README.md (see index)
assets/       content/ (bible, agpeya, onboarding defaults, licences) · images/
docs/         architecture, design system, phases, seasons, dashboard, deep links, admin management, template review
test/         architecture (import guards), core, widgets, features, permissions, onboarding, seasons, ...
tool/         usfm_to_json.dart (Bible importer)
android/ ios/ web/   platform projects (Android App Links, iOS URL scheme, PWA manifest)
```

## 3. Setup

Requirements: Flutter >= 3.50, Dart >= 3.14.

Start the API first (see `env/README.md`): open `Saleeb Backend\Saleeb.sln` in Visual Studio and press F5. Profile `http` (Development) or `production-local` (Production environment) both listen on `http://localhost:5299`, use SQL Server `.` → database **`OsretSaleeb`** (created and migrated on first start) and synchronise the demo data on every start (accounts for all five user types). `API_BASE_URL` is required because the app has no mock layer.

```bash
flutter clean
flutter pub get
# Android emulator or phone on USB + local API on :5299 (127.0.0.1 via adb reverse, set up by the debug build)
flutter run -t lib/main_production.dart --dart-define-from-file=env/production.emulator.json
# Chrome (web port 8080 = the CORS origin the local API allows)
flutter run -d chrome --web-port 8080 -t lib/main_production.dart --dart-define-from-file=env/production.localhost.json
# or the scripts (API: scripts\run_backend.bat [production])
scripts\run_app_android_emulator.bat
scripts\run_app_local.bat
flutter test
```

Running plain `flutter run` (or the IDE's default `lib/main.dart` configuration, which is also the production flavor) without `API_BASE_URL` fails at debug startup (`API_BASE_URL is required`, log shows `[ENV] flavor=production api=(none)`; see `env/README.md`). In Android Studio pick one of the shared configurations from `.idea/runConfigurations/` ("Production Web - local SQL Server (8080)", "Production Android Emulator - local SQL Server"), or add `--dart-define-from-file=...` to Program/Additional run args. VS Code configurations live in `.vscode/launch.json` (source copy: `env/vscode-launch.json`).

The newest Flutter marks Material as deprecated in favour of `material_ui`; this only produces info-level notices (silenced in `analysis_options.yaml`).

Quality checks (the same gates as `.github/workflows/flutter-checks.yml`; the full coverage matrix and live suite are in [docs/QA_TEST_PLAN.md](docs/QA_TEST_PLAN.md)):

```bash
flutter pub get
flutter analyze --no-pub lib
flutter test --no-pub
```

`scripts\run_qa.ps1` (or `scripts/run_qa.sh` on Linux/macOS) runs the backend build/tests (`..\Saleeb Backend`) plus the Flutter analyzer and full offline suite. Add `-Live` (`--live`) to also start a throw-away seeded SQLite API, run the 25 live HTTP tests twice for idempotency, and clean up the process, database and logs afterwards.

Current local run (2026-12-24): backend 260/260 tests (11 architecture + 100 unit + 149 integration); Flutter offline 1306 passed, 25 live tests skipped without `LIVE_*` defines, 0 failed; `flutter analyze --no-pub --fatal-infos lib` clean; 7 release-preflight Python tests pass; live suite last verified 25/25 twice (2026-12-20).

## 4. Flavor

The app has **one flavor: production** (entry `lib/main_production.dart`, or `lib/main.dart`; Android id `com.saleeb.app`, display name `Osrety` (Arabic: `أسرتي`). The former testing flavor (TEST banner, `com.saleeb.app.test`) was removed. Whether demo accounts and rows exist is decided only by the backend seed (`Seed__DemoData`), so the same build works against the seeded local `OsretSaleeb` database and an empty production database. Which API it talks to comes from `--dart-define-from-file=env/<file>` (`env/README.md`). `AppFlavor` lives in `lib/core/config/app_flavor.dart`.

## 5. Localization

Arabic (default, RTL) and English (LTR), switched at runtime in Settings. Tables: `lib/core/l10n/translations_ar.dart` and `translations_en.dart`, accessed with `t('key')` (`l10n.dart`). Both files must contain the same keys and placeholders (`test/core/l10n_test.dart` checks parity). Dynamic keys follow families such as `perm.m.<module>`, `perm.a.<module>.<action>`, `tour.trigger.<name>`, `shop.order.<status>`.

## 6. Feature index

| Feature | README |
|---|---|
| Auth, Splash | [auth](lib/features/auth/README.md), [splash](lib/features/splash/README.md) |
| Onboarding (first install) | [onboarding](lib/features/onboarding/README.md) |
| Onboarding (internal, after login) | [internal_onboarding](lib/features/internal_onboarding/README.md) |
| Home + admin layout | [home](lib/features/home/README.md), [home_config](lib/features/home_config/README.md) |
| Attendance, Missed | [attendance](lib/features/attendance/README.md), [missed](lib/features/missed/README.md) |
| Profile, Social | [profile](lib/features/profile/README.md), [social](lib/features/social/README.md) |
| Community, Chat, Reels | [community](lib/features/community/README.md), [chat](lib/features/chat/README.md), [reels](lib/features/reels/README.md) |
| Bible, Agpeya | [bible](lib/features/bible/README.md), [agpeya](lib/features/agpeya/README.md) |
| Competition, Engagement, Rewards | [competition](lib/features/competition/README.md), [engagement](lib/features/engagement/README.md), [rewards](lib/features/rewards/README.md) |
| Lucky wheel, Seasons | [lucky_wheel](lib/features/lucky_wheel/README.md), [seasons](lib/features/seasons/README.md) |
| Hot Campaigns (scheduled wheel + floating widget) | [hot_campaigns](lib/features/hot_campaigns/README.md) |
| Unified management (events, store, moderation) | [management](lib/features/management/README.md) |
| **Organisation hierarchy** | [org](lib/features/org/README.md) |
| **Authentication, accounts & password reset** | [accounts](lib/features/accounts/README.md) |
| Families, Staff tools, Dashboard | [families](lib/features/families/README.md), [staff](lib/features/staff/README.md), [dashboard](lib/features/dashboard/README.md) |
| Notifications, Settings, Placeholder | [notifications](lib/features/notifications/README.md), [settings](lib/features/settings/README.md), [placeholder](lib/features/placeholder/README.md) |
| **Permissions** | [lib/core/permissions/README.md](lib/core/permissions/README.md) |

Feature READMEs follow a common structure: overview, user flow, architecture, data models, backend API contract, integration and testing notes. Many older READMEs still carry historical "mock/PROPOSED" sections from the design phase; those are superseded by the live API and are tracked in [docs/API_INTEGRATION_STATUS.md](docs/API_INTEGRATION_STATUS.md). Newer capabilities include National ID login for every role, personal QR access (`GET auth/me/qr`), legal documents/consent and in-app account deletion (`features/legal`, `features/settings`), and shared media upload (`core/media/media_upload.dart`).

## 7. Admin management (web and mobile)

Events, Store and Moderation are implemented **once** (`features/management`) and embedded in both the web dashboard (`/dash/...`) and the mobile Tools hub (`/staff/...`): same repositories, same permission checks, same history. Home, announcements, users, families, wheel, onboarding (both) and seasons are managed from the dashboard. Which tools a person sees comes from their **effective permissions** and updates live when the Admin changes grants (`/dash/permissions`). See `docs/ADMIN_MANAGEMENT.md`.

## 8. Backend integration

1. The API lives in `Saleeb Backend` (ASP.NET Core, SQL Server): see `Saleeb Backend/README.md`, `Saleeb Backend/docs/Flutter_Integration_Guide.md` and `docs/API_INTEGRATION_STATUS.md` for implemented endpoints and deliberate gaps.
2. Authorization, token/password handling, QR signing, spins, orders and points ledger, moderation, uploads and child-safety rules are enforced server-side; the on-device RBAC/permission checks only shape the UI.
3. Add a new endpoint by implementing a `Remote*Repository` for the feature's domain interface and registering it in `injection_container.dart`; widgets resolve domain interfaces through `sl<>`, so no UI code should change.
4. Operations without a server counterpart return `ApiUnsupportedFailure` instead of invented data (exact list in `docs/API_INTEGRATION_STATUS.md`).

## 9. Build and release

```bash
# From Saleeb App/. Set APPLE_TEAM_ID and protected Android signing variables
# in your CI secret store; do not put them in the JSON define file.
python tool/check_release_config.py --config-file env/production.release.json
python tool/check_release_config.py --config-file env/production.release.json --android-signing

# Build with the exact same reviewed configuration file used by preflight.
flutter build appbundle --release -t lib/main_production.dart --dart-define-from-file=env/production.release.json
flutter build ipa --release -t lib/main_production.dart --dart-define-from-file=env/production.release.json
flutter build web --release -t lib/main_production.dart --dart-define-from-file=env/production.release.json

# Verify published Android App Links / iOS Universal Links after deployment.
python tool/check_release_config.py --config-file env/production.release.json --verify-published-links
```

Before release: replace placeholder API/web domains and association metadata, provide real signing identities, replace reference artwork with owned/licensed assets, obtain written approval for non-public-domain Bible/Agpeya content, verify recovery/push providers, and complete the deployment, privacy/child-safety, QA and operational gates in [`docs/RELEASE_READINESS.md`](docs/RELEASE_READINESS.md). The preflight is designed to fail while required domain and signing values remain placeholders; it cannot provision external accounts or certify production operations.

## 10. Demo accounts (seeded with `Seed__DemoData=true`, password = `Seed__DemoPassword`)

Every user type has seeded accounts: student, servant, assistant secretary, secretary and the demo administrator `ADM-1001`. **Every role signs in with its 14-digit National ID plus password**; phone numbers, usernames, emails and account IDs are not accepted for login (`RecoveryOptions:AllowLegacyIdentifiers` is off outside development/testing). National IDs live in `Saleeb Backend/src/Saleeb.Infrastructure/Seed/Data/users.json`. Passwords (set by the backend launch profiles and re-applied on every start): **`Demo12345`** for every account in this table except the admins, **`Admin@123`** for the demo admin `ADM-1001` and the bootstrap admin (National ID `01000000000` in local dev/production-preview scripts, `Seed__AdminPassword`); `Seed__ResetPasswords=false` keeps in-app password changes. No passwords live in the seed files. Full details and rules: [lib/features/accounts/README.md](lib/features/accounts/README.md).

| Role | Account ID | National ID | Phone | Name | Notes |
|---|---|---|---|---|---|
| Student (مخدوم) | `STU-0001` | `32000000000001` | `01000000001` | مينا ماجد صبحي | family 1; legacy engagement demo data |
| Student (family 2) | `STU-0012` | `32000000000030` | `01000000012` | روماني بولس | family 2 |
| Servant (خادم) | `SVT-1001` | `32000000000011` | `01000000100` | كيرلس ميخائيل | |
| Servant (خادم) | `SVT-1002` | `32000000000012` | `01000000200` | مينا رزق | |
| Servant + custom role | `SVT-1003` | `32000000000016` | `01000001011` | أندرو سمير | custom role `role-group-leader` |
| Secretary (أمين) | `SEC-1001` | `32000000000013` | `01000000300` | أحمد سمير | family 1 |
| Secretary (family 2) | `SEC-1002` | `32000000000026` | `01000001030` | بولا نادر | family 2 |
| Assistant secretary (أمين مساعد) | `AST-1001` | `32000000000014` | `01000000400` | محمد فؤاد | |
| Assistant secretary + custom role | `AST-1002` | `32000000000017` | `01000001012` | بيشوي نادر | custom role `role-content-editor` |
| Admin | `ADM-1001` | `32000000000015` | `01000000500` | أبونا بيشوي | seeded demo admin (family 1) |

Demo seed also includes accounts for all five roles, the RBAC workspace, per-family gamification config, competition/challenge extras, the cross-family competition `GC-X-01`, the video reel post `FP-RL-01` and legacy engagement progress for `STU-0001`.

## Content that is NOT bundled (read this)

* **Bible (Van Dyck):** public-domain text from eBible.org (`arb-vd`) is bundled in `assets/content/bible/` (66 books). To re-import: download `https://eBible.org/Scriptures/arb-vd_usfm.zip`, unzip, run `dart run tool/usfm_to_json.dart <unzipped_dir> assets/content/bible`. St-Takla.org is not scraped (no reuse terms published); see `assets/content/LICENSES.md`.
* **Agpeya:** agpeya.org states no reuse licence (it credits St-Takla.org for the Arabic text). Nothing is bundled. Add `assets/content/agpeya/<hourId>.json` (schema in that folder's README) once you have written permission or text the church owns.
* Sources and rights: `assets/content/LICENSES.md`.

## Docs

* `docs/ADMIN_MANAGEMENT.md`, `docs/SEASONS.md`, `docs/DASHBOARD_AND_WHEEL.md`.
* `docs/QA_TEST_PLAN.md` - test strategy, coverage matrix, harness/live-suite rules, QA scripts and the latest verification record.
* `docs/TEMPLATE_REVIEW.md` - review of the `Bloc Flutter/grifols_donorhub` template: what was adopted, adapted or rejected, the analyzer cleanup, and the current QA baseline.
* `docs/PHASE_B.md` – historical mock-era delivery notes and limitations.
* `docs/ARCHITECTURE.md`, `docs/DESIGN_SYSTEM.md` (bundled Cairo font), `docs/SPRINT1.md` (historical).
* `docs/DIAGNOSTICS.md` - debug logging, redaction and the in-app Talker diagnostics screen.
* `docs/DEEP_LINKS.md` – App Links, Universal Links, web URLs, `osrety://` scheme (legacy `saleeb://` links remain supported).


- [User management, personal data & copy-to-clipboard](lib/features/accounts/USER_MANAGEMENT.md)

- [Family-first administration & family isolation](lib/features/families/FAMILY_WORKSPACE.md)
- [Family-based Home Page & In-App Introduction content management](lib/features/family_content/FAMILY_CONTENT.md)
- [Family Lucky Wheel & Hot Wheel Campaigns](lib/features/lucky_wheel/LUCKY_WHEEL_FAMILY.md)

- [Family Shop](lib/features/shop/SHOP_FAMILY.md)
- [Competitions, Challenges, Achievements & Leaderboards](lib/features/gamification/GAMIFICATION.md)
- [Home Page Management](lib/features/home_config/HOME_PAGE_MANAGEMENT.md)
