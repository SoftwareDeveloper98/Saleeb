# API integration status

**The Flutter app has no mock layer.** Every repository registered in `lib/app/injection_container.dart` is a
`Remote*` implementation that talks to the ASP.NET Core API (`API_BASE_URL`, see `env/README.md`). A failed call returns a
`Failure` that the screen shows as a loading/empty/error state; nothing falls back to local or invented data.
Demo data lives only in the backend seed (`Seed__DemoData=true`, `Saleeb Backend/src/Saleeb.Infrastructure/Seed/Data/*.json`); it covers all five user types (student, servant, assistant secretary, secretary and demo admin `ADM-1001`) with the shared `Seed__DemoPassword`.

Run: Visual Studio F5 on `Saleeb Backend\Saleeb.sln` or `scripts/run_backend.bat [production]` (SQL Server `.` -> `OsretSaleeb`, secrets from user secrets), then
`scripts/run_app_local.bat` (Chrome) or `scripts/run_app_android_emulator.bat`.

## Modules (all on the API)

Auth (**National ID + password login** for every role, `POST auth/login { nationalId, password, deviceId }`, refresh rotation, logout, register with birth date/guardian consent/legal acceptance), **personal QR for every role** (`GET auth/me/qr` -> `{userId, role, fullName, nationalId, payload, issuedAt, expiresAt}`, 120 s validity), password recovery (`auth/password-reset/request|confirm`; delivery provider `none`/`webhook`/`smtp` behind the API, demo returns `123456`, production `code: null`), shop + wallet + shop admin (products, categories,
offers, banners, config, orders, ledger, audit), rewards CRUD, notifications (durable push outbox + FCM delivery, device tokens), attendance (incl. re-open a closed session, signed QR), gamification (per-family
config with enforced `servantMaxPoints`, competitions incl. multi-group and cross-family +
join / results publishing, challenges with extra metadata including English text, submissions, achievements, leaderboards incl. the global
board, audit), legacy engagement (`api/v1/engagement`: achievements, challenges join/complete, daily spin, offers,
rewards, redemptions), community feed + interaction (reactions, saved, shares, post/comment `authorRole`,
reel `durationSeconds`/`thumbnailUrl`, comment categories/templates, additive English fields), moderation (reports, notes, warnings, log,
blocking, chat message reports), events (student + management), student home + home layout workflow (draft, approval, schedule, publish,
history), daily verse, in-app tours, hot campaigns, lucky wheel, chat (newest 500 messages), reels, social (friends, public profile, `canChat`,
rejected/cancelled request states), my account / profile (additive English fields), dashboard + user admin (incl. custom role and account breakdown
fields), accounts + password reset requests (staff lookup matches National ID; breakdown fields, custom role, reassignment, copy audit log, account
history), organisation tree + audit, about, family content approval policy + audit trail
(`families/{f}/content-policy[/audit]`), **seasons** (`api/v1/seasons`: built-in catalog + admin edits, public read),
**onboarding** (`api/v1/onboarding`: published pages public, editor admin-only), permissions (server-side enforcement:
catalogue, per-user delegation, server-backed workspace `permissions/workspace[/reset]`, custom staff roles
`permissions/custom-roles`, `permissions/users/{id}/custom-role`), **media** (`POST api/v1/media` multipart upload with
metadata stripping (EXIF/XMP/text, no re-encode) and per-user quotas; local/blob/file pickers upload through `lib/core/media/media_upload.dart`),
**legal and account deletion** (`GET legal/documents`, `POST legal/consents`, `POST me/account-deletion` with current password;
public `/privacy`, `/terms`, `/community-standards`, `/account-deletion`, `GET api/v1/legal/documents`,
`POST api/v1/public/account-deletion-requests`).

## Static content that ships inside the app (not a stand-in for server data)

* `assets/content/agpeya/*`, `assets/content/bible/bible_canon.json`: liturgical/scripture text and metadata.
* `assets/content/onboarding/onboarding_config.json`: the first-run pages shown when the server has none published or is
  unreachable (first run must never be blocked). Read through `ShippedJson`.

## Not supported by the API (returns `ApiUnsupportedFailure`, never faked)

* Community: comments on targets other than posts/reels (`community.comment.<target>`).
* Reels: uploading from a source that is neither a file nor a blob (`reels.uploadSource`).

## Verification status (2026-12-24)

Full QA strategy, coverage matrix and commands: `docs/QA_TEST_PLAN.md`.

* Backend: `dotnet build Saleeb.sln -c Release` = 0 errors, 4 known warnings (2 obsolete-API in `FirebasePushSender.cs`,
  2 nullable in generated migration code); `dotnet test Saleeb.sln -c Release --no-build` = **260 tests**
  (11 architecture + 100 unit + 149 integration, including `DemoSeedTests` and all hardening/legal/deletion/outbox tests), all passing on
  SQLite with real EF migrations. `dotnet ef migrations has-pending-model-changes` (Release): clean; **39 migrations**,
  **90 application tables**, **173 indexes**, **55 unique indexes** in `database/Saleeb_idempotent.sql`;
  `docs/swagger.json` + `docs/API_Documentation.md` regenerated (360 paths / 458 operations / 38 tags) and
  `node tools/generate-api-docs.mjs --check` passes.
* Flutter: `flutter analyze --no-pub --fatal-infos lib` reports 0 issues. Full offline `flutter test --no-pub`: **1306 passed,
  25 skipped** (live tests without `LIVE_*` defines), **0 failed** across 129 Dart test files (109 offline + 20 live files).
  Release-preflight Python tests (`python -X utf8 -m unittest discover -s test -p "*_test.py"`): 7 passed. The 59
  comment-only stubs left from the retired mock layer and the empty `lib/core/mock` directory were removed; production
  still has no mock repositories.
* Live tests (`@Tags(['live'])`, real HTTP against the running backend on SQLite) cover auth/refresh/register, accounts and
  reset, chat, community/org/home/dashboard/home-config/user-admin, gamification, hot campaigns, interaction/publishing,
  rewards/attendance/onboarding, moderation, notifications/attendance QR, org extras, reels, family/staff/competition/about,
  seasons/content policy, shop/shop extras, social profile, tours, daily verse and wheel: 20 files, 25 tests. They are
  skipped without defines and are run twice against the same freshly seeded database by
  `Saleeb App/scripts/run_qa.ps1 -Live` (or `scripts/run_qa.sh --live`), which starts a throw-away SQLite API, waits for
  `/health/ready` and cleans up the process, database and logs.
* **Not verified here:** the backend integration suite against a standalone SQL Server 2022 instance (all 260 tests ran on
  SQLite; the schema itself was applied on SQL Server LocalDB in earlier checks and the 39-migration idempotent script has
  been regenerated and is drift-clean), a real emulator/device build, the mobile camera QR flow, production provider
  delivery (FCM/APNs, SMTP/webhook recovery), and the GitHub Actions workflows on GitHub (the workspace is not a git
  repository; the same commands were run locally).
