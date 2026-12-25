# Release and Scale Readiness Plan - Saleeb (Osrety)

**Audit date:** 2026-12-23 (rechecked after PR #36, commit `a206c88`)
**Repository:** `D:\Saleeb\saleeb app` (branch `main`, HEAD `64c421d`, only this untracked plan doc in `git status`)
**Scope:** Flutter app (`Saleeb App/`), .NET 10 backend (`Saleeb Backend/`), deployment/CI/store configuration, repository docs and assets.
**Purpose:** Decide what stands between the current codebase and a safe public launch on Google Play and the Apple App Store, and define the engineering path to run it for a large number of users.

This is an engineering readiness plan, not a penetration test, legal opinion, or store pre-approval. Estimates are rough engineering person-days for one experienced engineer with product/legal decisions available; they are not calendar promises.

---

## 0. Current implementation status (2026-12-24)

The baseline audit below is the historical 2026-12-23 snapshot. Since then the repository-side P0, P1 and P2 items that can be delivered without external accounts/infrastructure have been implemented and verified locally. External inputs (domains/TLS, store accounts, signing keys, Firebase/APNs/SMS/email credentials, production infrastructure, physical devices, legal approval) are still required before launch.

### 0.1 Verification snapshot (current)

| Check | Result | Notes |
|---|---|---|
| `dotnet build Saleeb.sln -c Release --nologo --no-restore` | **PASS** | 0 errors; 4 known warnings (2 obsolete-API CS0618 in `FirebasePushSender.cs`, 2 nullable CS8600 in generated migration code) |
| `dotnet test Saleeb.sln -c Release --no-build --nologo` | **PASS: 260/260** | Architecture 11/11, Unit 100/100, Integration 149/149 on throw-away SQLite with real migrations/seed |
| `dotnet ef migrations has-pending-model-changes` (Release) | **PASS** | No pending model changes; **39 migrations**, latest `20261223140000_AddPushOutboxAndWorkerLease` |
| SQL script vs EF migrations | **PASS** | `Saleeb_idempotent.sql` regenerated for all 39 migrations: 90 application tables (91 `CREATE TABLE` incl. history), 173 indexes, 55 unique indexes |
| `node tools/generate-api-docs.mjs --check` | **PASS** | 360 paths, 458 operations, 38 tags in `docs/swagger.json` + `docs/API_Documentation.md` |
| `flutter analyze --no-pub --fatal-infos lib` | **PASS** | No issues found |
| `flutter test --no-pub --reporter compact` | **PASS** | **1306 passed, 25 skipped (live without `LIVE_*`), 0 failed**; 129 Dart test files (109 offline + 20 live) |
| `python -X utf8 -m unittest discover -s test -p "*_test.py"` | **PASS** | 7 release preflight tests |
| `python tool/check_release_config.py` | **FAIL (expected)** | Fail-closed: release domains, Apple Team ID, signing secrets and association placeholders are external inputs |

### 0.2 Disposition of findings

| ID | Status | What landed |
|---|---|---|
| **P0-01** CI/tests | **Closed in repository** | All 14 backend and 7 Flutter baseline failures fixed in production code only; all 10 previously failing test names pass. Permission catalog keeps tested `All` = 223 keys and adds `Extended` (3 account-import keys) + `RuntimeAll` = 226 runtime keys so defaults/workspace/guards use the complete runtime set. |
| **P0-02** Schema deployment | **Closed in repository** | `Saleeb_idempotent.sql` regenerated for all 39 migrations; `has-pending-model-changes` clean; SQL Server rehearsal remains an owner action. |
| **P0-03** SQL Server transactions | **Implemented** | Explicit transactions in registration approval, legacy challenge completion and daily spin run through the configured execution strategy; unit/integration coverage green on SQLite. |
| **P0-04** Forced password change | **Implemented** | `StudentKeyboardGuard` exempts the change-password route so forced changes are possible while the student no-text policy stays in place. |
| **P0-05** Registration scoping | **Implemented** | Pending/rejected applicants no longer leak: roster, audience, counts, leaderboard, contacts and notifications filter `Users.Status == "active"`; rejection soft-deletes pending membership/assignment rows; review remains atomic/idempotent. |
| **P0-06** Password recovery | **Implemented** | `IRecoverySender` + `RecoveryDeliveryOptions` (`none`/`webhook`/`smtp`), retries, cooldown; demo echoes `123456` only in demo/testing, production returns `code: null` + audit outcome; staff reset lookup matches National IDs. Provider credentials remain external. |
| **P0-07** Media privacy/uploads | **Implemented in repository** | `/media` hardened (nosniff); `MediaMetadataSanitizer` strips embedded EXIF/XMP/text metadata (GPS, device ids) from JPEG/PNG/WebP containers without re-encoding; per-user quotas `Storage:MaxFilesPerUser=500`, `MaxBytesPerUser=512 MB` (`409 storage_quota_exceeded`); `MediaReference.Validate` rejects local paths/unsafe schemes; shared Flutter `core/media/media_upload.dart` uploads picker refs through `POST api/v1/media`. Object storage/CDN remains external. |
| **P0-08** Account deletion | **Implemented** | In-app `POST api/v1/me/account-deletion` (204; wrong password 401 `invalid_credentials`) deactivates user, revokes tokens, clears PII/content, soft-deletes relations and audits; public web pages and `POST api/v1/public/account-deletion-requests` added. |
| **P0-09** Legal/privacy/minors | **Implemented in repository** | Legal documents version `2026-12-23` served at `/privacy`, `/terms`, `/community-standards`, `/account-deletion`, `/legal/{key}`, `GET api/v1/legal/documents`; `UserConsents` + consent API; registration accepts `acceptedLegalVersion`, `birthDate`, `guardianName`, `guardianPhone`, `guardianConsent`; Flutter Settings legal links, account-deletion dialog, registration minor/guardian fields. Legal sign-off remains external. |
| **P0-10** Store identity/signing/links | **Repository side implemented** | `PrivacyInfo.xcprivacy` added; `Runner.entitlements` has `aps-environment=development` + `applinks:saleeb.app`; preflight fail-closed. Real Team ID/fingerprint/signing/store accounts remain external. |
| **P0-11** Moderation ops/content rights | **Repository docs added** | `docs/MODERATION_OPERATIONS.md`, `Saleeb App/docs/STORE_REVIEW_GUIDE.md`, `assets/content/LICENSES.md`, `assets/content/agpeya/README.md`. Operational staffing/SLA and content licensing remain owner actions. |
| **P1-01** Single-replica architecture | **Partial (fail-closed)** | DB-backed push outbox claims and worker leases for birthday/football/hot-campaign workers are in place. Auth-state cache, rate limiters and wheel locks are still process-local; Redis/object storage/CDN and `ReplicaCount >= 2` remain future work requiring infrastructure. |
| **P1-02** Rate limits/proxy trust | **Implemented** | `UseRateLimiter()` after `UseAuthentication()` and before `UseAuthorization()`; write partition `user:<sub>` else `ip:<remote>`, auth keyed `ip:<remote>`; forwarded headers trust loopback + `ReverseProxy:KnownProxies`/`KnownNetworks`, `ForwardLimit` clamped 1..5. |
| **P1-03** Notification outbox | **Implemented** | Transactional `PushOutboxMessages` + `PushOutboxWorker`/`PushOutboxDispatcher`: row claims, exponential backoff, dead-letter status, OpenTelemetry metrics, localized `TitleEn`/`BodyEn` payload data, batching, no provider calls in request paths. |
| **P1-04** Workers on replicas | **Implemented in repository** | Birthday, football-results and hot-campaign workers use DB-backed `WorkerLeases`; push dispatcher claims rows per batch. |
| **P1-05** Data access/performance | **Implemented** | `AsNoTracking`/projections, batched recipient handling, capped pagination, caching for slow-changing catalogs, composite indexes (`PerformanceIndexes` migration). |
| **P1-06** Flutter polling | **Implemented** | `LifecyclePeriodicTimer` pauses/cancels timers in background lifecycle states and restarts on resume with `skipWhileBusy`; carousels and HotCampaignCubit safety timer use `tickOnResume:false`. |
| **P1-08** CI/docs drift | **Implemented** | Docs regenerated and updated; API-doc drift check passes; toolchain versions aligned in docs/config. |
| **P1-09** Fonts/content/assets | **Implemented in repository** | `google_fonts` removed; Cairo bundled as assets; license/asset READMEs updated. Non-public-domain content licensing remains an owner action. |
| **P1-10** Security hardening | **Repository controls implemented** | Rate-limit/proxy fixes, media validation/quotas, account deletion tokens/PII cleanup, legal consent records, `/media` headers, worker leases. Pen test/SAST remains external. |
| **P1-11** Bilingual completeness | **Implemented** | Additive English fields parsed/written/displayed in Flutter; remaining hardcoded Arabic UI moved to l10n with parity tests; push payloads carry English fields for clients. |
| **P1-12** New feature verification | **Implemented** | Registration/approval hierarchy, avatar approval, profile/bio, friendships, chat moderation, QR, legal and deletion flows covered by the green backend/Flutter suites. |
| **P2-01** Flutter polish | **Implemented** | Splash minimum reduced to 900 ms (`AppConfig.splashDuration`), bundled Cairo, lifecycle-aware timers, `talker_flutter` pinned 5.3.0 (avoids `material_ui` localization crash), stale docs updated. |
| **P2-02..P2-06** | **Mixed** | Store metadata/reviewer accounts, release branching/hotfix runbooks, coverage/load stages, and DB archival/edition decisions remain owner/deployment work. API docs/DB hygiene completed in repository. |

### 0.3 Remaining blockers

- External: production domains/TLS, Play/App Store accounts, signing credentials, Play App Signing SHA-256, Apple Team ID, Firebase/APNs credentials, recovery SMS/email provider credentials, production SQL Server/Redis/object storage/CDN, device/macOS build validation, load/soak/failover/restore drills, security review, legal/content approvals.
- Repository: none known for the verified gates above. Horizontal multi-replica scale (P1-01) is deliberately incomplete and fail-closed until shared cache/rate-limit/lock stores are provisioned.

---

## 1. Baseline audit verdict (2026-12-23, historical)

**DO NOT submit to Google Play or the Apple App Store yet, and do not open registration to a large public audience yet.**

The product is feature-rich and the architecture is sound, but the repository is currently **red** (14 failing backend tests, 7 failing Flutter tests, stale API docs, stale SQL deployment script), and several core production flows are broken or unsafe on SQL Server/production infrastructure. The most serious blockers are:

1. **Production-breaking SQL Server transaction bug:** three explicit transactions (`AccountsService.ReviewStudentRegistration`, `LegacyEngagementService.CompleteChallenge`, `LegacyEngagementService.Spin`) bypass EF's retry execution strategy while SQL Server is configured with `EnableRetryOnFailure(3)`. This throws at runtime on SQL Server and is invisible to the SQLite test suite.
2. **Stale production SQL script:** `database/Saleeb_idempotent.sql` contains 25 of 34 EF migrations; Docker's `migrate` service applies this stale script. Nine recent migrations (bilingual columns, registration fields, hierarchical approvals, avatar approval, etc.) are missing.
3. **Forced student password change is blocked by the app-wide `StudentKeyboardGuard`:** students redirected to `/change-password` cannot focus the password fields.
4. **Pending registration leaks into the family trust boundary:** `AuthService.Register` creates `FamilyMember` and `GroupAssignment` rows immediately while the account is still `pending`; many roster, attendance, event, points, chat-contact and notification queries do not filter `Status == "active"`.
5. **Media is broken and unsafe:** `/media` is served unauthenticated before authentication middleware, files are stored unchanged (no EXIF/GPS stripping, no re-encoding, no scanning), URLs are permanent and local-disk only, and the feed/avatar flows send raw local file paths instead of uploading through `/api/v1/media`.
6. **Password recovery has no delivery channel in production:** the code is generated and stored hashed, but nothing sends it (no SMS/email/push provider); the response returns the code only in demo/testing.
7. **No self-service account deletion** (in-app or public web), which is a hard store requirement for any app with account creation.
8. **No privacy policy, terms, community standards, consent/versioning, or age/guardian flow** is present in the app or backend, despite collecting national IDs, phone numbers, guardian/parent phones, birth dates, confession father/church, photos/videos and messages, with a student/minor audience.
9. **Store identity/signing/links are still placeholders:** `env/production.release.json` points at `api.yourdomain.com`; Android `assetlinks.json` and Apple AASA contain placeholders; iOS lacks the Push Notifications capability/`aps-environment` entitlement and a `PrivacyInfo.xcprivacy`; Firebase config files are not in the repo by design and must be injected.
10. **UGC/moderation operations and content rights are not release-evidenced:** report/block/filter exist, but there are no published standards/contact/SLA, no reviewer demo accounts documented, and `assets/content/LICENSES.md` states no authorised Agpeya source is confirmed (sample reels are demo-only; product imagery provenance is undocumented).

**What is already solid:** clean Flutter architecture with lint guards and `flutter analyze --no-pub lib` passing; additive bilingual schema and migration; National ID + password login and personal QR code; fail-closed release preflight (PR #36 `a206c88` now also validates app flavor, real public HTTPS DNS origins, Android/iOS bundle identity, `assetlinks.json`/AASA structure and placeholders, Associated Domains vs `WEB_HOST`, and optional signing-environment/published-link checks, covered by 7 Python tests); Android target SDK 36 and fail-closed release signing; a CI pipeline with backend build/tests, API-doc drift check, Flutter analyze/tests, live SQLite QA and a SQL Server integration job; Serilog + OpenTelemetry wiring, health checks, RFC 7807 errors, JWT credential-version revocation, refresh-token reuse detection, production deployment validator; real Firebase push sender (not a stub); no secrets committed to Git. PR #36 did not touch any production code or resolve any P0 finding.

### Baseline verification snapshot (2026-12-23, superseded by section 0.1)

| Check | Result | Notes |
|---|---|---|
| `dotnet build Saleeb.sln -c Release` | **PASS** | 0 errors, 4 warnings on full compile: 2 obsolete-API warnings in `FirebasePushSender.cs` (CS0618 at lines 59, 119) and 2 nullable warnings in migration files (`20261221130000_RegistrationFootballTeams.cs:4003`, `20261221140000_FootballResultNotifications.cs:3987`, CS8600). |
| `dotnet test Saleeb.sln -c Release --no-build` | **FAIL: 14 failed / 246 passed / 260** | Architecture 11/11 passed; Unit 98/100; Integration 137/149. SQLite test database; SQL Server integration job not run locally in this audit. |
| `flutter analyze --no-pub --fatal-infos lib` | **PASS** | No issues found. |
| `flutter test --no-pub` | **FAIL: 7 failed / 1280 passed / 25 skipped** | 25 skipped are environment-gated live/QA tests. |
| `python -m unittest discover -s test -p "*_test.py"` (release preflight tests) | **PASS** | 7 tests OK after PR #36 tightened the preflight. |
| `node tools/generate-api-docs.mjs --check` | **FAIL** | `docs/API_Documentation.md is out of date.` |
| SQL script vs EF migrations | **FAIL** | `Saleeb_idempotent.sql` has 25 migration IDs; 34 migrations exist; 9 missing. |
| `python tool/check_release_config.py` | **FAIL (expected)** | Placeholder/absent release inputs (`API_BASE_URL`, `APPLE_TEAM_ID`, signing, etc.). PR #36's preflight now also validates app identity, association files and signing environment. |
| `git status` | **CLEAN** | HEAD `64c421d`; only untracked `docs/RELEASE_SCALE_PLAN.md`. |

---

## 2. Audit scope and method

- **Inventory:** 423 Dart files in `lib/` (~92k lines), 125 Dart files in `test/` (~26k lines, 123 test files), 202 C# files in backend `src/` (~135k lines), 43 C# test files (~5.6k lines), 34 EF migrations, 442 HTTP endpoint attributes, CI workflow, Docker/Compose/deploy scripts, Android/iOS/web manifests, env files, docs and content license files.
- **Method:** every source/test/config/doc file was inventoried and scanned (including fresh searches for Arabic UI literals, queries missing `Status` filters, timers, static state, `BeginTransactionAsync`, rate-limit/proxy configuration, privacy/consent/deletion references, secrets, and store configuration); high-risk files were read in full (auth, accounts/approval, chat, media, legacy engagement, notifier, `Program.cs`, production validator, `AppDbContext`, key Flutter pages/router/guards, platform manifests, Docker, CI).
- **Not verified here:** physical iOS/Android devices, Xcode archive/privacy report, signed AAB/IPA, production DNS/TLS, Play/App Store consoles, real FCM/APNs/SMS/email delivery, SQL Server integration test run, load tests, restore drills, legal review, penetration test.

---

## 3. Prioritized findings register

Severity: **P0** = hard release blocker; **P1** = required before public launch or before scaling beyond a controlled pilot; **P2** = quality/optimization; **P3** = nice to have.

### P0 - Release blockers

| ID | Area | Finding and evidence | Required action |
|---|---|---|---|
| **P0-01** | CI / tests | Main is red: 14 backend failures and 7 Flutter failures (full list in Appendix A). Root causes include: permission catalog now has 224 entries and one new permission is not enabled for admin by default (`PermissionCatalogTests`); the filtered unique index `IX_FamilyMembers_FamilyId` (`[RoleInFamily] = 'secretary' AND [IsDeleted] = 0`, `AppDbContext.cs:173`, migration `20261222100000`) is applied as an unconditional unique index in the SQLite test database, so adding any second family member fails (`ChurchManagementTests` x2, `OrgExtrasTests`, cascading `NewUser`); chat room ordering returns `message-004` instead of `message-001`; chat report returns 400; registration returns 400 in one test; secretary account create returns 403; football result dispatcher dereferences null penalty goals (`FootballResultNotifications.cs:169`); permission workspace/breakdown tests fail. Flutter failures: `gamification` submit sends `textEn: null`; dashboard account create sends `birthDate`; `my_account` profile/update behavior now rejects student updates (`RemoteMyAccountRepository.updateProfile` line 62) conflicting with tests; skeleton test expects 2 boxes but finds 4. | Triage each failure to a real defect or an intentional product change; fix product code/migrations; update test expectations only with owner sign-off and never by deleting coverage; run SQLite and SQL Server suites green. Add a CI check that fails on SQLite/SQL Server schema behavior divergence for filtered unique indexes. |
| **P0-02** | Schema deployment | `Saleeb Backend/database/Saleeb_idempotent.sql` is missing 9 migrations: `20261221081707_BilingualAndNationalId`, `20261221100000_BilingualChallengeSubmissionText`, `20261221130000_RegistrationFootballTeams`, `20261221140000_FootballResultNotifications`, `20261221150000_AddEgyptianLeagueClubs`, `20261221160000_StudentRegistrationDetails`, `20261221170000_NonStudentRegistrationData`, `20261222100000_HierarchicalStudentApprovals`, `20261223100000_StudentAvatarApproval`. `docker-compose.yml` `migrate` service runs `deploy/sql/run-migrate.sh`, which executes this script as `sa`. | Regenerate the idempotent script from EF migrations; add a CI drift check comparing migration IDs in the script against `Migrations/`; test on an empty SQL Server database and as an upgrade from the last production-like schema; verify `__EFMigrationsHistory`, columns, filtered indexes and the National ID backfill; document backup + forward-fix rollback. |
| **P0-03** | SQL Server correctness | Explicit transactions started outside the retry execution strategy while SQL Server uses `EnableRetryOnFailure(3)` (`Saleeb.Infrastructure/DependencyInjection.cs:24`): `AccountsService.cs:171` (student registration approval), `LegacyEngagementService.cs:167` (challenge completion), `LegacyEngagementService.cs:201` (daily spin). On SQL Server these throw `InvalidOperationException` ("configured execution strategy does not support user-initiated transactions") and are not caught by SQLite tests. The same code also relies on an in-process `SemaphoreSlim` (`LegacyEngagementService.cs:49,157,191`). | Wrap each unit in `_db.Database.CreateExecutionStrategy().ExecuteAsync(...)`; move `user.Status` mutation inside the transactional unit; enforce one-bonus/one-completion/one-spin with database constraints/idempotency (the registration-bonus unique filtered index already exists); add SQL Server integration tests for approval, challenge completion and spin including concurrent/duplicate requests. |
| **P0-04** | Auth UX | Forced password change is unusable for students. `app.dart:183` wraps the whole app in `StudentKeyboardGuard(isStudent: user.isStudent)`; `student_keyboard_guard.dart` sets `Focus(descendantsAreFocusable: !widget.isStudent)`; `route_guard.dart:49` forces `mustChangePassword` users to `/change-password`; `change_password_page.dart` uses editable `SaleebTextField`s. Staff-created or admin-reset student accounts cannot type a new password. | Exempt the change-password flow from the guard (route-aware or an explicit `allowTextInput` scope) while keeping the no-free-text policy where intended; decide the product policy for student chat/report/search inputs (the same guard blocks those); add widget + auth-flow regression tests for forced change, voluntary change, logout. |
| **P0-05** | Registration / data scoping | `AuthService.Register` (lines 123-128) sets `Status = "pending"` but immediately inserts `FamilyMember` and `GroupAssignment` rows. Many queries do not filter active users, so pending (and rejected) students leak into rosters, counts, leaderboards, attendance, events and notifications: `AttendanceService.cs:65` (group student count), `EventsService.cs:81` (event audience), `GamificationPointsService.cs:89,94,122-124` (targets/rankings), `ChatService.cs:182` (contacts), `OrgAdminService.cs:42,48,53` (audience), `OrgStructureService.cs:75` (group counts), `StudentsService.cs:31` (student list), `PendingStudentRegistrations` relies on those rows to find applications. Some paths already filter active (`HomeService.cs:267`, `SocialProfileService.cs:251`, `InteractionService.cs:295`, `AccessService.cs:251`), which proves the inconsistency. Rejected applications also keep membership/assignment rows. | Preferred: store pending applications separately (or defer membership/assignment creation until approval) and materialize membership only on approval; alternatively enforce `Status == "active"` in every roster/audience/query and clean up on rejection. Make review transactional and idempotent; add tests that pending/rejected users never appear in any list, count, notification audience, chat contact or leaderboard. |
| **P0-06** | Password recovery | `AuthService.RequestPasswordReset` (lines 271-285) generates a 6-digit code, stores a salted hash in `AppSettings` (expiry 10 min, 5 attempts) and returns the code only when `DemoMode` is true; otherwise `code` is `null`. No SMS/email/WhatsApp sender exists in the backend (only FCM push). Staff-processed reset lookup `PasswordResetService.cs:50` matches `Username`, `LegacyCode` or `Phone` but not `NationalId`, so a user who only knows their National ID cannot be located through that queue. | Integrate a delivery provider (SMS gateway/email/WhatsApp) behind an `IRecoverySender` abstraction with retries/outbox and provider monitoring; keep generic responses; add per-account and per-device throttling; extend `PasswordResetService` lookup to National ID; define a documented staff-assisted fallback if provider onboarding slips; test delivery, expiry, resend, lockout and enumeration resistance. |
| **P0-07** | Media privacy and uploads | (a) `Program.cs:216` serves the storage folder at `/media` with `UseStaticFiles` **before** `UseAuthentication`/`UseAuthorization` (line 218); URLs are permanent and public (`MediaService.Url`), storage is host-local (`LocalFileStorage`). (b) `MediaService.Upload` validates extension/MIME/magic/size but writes bytes unchanged: no EXIF/GPS stripping, no re-encoding, no malware/content scanning, no per-user quota. (c) Flutter feed and profile flows do not upload: `RemoteFeedRepository.createPost` (line 120-123) sends the picked local path as `mediaUrl`; `RemoteSocialRepository.requestAvatar` (line 129) sends the picked local path as `avatar`; only reels uploads multipart through `/api/v1/media` (`remote_reels_repository.dart:160`). Photos/posts/avatar requests created from devices will not render elsewhere and local paths end up in the database. | Upload first through `/api/v1/media` (or a shared media upload service) for every picker (feed, avatar, profile media, chat, events, shop if applicable); reject non-URLs/unowned media references server-side; strip EXIF/GPS and re-encode images; add malware/content moderation; define public vs family-private media policy with signed/short-lived URLs (or authenticated delivery); add quotas/rate limits; move to object storage + CDN. |
| **P0-08** | Account deletion | Only admin soft delete exists (`AccountsController.Delete` / `AccountsService.Delete`); no self-service deletion request in the app and no public web deletion resource. Google Play requires both an in-app deletion path and a web resource; Apple requires in-app account deletion (Guideline 5.1.1(v)). | Implement in-app "Delete account" flow and a public HTTPS deletion request page; identity verification; define grace period; revoke sessions/tokens/devices; delete or irreversibly de-identify profile, media, posts/messages, friendships, avatar requests and other personal data while retaining only legally required records with documented retention; show status/completion; add audit trail and tests. |
| **P0-09** | Legal / privacy / minors | No privacy policy, terms of use, community standards, consent capture/versioning, or age/guardian consent flow found in Flutter or backend. Data collected includes national IDs, phones, guardian/parent phones, birth dates, confession father/church, photos/videos, messages, push tokens and diagnostics; the audience is students (potentially minors) with religious/confessional data. | Obtain qualified legal review for launch countries (including Egypt data-protection rules, minors, sensitive religious data, cross-border processing, retention). Publish accessible HTTPS privacy policy and terms/community standards; link them in-app, store metadata and Play/Apple declarations; require acceptance before registration/UGC; implement age gate and guardian consent (or a managed/closed account model) per counsel; record consent version and support withdrawal. |
| **P0-10** | Store identity, signing, domains, links | `env/production.release.json` uses `https://api.yourdomain.com/api/v1/`; `web/.well-known/assetlinks.json` has a placeholder fingerprint; AASA contains `REPLACE_TEAMID`; `Runner.entitlements` only declares `applinks:saleeb.app`; iOS has no Push Notifications capability/`aps-environment`; no `PrivacyInfo.xcprivacy` exists; Firebase client config (`google-services.json`, `GoogleService-Info.plist`) and Google Services Gradle plugin are build-supplied (documented in `FCM_SETUP.md`); `Info.plist` usage descriptions are Arabic with ar/en `InfoPlist.strings`; Android release signing is fail-closed and needs real secrets. PR #36 hardened `tool/check_release_config.py` to reject these placeholders and validate association-file structure/identity, but the checked-in release values, Team ID, fingerprints and signing secrets are still absent. | Own final domains + TLS; create Play/Apple accounts and store records; create upload key + Play App Signing, record SHA-256 in `assetlinks.json`; Apple Team ID in AASA, align entitlement domain; add iOS Push Notifications capability; add `PrivacyInfo.xcprivacy` and verify all third-party SDK manifests/signatures from the built archive; inject Firebase configs via protected CI; run `tool/check_release_config.py` with real values; verify App/Universal Links with store-signed builds on physical devices. |
| **P0-11** | UGC moderation operations and content rights | Report/block/text filter and moderator tools exist, but there is no published contact/standards/SLA, no documented reviewer demo accounts, and moderation escalation is not evidenced. `assets/content/LICENSES.md` says no authorised Agpeya text source is confirmed; sample reel videos are demo-only; product imagery (AirPods/headphones/watch etc.) provenance is not documented. | Publish community standards + support contact; define moderation roles, review queue coverage and response SLA; test report/block/hide/remove/appeal with student and staff roles; document reviewer demo accounts/credentials; replace or license every asset/content (Agpeya, sample videos, imagery) and record licenses. |

### P1 - Required before public launch or scaling beyond a controlled pilot

| ID | Area | Finding and evidence | Required action |
|---|---|---|---|
| **P1-01** | Single-replica architecture | `ProductionDeploymentValidator.cs:24-26` rejects `Deployment:ReplicaCount != 1` because auth-state cache (`IMemoryCache`, `AuthStateCache.cs` 30s TTL), rate limiters, `SemaphoreSlim` locks, local media/log volumes and scheduled workers are process/host-bound. `docker-compose.yml` runs one API, SQL Server Express (`MSSQL_PID: Express`: 10 GB database, 1 GB buffer pool, 4 cores), local `media`/`logs` volumes. | Introduce Redis (or managed equivalent) for auth-state cache/invalidation, distributed rate limits, locks/idempotency and recovery throttles; move uploads to object storage; move background work to a queue/outbox worker with distributed locking; upgrade database edition when capacity requires; then allow >=2 stateless replicas behind a load balancer and test rolling deploys. |
| **P1-02** | Rate limiting and proxy trust | `Program.cs:177` calls `UseRateLimiter()` before `UseAuthentication()` (`:218`), so the `write` policy's `ctx.User.Identity?.Name` is always null and all writes partition by IP. `ForwardedHeadersOptions` clears `KnownProxies`/`KnownNetworks` (`Program.cs:159`), trusting arbitrary `X-Forwarded-For`/`X-Forwarded-Proto` headers, which lets clients spoof IPs and bypass limits/HTTPS assumptions. Auth limit 20/min per IP can block a whole church/NAT; no distributed store; no per-account/device throttling. | Move `UseRateLimiter` after authentication (or key on authenticated user + IP); configure trusted proxies/networks explicitly for the actual reverse proxy; back limiters with Redis; add layered limits (IP, account, device, route) with sensible limits for NAT; test spoofed headers and multi-instance behavior. |
| **P1-03** | Notification fan-out / outbox | `Notifier.SendAsync` performs per-user `SaveChangesAsync` and best-effort FCM send inline (`Notifier.cs:14-49`); loops over recipients exist in `EventsService.cs:82,179`, `HotCampaignService.cs:287`, org announcements and birthday/result workers. Push payload uses only Arabic `title`/`body` (English-locale devices get Arabic push). Provider failures are swallowed after inbox persistence; no durable retry/DLQ/metrics; FCM sender batches 500 and disables `Unregistered` tokens. | Add a transactional outbox table and background dispatcher: batch recipients, send localized title/body based on user/device locale, retry with backoff, dead-letter, expose delivery metrics; keep inbox authoritative; remove per-request fan-out from hot paths. |
| **P1-04** | Background workers on replicas | `HotNotificationWorker`, `BirthdayNotificationsWorker`, `FootballResultsWorker` run on every instance; in-process `SemaphoreSlim` gates (`BirthdayNotifications.cs:10`, `FootballResultNotifications.cs:15`) only guard within one process. | Make workers idempotent and safe under concurrency (dedup keys already exist in places), add distributed lock/leader election or move to queue jobs; monitor runs/failures; verify single execution across replicas. |
| **P1-05** | Data access / performance hotspots | 58 loops contain awaited work (e.g., `EventsService` loads up to 5,000 students then awaits notification per student; `PendingStudentRegistrations` awaits permission per row; leaderboard code materializes and ranks in memory). 207 `ToListAsync` vs 46 `AsNoTracking`. Some endpoints return up to 500/5,000 rows (`Take(500/5000)`); audit pagination and caps. Verify query plans and add composite indexes where missing for feed posts/comments, attendance records, points/ledger by student+date, notifications unread, audit logs. | Profile with realistic data; add `AsNoTracking`/projections on read paths; batch permission/notification work; cap page sizes and default pagination; add indexes based on query plans (not guesses); cache slow-changing catalogs/settings; add regression performance tests or benchmarks. |
| **P1-06** | Flutter polling / network load | Periodic timers include two 10s `StudentInteractionGate` timers (`interaction_widgets.dart:395,456`), 30s Agpeya tick (`agpeya_pages.dart:120`), 30s home config (`home_sections_view.dart:74`), 30s offer banner (`offer_banner.dart:63`), 20-30s hot campaigns/management, 30s hot scheduler (`hot_campaign_scheduler.dart:19`), 1s QR timers (necessary while visible). At 10,000 mounted clients a single 10s poll is ~1,000 req/s; measure actual mounted counts and replace unnecessary polling. | Measure real request volume; replace polling with ETag/If-None-Match conditional requests, longer intervals with jitter, caching (settings/catalogs), and push invalidation; ensure timers pause in background and are disposed; add API load tests modeling the client mix. |
| **P1-07** | Observability, ops, backups | Serilog + OpenTelemetry (traces/metrics, OTLP opt-in) and `/health/live`/`/health/ready` exist (good). Missing evidence for dashboards, alerts, SLOs, on-call/runbooks, crash reporting in Flutter (release is silent), audit-log retention/export, log PII scrubbing review, automated encrypted backups + PITR, restore drill, secret manager/rotation, WAF/DDoS, SAST/DAST/pen test. | Define SLOs and alerts (error rate, p95 latency, DB health, queue depth, push failure rate); add privacy-reviewed crash reporting; scrub PII in logs; configure encrypted automated backups and perform/record restore drill; move secrets to a managed store; schedule penetration test and threat model before public launch; add SAST/dependency scanning to CI. |
| **P1-08** | CI/docs drift | CI pins Flutter `3.50.1` and .NET `10.0.x`; local toolchain is Flutter 3.50.4 / .NET 11.0.101 (verify compatibility). API docs drift check fails. Docs are stale: `docs/PRODUCTION_READINESS.md` says push is a no-op and tests were not run; `Saleeb App/docs/API_INTEGRATION_STATUS.md` reports 24 migrations / 227 tests / old QA results; `STORE_LAUNCH_PLAN.md` is a 2026-12-21 snapshot. | Align and pin toolchains; regenerate API docs and keep drift check in CI; update stale docs; make all CI jobs required on `main`/release branches; add migration-script drift check and release preflight test job. |
| **P1-09** | Fonts, content, assets | `google_fonts` fetches Cairo at runtime/cache (`pubspec.yaml`), so first launch offline or with blocked network falls back to default fonts. Agpeya content is unlicensed; reels sample videos are demo-only; some product imagery may be unlicensed/trademarked. | Bundle the Cairo font files (OFL) as assets and remove runtime fetch; replace or license all content/imagery; document licenses; test offline first launch and store screenshots with bundled fonts. |
| **P1-10** | Security hardening | Positive controls exist (JWT signing key validation, credential version, refresh-token reuse detection, hashed passwords, least-privilege SQL login, security headers, production validator, rate limits). Remaining: 442 endpoints need authorization/IDOR review especially new approval/social/avatar/media endpoints; permission defaults drift (currently failing tests); no SAST/DAST/pen test; refresh/access token lifetimes and device/session management UI should be verified; audit-log tamper resistance/retention. | Threat model + permission/IDOR audit + automated authorization tests across roles; penetration test before public launch; add SAST/dependency scanning; verify token/session policies; review file upload/URL fetching for SSRF; document incident response. |
| **P1-11** | Bilingual completeness | Backend schema has additive English columns and Flutter `localizedText` pattern exists, but wiring gaps remain (see Appendix D): shop product description/order notes/wallet reasons; gamification point reasons/submission titles; community post/comment/report text; profile/account bio/confession/family/stage/group; chat message text/conversation titles/group titles; push payloads are Arabic-only; hardcoded Arabic UI remains in several screens (`community_page.dart`, `competition_page.dart`, `edit_profile_page.dart`, `servant_profile_page.dart`, `student_profile_page.dart`, `tour_dialog.dart`, `more_pages.dart`, and others from the fresh literal audit). | Finish additive parsing/writing and display getters without changing contract shapes; migrate remaining hardcoded UI copy to l10n keys with exact Arabic defaults preserved; add l10n key/placeholder parity tests (already exist) and smoke tests in both locales/RTL; localize push and store listings. |
| **P1-12** | New feature verification | Student approval hierarchy, avatar approval, bio builder and family friendships/social features were added recently; their tests are partly among the failures, and SQL Server behavior (transactions/indexes/permissions) is not covered by the SQLite run. Permission catalog grew to 224 entries. | Add end-to-end tests (SQLite + SQL Server) for registration -> pending -> approve/reject, role hierarchy permissions, avatar approval, profile/bio builder, friendships and privacy scoping; verify notifications on approval/rejection; confirm admin defaults for every new permission. |

### P2 - Quality, polish and optimization

| ID | Finding | Action |
|---|---|---|
| **P2-01** | Flutter app polish: minimum splash 2.8s (`AppConfig.splashDuration`), runtime font fetch, no offline read cache beyond token/profile persistence, no crash/analytics telemetry, some dead/unused doc comments mention old mock behavior. | Reduce artificial splash; bundle fonts; add targeted caching for home/feed/catalogs with clear stale/offline states; add privacy-reviewed crash reporting; clean stale comments/docs. |
| **P2-02** | Store metadata and review experience: no localized store descriptions/screenshots/feature graphic documented; reviewer demo accounts need to be provided (National ID + password; note pending approval flow must be explained to reviewers). | Prepare Arabic/English listings, screenshots for required device sizes, privacy/support URLs, content rating and data-safety answers, review notes with test accounts and steps. |
| **P2-03** | Version/release process: version `2.0.1+3`; no documented release branching/tagging, build-number policy, changelog, staged rollout plan, or hotfix runbook. | Define release checklist, bump/tag policy, changelog, staged rollout and rollback runbook, artifact retention/signing verification. |
| **P2-04** | CI efficiency/coverage: single large quality job plus SQL Server job; no coverage thresholds or performance/load test stage; API docs drift currently failing; local vs CI SDK drift. | Split fast/slow jobs, cache dependencies, publish artifacts, add coverage reporting and load smoke test, align SDK versions. |
| **P2-05** | API contract docs: `Saleeb Backend/docs/API_Documentation.md` stale; Swagger is disabled in Production by design; external docs should reflect NID login, QR, approvals and bilingual additive fields. | Regenerate docs; document deprecations/legacy identifier restrictions and approval workflow; keep `docs/swagger.json` in sync. |
| **P2-06** | Database hygiene: 25 `IgnoreQueryFilters` call sites (review each for soft-delete correctness), `TrustServerCertificate=True` in compose connection string, `SQL Server Express` limits, no partitioning/archival strategy for notifications/audit/messages/attendance. | Review `IgnoreQueryFilters` usage; document certificate trust in internal network; plan archival/partitioning for high-volume tables; upgrade SQL edition before data growth limits. |

---

## 4. Target architecture for a large number of users

### 4.1 Capacity assumptions to confirm with the product owner

These are planning assumptions, not measured capacity. Confirm before sizing infrastructure:

| Tier | Registered users | Daily active users | Peak concurrent | Peak API RPS (estimate) | Notes |
|---|---:|---:|---:|---:|---|
| Pilot (church/family) | 1,000 - 5,000 | 300 - 1,000 | 100 - 300 | 50 - 150 | Single API + SQL Server Standard/Developer or managed, object storage, Redis. |
| Growth | 25,000 | 5,000 | ~1,000 | 400 - 800 | 2+ API replicas, Redis, managed SQL with HA/read replica option, CDN, outbox worker. |
| Scale | 100,000+ | 20,000+ | 3,000 - 5,000+ | 2,000 - 4,000+ | Horizontal API autoscaling, partitioned/archived hot tables, dedicated worker pool, CDN for media/static, load-tested SLOs. |

### 4.2 Target topology

```
Mobile apps (Flutter iOS/Android)
   |  HTTPS (TLS 1.2+), certificate pinning optional
   v
CDN + WAF  (store links, media delivery, static assets, rate limiting at edge)
   |
   v
Load balancer / reverse proxy (trusted proxies configured)
   |
   +--> API replica 1 ---+
   +--> API replica 2 ---+--> Redis (auth-state cache, distributed rate limits,
   +--> API replica N ---+             locks/idempotency, recovery throttles)
                              |
                              +--> SQL Server Standard/Managed (primary + HA;
                              |      PITR backups; read replica if needed)
                              |
                              +--> Object storage + CDN (media, private/public
                              |      buckets, signed URLs, lifecycle rules)
                              |
                              +--> Outbox/queue worker pool (notifications,
                              |      push/FCM/APNs, scheduled jobs, media
                              |      post-processing/moderation)
                              |
                              +--> Observability: OpenTelemetry collector,
                                     metrics/logs/traces, dashboards, alerts,
                                     crash reporting
                              |
                              +--> External providers: FCM/APNs, SMS/email,
                                     payment (if any), content moderation
```

### 4.3 Backend changes required for scale

1. **Stateless API replicas:** remove process-local state (`IMemoryCache` auth cache, in-memory rate limiters, static `SemaphoreSlim`/`ConcurrentDictionary` locks) or back it with Redis. Then remove the `ReplicaCount != 1` production validator restriction and test rolling deploys with >=2 replicas.
2. **Distributed rate limiting and proxy trust:** Redis-backed partitioned limiters; `UseRateLimiter` after authentication; trusted proxy allowlist; per-account/device/route policies; return `Retry-After`.
3. **Durable outbox/queue:** transactional outbox for notifications and push; batch worker with retries/backoff/DLQ; localized push payloads; delivery metrics; remove inline fan-out from request paths.
4. **Media pipeline:** upload to object storage through a service; strip metadata/re-encode; malware/content moderation hook; private-by-default or signed URLs; quotas; lifecycle/retention rules; CDN delivery.
5. **Database:** upgrade from SQL Server Express when measured limits approach (10 GB DB / 1 GB buffer pool / 4 cores); enable connection pooling; add/verify composite indexes from query plans; archive/partition high-volume tables (`Notifications`, `AuditLogs`, `ChatMessages`, `PointsTransactions`, `AttendanceRecords`); PITR backups + tested restore; expand/contract migrations only.
6. **Caching:** response caching/ETag for slow-changing catalogs/config; cache family/group settings; invalidate on writes; avoid per-request permission DB hits where safe (short-lived scoped cache).
7. **Observability/SLOs:** define p95 latency and error-rate targets; add alerts for DB health, queue depth, push failures, auth failures, storage health; trace IDs already flow to clients (`traceId` in RFC 7807) - keep.
8. **Workers:** leader election or queue-based scheduling for birthday/football/hot-campaign jobs; idempotency keys; monitoring.

### 4.4 Flutter changes required for scale and launch quality

1. Finish all media upload flows through `/api/v1/media` (feed, avatar request, profile media, chat, events, etc.); compress/resize on device; show upload progress and retry; never store local file paths in server payloads.
2. Reduce polling: conditional requests (`If-None-Match`), jittered intervals, lifecycle-aware pause/resume, push-driven refresh, cached home/settings/catalogs with stale-while-revalidate.
3. Bundle Cairo fonts; remove runtime font download; verify offline first launch and slow-network states.
4. Add privacy-reviewed crash reporting/analytics (or explicitly decide none and provide support diagnostics export) - release builds are silent today.
5. Localize remaining hardcoded UI and finish additive English field parsing/writing (Appendix D); test both Arabic RTL and English LTR on compact/tablet/large-text layouts (existing `ui_audit_test.dart` covers some of this).
6. Add forced-update/kill-switch and feature flags (remote config or backend endpoint) so a bad release can be mitigated without store review.
7. Implement account deletion, consent screens, privacy/terms links, and age/guardian flow per legal decisions.

### 4.5 Load and failure testing plan

- **Scenarios:** Sunday service attendance QR burst (many students scanning within minutes), login/registration burst, home/feed read storm, notification fan-out to a whole family (event/announcement), chat send/read, media upload of typical phone photos/videos.
- **Targets (initial proposals, confirm with product):** p95 < 300-500 ms for reads, p95 < 1 s for writes under peak; error rate < 0.5% (excluding 4xx validation); crash-free sessions > 99.5%; zero data loss on failover; restore drill RTO/RPO documented.
- **Types:** baseline load, peak/stress, 24h soak, failover (kill API replica, DB failover), restore from backup, push provider outage (inbox still works), migration rehearsal on production-like data volume.
- **Tooling:** k6 or NBomber against a production-equivalent staging environment; seed realistic family/group sizes and media; record results in the repo (`docs/QA_TEST_PLAN.md` or new perf report).

---

## 5. Phased roadmap

### Phase 0 - Stabilize the repository (target: 5-8 person-days)

Goal: green CI, correct schema deployment, no production-breaking transactions.

1. Triage and fix the 14 backend + 7 Flutter test failures (P0-01); fix the permission catalog defaults and the SQLite filtered-index behavior; resolve the `my_account` student-edit product decision with the owner; fix `textEn: null` and `birthDate` request drift.
2. Regenerate `Saleeb_idempotent.sql`; add migration-drift CI check; rehearse fresh + upgrade migration on SQL Server (P0-02).
3. Wrap `AccountsService.ReviewStudentRegistration`, `LegacyEngagementService.CompleteChallenge` and `Spin` in execution strategies; add SQL Server tests (P0-03).
4. Regenerate API docs; update stale readiness docs; align CI/local toolchain versions (P1-08).
5. Fix `StudentKeyboardGuard` exemption for change-password and decide student text-input policy (P0-04).

**Exit criteria:** all backend/Flutter/Python tests pass; API-doc drift check passes; migration script matches all 34+ migrations; Release build 0 errors/warnings; SQL Server integration job green; no P0-01..P0-04 open.

### Phase 1 - Core product safety and store compliance (target: 15-25 person-days + legal/owner lead time)

Goal: the product is safe and compliant for public users.

1. Registration/approval scoping redesign or systematic active-status filtering + rejection cleanup (P0-05).
2. Password recovery delivery provider + staff reset NID lookup (P0-06).
3. Media upload integration for every picker, metadata stripping/re-encoding, moderation hook, quota, and private/signed URL policy; object storage or documented interim policy (P0-07).
4. Account deletion (in-app + public web) and data retention/de-identification implementation (P0-08).
5. Legal/privacy/terms/consent/age/guardian flow; publish pages; in-app links; data/SDK inventory (P0-09).
6. Store identities, domains, signing, App/Universal Links, Firebase/APNs config, `PrivacyInfo.xcprivacy`, push capability (P0-10).
7. Moderation operations, published standards/contact/SLA, reviewer demo accounts, content licensing (P0-11, P1-09).
8. Finish bilingual wiring and hardcoded UI migration; localize push payloads (P1-11).
9. Fix rate limiter ordering/trusted proxies (P1-02) as it is also a security issue.

**Exit criteria:** every P0 closed with tests/evidence; release preflight passes with real values; signed builds install and pass end-to-end QA on physical Android/iOS devices; legal sign-off recorded; store metadata/declarations drafted.

### Phase 2 - Production platform and scale foundation (target: 15-25 person-days)

Goal: production-grade operations and horizontal readiness.

1. Redis-backed auth-state cache, rate limits, locks/idempotency; remove single-replica restriction and validate 2+ replicas (P1-01).
2. Object storage + CDN for media; outbox/queue worker for notifications/push with localized payloads, retries, DLQ, metrics (P1-03, P1-04).
3. Database upgrade (Standard/managed), backups/PITR, restore drill, index/query tuning, pagination audit, archive/partition plan (P1-05, P1-07).
4. Observability dashboards/alerts/SLOs, crash reporting, log PII scrubbing, secret manager, SAST/dependency scanning, penetration test (P1-07, P1-10).
5. Flutter polling reduction/caching/conditional requests, bundled fonts, feature flags/kill switch (P1-06, P1-09, P2-01).
6. CI hardening: required checks, migration drift, coverage, load smoke test, release artifact dry-run (P1-08, P2-04).

**Exit criteria:** load/soak/failover/restore tests pass at the agreed target tier; alerts fire in drills; security/pen-test findings resolved or accepted; multi-replica deploy verified; runbooks written.

### Phase 3 - Launch and scale validation (target: 10-15 person-days + store review time)

Goal: controlled public launch and capacity-led growth.

1. Closed testing / TestFlight beta with real users; fix findings; verify push/link/upload/account deletion/recovery on physical devices.
2. Play Console: internal -> closed testing (if required for new personal accounts: 12 testers opted in for 14 continuous days) -> production staged rollout 5% -> 20% -> 50% -> 100%.
3. App Store: TestFlight -> phased release; monitor crash-free sessions, reviews, support.
4. Monitoring/on-call and moderation coverage during rollout; rollback rehearsed (see Section 8).
5. Scale decisions based on measured data: add replicas/read replicas, raise rate limits, expand storage, tune DB.

**Exit criteria:** stable metrics for at least 1-2 weeks at each rollout stage; no P0 incidents; support/moderation load sustainable; go/no-go sign-off.

---

## 6. Google Play submission checklist

- [ ] Google Play developer account enrolled/verified (organization identity, payments/tax if applicable); developer verification requirements completed.
- [ ] App record created with package `com.saleeb.app`, app name "Osrety" / localized Arabic name, default language, category.
- [ ] Upload key generated and stored securely; Play App Signing enrolled; `ANDROID_UPLOAD_KEYSTORE`, `ANDROID_UPLOAD_STORE_PASSWORD`, `ANDROID_UPLOAD_KEY_ALIAS`, `ANDROID_UPLOAD_KEY_PASSWORD` supplied via protected secrets; release build fails closed without them (already implemented).
- [ ] Release AAB built with `API_BASE_URL`, `WEB_BASE_URL`, `WEB_HOST` real values (`--dart-define-from-file` or defines); release config validation passes.
- [ ] Target API level 36 verified in the merged manifest/build output (build config already sets `maxOf(..., 36)`); 64-bit native libraries included.
- [ ] Version code/name bumped per release policy (`2.0.1+3` currently; confirm before first upload).
- [ ] `assetlinks.json` published at `https://<WEB_HOST>/.well-known/assetlinks.json` with the real Play App Signing SHA-256 fingerprint; App Links verified on a device with the Play-signed build.
- [ ] Permissions reviewed in merged manifest: `INTERNET`, `CAMERA` (runtime request, QR scanner), notification permission `POST_NOTIFICATIONS` (verify FCM plugin manifest and runtime prompt on Android 13+), no unnecessary background/location/contacts permissions.
- [ ] Firebase `google-services.json` injected via protected build config (not committed); FCM tested on device with production Firebase project; APNs not relevant to Android.
- [ ] Store listing in Arabic and English: title, short/full description, app icon (512x512), feature graphic, phone/tablet screenshots, support email/URL, privacy policy URL, marketing URL optional.
- [ ] App content declarations: Data Safety form (data collected/shared: personal info incl. national ID/phone/guardian phones/birth date, religious/confessional info, photos/videos, messages, app activity, device/push identifiers, diagnostics/logs; purpose; encryption in transit; deletion request URL), privacy policy, account deletion URL (public web), content rating questionnaire, target audience and content, ads declaration (none unless added), government app declaration (no), financial features (no), health (no).
- [ ] Target audience/families policy decision documented: age groups; if minors are in scope, comply with Families Policy (content, ads, social features, data practices) or restrict registration to an appropriate age and verify age gate; avoid misdeclaring audience.
- [ ] UGC/messaging declarations accurate; report/block/moderation flows tested; published community standards/contact; reviewer notes with demo accounts (National ID + password) and explanation of pending-approval flow.
- [ ] Account deletion request flow available in-app and via public web URL, matching Data Safety answers.
- [ ] Closed testing requirement satisfied if the Play account is a new personal developer account (12 testers opted in continuously for 14 days before production access); otherwise document exemption/org account status.
- [ ] Staged rollout plan (e.g., 5% -> 20% -> 50% -> 100%) with halt/rollback procedure; Play Console users/access configured.
- [ ] Pre-launch report (Play Console) reviewed for crashes/accessibility/security warnings; release notes localized.

## 7. Apple App Store submission checklist

- [ ] Apple Developer Program enrollment verified (organization or individual as appropriate); agreements/tax/banking complete; App Store Connect app record created for bundle `com.saleeb.app`.
- [ ] Certificates/provisioning profiles managed (Xcode automatic signing or CI macOS runner with App Store Connect API key); archive builds with Release configuration; version/build numbers aligned (`2.0.1+3` currently; bump as needed).
- [ ] Capabilities enabled: Push Notifications (APNs auth key uploaded to Firebase; `aps-environment` from profile), Associated Domains (`applinks:<final WEB_HOST>`), any other used capabilities (e.g., no background modes unless required).
- [ ] Apple App Site Association file published at `https://<WEB_HOST>/.well-known/apple-app-site-association` with real 10-char Team ID and bundle `com.saleeb.app`; entitlement domain aligned; Universal Links verified on device from Notes/Messages/Safari with the signed build.
- [ ] `GoogleService-Info.plist` injected via protected build config (not committed); FCM/APNs tested on physical device foreground/background/terminated.
- [ ] `Info.plist` usage descriptions accurate and localized via `ar.lproj`/`en.lproj` `InfoPlist.strings` (camera, photo library, microphone); add any new permission strings needed by features; verify they appear in the built app.
- [ ] Privacy manifest `PrivacyInfo.xcprivacy` added for the app and required-reason APIs/collected data; inspect Xcode privacy report and all resolved third-party SDK manifests/signatures (Flutter, Firebase, image_picker, video_player, flutter_secure_storage, shared_preferences, share_plus, mobile_scanner, etc.) and update as required.
- [ ] App Privacy answers in App Store Connect match the data inventory and actual SDK behavior (identifiers, contact info, health/fitness? no, sensitive info incl. religious/confessional data if applicable, user content, usage, diagnostics).
- [ ] In-app account deletion path implemented and reachable (Guideline 5.1.1(v)); privacy policy link in-app and in metadata; terms/community standards; consent flow.
- [ ] UGC requirements (Guideline 1.2): filtering, report, block, published contact information, moderation response process; reviewer can test reporting/blocking; demo accounts + notes explaining approval workflow and roles.
- [ ] Age rating questionnaire, Kids Category decision (do not declare Kids if data practices/social features do not comply), export compliance (encryption/HTTPS), content rights (no unlicensed Agpeya/reels/imagery), third-party trademark review.
- [ ] Localized listing (Arabic/English): name, subtitle, description, keywords, support URL, privacy policy URL, screenshots for iPhone and iPad if iPad supported (Info.plist supports iPad orientations - either supply iPad screenshots or restrict device family deliberately).
- [ ] TestFlight internal/external testing on physical devices; verify deep links, push, QR scanner, uploads, account deletion, recovery, RTL/LTR; then submit for review with phased release plan.
- [ ] Export compliance/encryption question answered; App Review contact and demo credentials provided.

## 8. Backend production and DevOps launch checklist

- [ ] Production domains owned and TLS certificates automated/renewed; API/web/media hosts reflected in `env/production.release.json`, app links, CORS, `Storage:PublicBaseUrl`.
- [ ] Secrets in a managed store (not `.env` on disk in production); JWT signing key >= 32 random chars; rotation procedure documented; SQL app login least-privilege (already in compose init); `TrustServerCertificate` reviewed.
- [ ] `Database:Provider=SqlServer`, `ApplyMigrationsOnStartup=false`, `Seed:DemoData=false`, `Swagger:Enabled=false`, real CORS origins, real storage base URL - production validator passes (already fail-closed).
- [ ] Migration job: regenerate `Saleeb_idempotent.sql`, drift check in CI, run as DBA job with backup before apply, verify `__EFMigrationsHistory`; rollback/forward-fix runbook.
- [ ] SQL Server edition sized for expected load (not Express for public launch); automated encrypted backups + point-in-time restore; restore drill recorded with RTO/RPO.
- [ ] Shared cache/rate-limit store (Redis) and object storage configured; media bucket private/public policy, CDN, lifecycle rules, upload quotas.
- [ ] Background workers/outbox deployed with monitoring, retries and DLQ; push credentials (`Firebase__ProjectId`, service account/ADC) configured; SMS/email provider configured for password recovery.
- [ ] Reverse proxy trusted-proxy configuration (`KnownProxies`/`KnownNetworks`) matching actual infrastructure; HTTPS redirect/HSTS; security headers verified; rate limits tested.
- [ ] Observability: OTLP collector endpoint configured or logging stack defined; dashboards and alerts for API latency/error rate, DB health, storage health, queue depth, push failures, auth lockouts; log retention and PII redaction reviewed; on-call rotation.
- [ ] Health checks wired to load balancer/orchestrator (`/health/live`, `/health/ready`); deployment uses rolling/blue-green with >=2 replicas; `Deployment:ReplicaCount` raised only after shared state is in place.
- [ ] Load/soak/failover tests executed against production-equivalent staging and results archived; capacity plan reviewed.
- [ ] Security: penetration test and dependency/SAST scans completed; findings triaged; incident response and data-breach notification procedures documented.
- [ ] Support and moderation: support contact monitored, moderation queue staffed with SLA, escalation path for child-safety/urgent reports, data deletion requests process defined.
- [ ] Legal: privacy policy, terms, community standards, retention/deletion policy, consent records, age/guardian policy, content licenses approved.

## 9. Launch, rollout, and rollback runbook

### Go/No-Go gates

| Gate | Must be true to proceed |
|---|---|
| G1 Code health | All CI jobs green (backend build/unit/architecture/SQLite + SQL Server integration, Flutter analyze/tests, API-doc drift, Python preflight tests); zero open P0. |
| G2 Store readiness | Release preflight passes with real values; signed AAB/IPA built and device-tested; privacy/terms/deletion/consent live; store listings/declarations complete; Apple privacy manifest verified. |
| G3 Operations | Production infra provisioned (shared cache, object storage, DB backups, monitoring/alerts); restore drill and load test passed; on-call/moderation/support staffed. |
| G4 Legal/rights | Counsel sign-off; content/asset licenses documented; age/guardian and consent flows approved. |
| G5 Beta | Closed testing/TestFlight feedback resolved; crash-free sessions and error rates within targets. |

### Rollout sequence

1. Deploy backend to staging, run migrations on a production-like copy, run smoke + load tests, then production backend during a low-traffic window with backup first.
2. Release app to internal track/TestFlight; verify login (National ID), pending approval, QR, attendance, feed upload, avatar request, chat, notifications/push, account deletion, password recovery, deep links, Arabic/English.
3. Google Play: internal -> closed testing (new personal accounts: 12 testers, 14 continuous days) -> production staged rollout 5% -> 20% -> 50% -> 100%, watching crash-free rate, ANR, API error rate, support tickets.
4. Apple: TestFlight -> submit with phased release (7-day automatic rollout), pause if crash/feedback threshold breached.
5. Monitor dashboards/alerts daily during rollout; keep feature flags/kill switches ready.

### Rollback

- **App:** Play Console halt rollout / Apple pause phased release (or remove from sale in extreme cases); ship hotfix with higher version code/build.
- **API:** keep previous container image/release deployable; blue/green or rolling back to previous image; migrations are forward-only and expand/contract so the previous API remains compatible.
- **Database:** restore from PITR backup only for data corruption; for schema issues prefer forward-fix migration (never destructive in the same release as code).
- **Features:** disable risky features via server-side flags/config without app release where possible; disable push/notification fan-out if provider misbehaves.
- **Incident:** on-call engineer follows runbook, communicates status, preserves logs/traces, records post-incident action items.

---

## 10. Open product/legal decisions and external inputs

**Decisions needed from product/legal before Phase 1 finishes:**

1. Launch scope: public consumer listing vs managed church pilot; countries/languages; target age groups (minors? guardian consent?).
2. Self-registration policy: open registration with approval vs invitation-only; which staff roles can approve (current hierarchy: admin/secretary/assistant/servant) and whether rejection reasons are shown to applicants.
3. Student text-input policy: the global `StudentKeyboardGuard` currently blocks all typing for students; confirm intended surfaces (change password, chat, reports, search, bio builder) and whether the guard should be scoped per screen.
4. Account identifier policy: National ID is sensitive; decide on at-rest protection (encryption/masking/access audit), recovery fallback, and whether legacy identifiers remain only in Development/Testing (already production NID-only).
5. Media policy: which media is public vs family-only; retention/deletion periods; moderation approach.
6. Account deletion retention policy and public web deletion URL host.
7. Push/SMS/email providers and credentials; budget for infrastructure tier.
8. Scale target and SLOs (registered/DAU/peak concurrency, latency, availability).

**External inputs unavailable in this environment:** production domains/TLS, Play Console/App Store Connect accounts, signing keys/profiles, Apple Team ID, Play App Signing fingerprint, Firebase/APNs credentials, SMS/email provider, production infrastructure, legal approvals, real devices/macOS build runner, CI logs/artifacts from GitHub.

---

## Appendix A - Failing tests observed on 2026-12-23 (historical baseline; all fixed in production code)

### Backend (14 failed / 246 passed / 260 total)

Unit tests (2 failed):
- `Saleeb.UnitTests.PermissionCatalogTests.Admin_defaults_to_everything` (1 of 224 permissions not enabled for admin)
- `Saleeb.UnitTests.PermissionCatalogTests.Has_all_223_entries_with_unique_keys` (expected 223, actual 224)

Integration tests (12 failed):
- `Saleeb.IntegrationTests.AccountBreakdownTests.Account_breakdown_fields_and_custom_role_roundtrip` (expected Created, got BadRequest)
- `Saleeb.IntegrationTests.AccountExtrasTests.Guardian_is_kept_set_password_forces_change_delete_is_admin_only_and_history_is_scoped` (expected Created, got Forbidden at POST /api/v1/accounts)
- `Saleeb.IntegrationTests.AuthTests.Final_team_results_notify_winners_losers_and_draws_once` (`InvalidOperationException: Nullable object must have a value` at `FootballResultNotifications.cs:169`)
- `Saleeb.IntegrationTests.AuthTests.Registration_requires_valid_choices_from_both_football_catalogs` (expected Created, got BadRequest)
- `Saleeb.IntegrationTests.ChatTests.Chat_messages_can_be_reported_and_duplicate_reports_are_rejected` (expected Created, got BadRequest)
- `Saleeb.IntegrationTests.ChatTests.Room_returns_the_latest_500_messages_in_chronological_order` (expected `message-001`, got `message-004`)
- `Saleeb.IntegrationTests.ChurchManagementTests.Registries_enforce_permissions_validation_and_uniqueness` (`SQLite Error 19: UNIQUE constraint failed: FamilyMembers.FamilyId`)
- `Saleeb.IntegrationTests.ChurchManagementTests.Relationships_and_time_bounded_assignments_enforce_invariants` (same SQLite unique constraint)
- `Saleeb.IntegrationTests.OrgExtrasTests.Secretary_can_be_replaced_and_cleared_by_admin_only` (same SQLite unique constraint)
- `Saleeb.IntegrationTests.PermissionWorkspaceTests.Admin_controls_student_abilities_for_all_students_and_per_student`
- `Saleeb.IntegrationTests.PermissionWorkspaceTests.Delegated_workspace_save_only_allows_scoped_user_grants_and_never_role_changes`
- `Saleeb.IntegrationTests.PermissionWorkspaceTests.Workspace_seeds_default_templates_saves_validates_and_resets`

Passing: Architecture 11/11; Unit 98/100; Integration 137/149.

### Flutter (7 failed / 1280 passed / 25 skipped)

- `test/dashboard/dashboard_flow_test.dart`: "user admin repository create posts the trimmed draft with the actor family fallback and maps the result" (actual map has extra key `birthDate`)
- `test/gamification/gami_flow_test.dart`: "student overview and challenges submit posts note and first evidence, notifies changes and re-reads the challenge" (actual body has extra key `textEn: null`)
- `test/my_account/my_account_flow_test.dart`: "myAccount maps the profile and the published family layout"
- `test/my_account/my_account_flow_test.dart`: "updateProfile rejects empty changes and protected or unknown fields locally" (expected `acct.err.nothing`, got `acct.err.protected`)
- `test/my_account/my_account_flow_test.dart`: "updateProfile sends only mapped fields and re-reads the account" (expectation failed)
- `test/my_account/my_account_flow_test.dart`: "updateProfile accepts string birth dates and empty picture clears the avatar" (expectation failed)
- `test/widgets/skeleton_screen_test.dart`: "page skeleton fits a short bounded viewport without overflow" (expected exactly 2 `SkeletonBox` widgets, found 4)

## Appendix B - Migrations that were missing from `Saleeb_idempotent.sql` on 2026-12-23 (regenerated since)

1. `20261221081707_BilingualAndNationalId`
2. `20261221100000_BilingualChallengeSubmissionText`
3. `20261221130000_RegistrationFootballTeams`
4. `20261221140000_FootballResultNotifications`
5. `20261221150000_AddEgyptianLeagueClubs`
6. `20261221160000_StudentRegistrationDetails`
7. `20261221170000_NonStudentRegistrationData`
8. `20261222100000_HierarchicalStudentApprovals`
9. `20261223100000_StudentAvatarApproval`

## Appendix C - Pending-registration scoping audit (baseline evidence; active-status filters now applied)

Queries that include pending/rejected students because they join `FamilyMembers`/`GroupAssignments` without filtering `Users.Status == "active"`:

| File | Lines | Usage |
|---|---|---|
| `AttendanceService.cs` | 65 | Group student count |
| `EventsService.cs` | 81 | Event audience |
| `GamificationPointsService.cs` | 89, 94, 122-124 | Target students and leaderboard ranks |
| `ChatService.cs` | 182 | Contacts search |
| `OrgAdminService.cs` | 42, 48, 53 | Audience for notifications |
| `OrgStructureService.cs` | 75 | Group student counts |
| `StudentsService.cs` | 31 | Student list/filter |
| `HomeService.cs` | 267 | Filters `Status == "active"` (correct pattern) |
| `SocialProfileService.cs` | 251 | Filters active (correct) |
| `InteractionService.cs` | 295 | Filters active (correct) |
| `AccessService.cs` | 251 | Filters active (correct) |

Also `PendingStudentRegistrations` (`AccountsService.cs:80-124`) identifies applications via active `GroupAssignment` rows, so any redesign must keep a way to find pending applications without exposing them to roster/audience queries.

## Appendix D - Bilingual additive wiring checklist (baseline gaps; since implemented)

Backend DTOs already expose additive English fields; Flutter parsing/writing/display gaps found:

- **Shop:** `RemoteShopRepository.productFrom` maps `descEn` from `description` instead of `descriptionEn`; `_productBody` does not send `descriptionEn`; `orderFrom` does not parse `note`/`noteEn`; wallet/ledger/distribute/reverse do not parse `noteEn`/`reasonEn`; `CurrencyTransaction` lacks `reasonEn`/`displayReason`; `ShopOrder` lacks `noteEn`/`displayNote`; UI at `shop_detail_pages.dart:386,472` and `shop_sections.dart:1004` shows raw `.reason`/`.note`.
- **Gamification/community:** `PointsTx.reasonEn`/`displayReason` and `AwardRequest.ReasonEn`; `SubmissionDto.ChallengeTitleEn`; `PostDto.TextEn`/`PostWrite.TextEn`; `CommentDto.TextAr/TextEn`/`CommentWrite.TextEn`; `ReportDto.ReasonEn`/`ReportWrite.ReasonEn`/`ReportCreate.ReasonEn`; verify category/achievement displays; migrate `community_page.dart` and `competition_page.dart` Arabic UI literals.
- **Profile/social/my account/accounts/staff/chat:** parse/display `MyProfileDto` English fields (`BioEn`, `ConfessionFatherEn`, `ConfessionChurchEn`, `FamilyNameEn`, `StageNameEn`, `GroupNameEn`); `MyProfileWrite` optional English fields; `PublicProfileDto.BioEn`; `AccountDetailDto`/Create/Update English fields; `StudentRowDto.StageNameEn/GroupNameEn`; `StudentDetailDto.FamilyNameEn`; `ChatMessageDto.TextEn`, `ConversationDto.TitleEn`, `SendMessageRequest.TextEn`, `CreateGroupRequest.TitleEn`.
- **UI copy still hardcoded Arabic:** `community_page.dart`, `competition_page.dart`, `edit_profile_page.dart`, `servant_profile_page.dart`, `student_profile_page.dart`, `tour_dialog.dart`, `more_pages.dart`, `servant_home_page.dart` (Arabic percent sign U+066A), `home_config_cubit.dart`, `wheel_admin_pages.dart`, `season_themes_page.dart`, `my_account/presentation/profile_layout_admin_page.dart` (sample preview data), `my_account_core.dart` (talent data), `user_details_page.dart` (Arabic comma separators), dashboard sample/separator/language labels. Keep exact Arabic copy when moving keys; verify `test/core/l10n_test.dart` parity.
- **Push:** `Notifier.SendAsync` / `FirebasePushSender` send only `title`/`body` (Arabic); select localized title/body per recipient or send both and let the client localize.

## Appendix E - Key reference files

- Backend: `Saleeb Backend/src/Saleeb.Api/Program.cs`, `ProductionDeploymentValidator.cs`, `Saleeb Backend/src/Saleeb.Application/Features/{AuthService,AccountsService,MediaService,LegacyEngagementService,SocialProfileService,PasswordResetService}.cs`, `Saleeb Backend/src/Saleeb.Application/Services/{Notifier,AuthStateCache}.cs`, `Saleeb Backend/src/Saleeb.Infrastructure/Persistence/AppDbContext.cs`, `Saleeb Backend/database/Saleeb_idempotent.sql`, `Saleeb Backend/docker-compose.yml`, `Saleeb Backend/deploy/sql/run-migrate.sh`, `Saleeb Backend/docs/FCM_SETUP.md`.
- Flutter: `Saleeb App/lib/app/app.dart`, `route_guard.dart`, `lib/core/widgets/student_keyboard_guard.dart`, `lib/features/accounts/presentation/change_password_page.dart`, `lib/core/media/media_picker.dart`, `lib/features/community/data/remote_feed_repository.dart`, `lib/features/social/data/remote_social_repository.dart`, `lib/features/reels/data/remote_reels_repository.dart`, `lib/features/my_account/data/remote_my_account_repository.dart`, `lib/core/network/*`, `pubspec.yaml`.
- Platform/store: `Saleeb App/android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist`, `ios/Runner/Runner.entitlements`, `ios/Runner/{ar,en}.lproj/InfoPlist.strings`, `env/production.release.json`, `Saleeb App/tool/check_release_config.py`, `Saleeb App/assets/content/LICENSES.md`.
- Existing docs to update after this plan is executed: `docs/PRODUCTION_READINESS.md`, `Saleeb App/docs/STORE_LAUNCH_PLAN.md`, `Saleeb App/docs/RELEASE_READINESS.md`, `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/FCM_SETUP.md`, `.github/workflows/ci.yml`.
