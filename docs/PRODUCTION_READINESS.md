# Osrety production-readiness status

This tracker distinguishes code delivered in this repository from operational work that cannot be completed here. "Implemented" means repository controls or automation exist; it does **not** mean production approval, successful deployment, or store acceptance.

**Last verified:** 2026-12-24 (Windows, Flutter 3.50.4 / Dart 3.14.4, .NET SDK 11.0.101 targeting `net10.0`).

## Current repository gate results

| Gate | Result |
|---|---|
| `dotnet build Saleeb.sln -c Release` | PASS - 0 errors, 4 known warnings (2 obsolete-API CS0618 in `FirebasePushSender.cs`, 2 nullable CS8600 in generated migration code) |
| `dotnet test Saleeb.sln -c Release --no-build` | PASS - **260/260** (Architecture 11, Unit 100, Integration 149) on throw-away SQLite with real EF migrations and seed |
| `dotnet ef migrations has-pending-model-changes` (Release) | PASS - model snapshot in sync; **39 migrations**, latest `20261223140000_AddPushOutboxAndWorkerLease` |
| `database/Saleeb_idempotent.sql` | Regenerated for all 39 migrations: 90 application tables (plus `__EFMigrationsHistory`), 173 indexes, 55 unique indexes |
| `node tools/generate-api-docs.mjs --check` | PASS - `docs/swagger.json` + `docs/API_Documentation.md` in sync: 360 paths, 458 operations, 38 tags |
| `flutter analyze --no-pub --fatal-infos lib` | PASS - No issues found |
| `flutter test --no-pub --reporter compact` | PASS - **1306 passed, 25 skipped (live without `LIVE_*` defines), 0 failed** |
| `python -X utf8 -m unittest discover -s test -p "*_test.py"` | PASS - 7 release-preflight tests |
| `python tool/check_release_config.py --config-file env/production.release.json` | FAIL (expected, fail-closed) - release domains, Team ID, signing and association placeholders are still external inputs |

## Four-phase tracker (20 work items)

| Phase | # | Work item | Status and next owner/action |
|---|---|---:|---|
| **1 - Store identity and signing** | 1 | Google Play developer account, legal identity, payments/tax profile | **External blocker:** account owner must enroll/verify the publisher and accept current Play terms. |
| | 2 | Apple Developer Program and App Store Connect enrollment | **External blocker:** organization owner must enroll/verify the legal entity and complete agreements. |
| | 3 | Android release signing configuration | **Repository implemented:** release builds no longer fall back to debug signing and require a dedicated upload keystore. **External blocker:** create/protect the keystore, configure Play App Signing, and supply secrets to CI. |
| | 4 | iOS signing, certificates, and provisioning | **External blocker:** Apple-managed signing identities/profiles and a macOS/Xcode release runner are required. |
| | 5 | App identity and release versioning | Existing Android/iOS app identity is retained; app version is `2.0.1+3`. **Owner action:** verify final identifiers, store records, and release version/build-number policy before submission. |
| **2 - Public domains and app links** | 6 | Production API, web, and media domains with TLS | **External blocker:** choose/control DNS names, provision certificates, and confirm public reachability. |
| | 7 | Fail-closed release URL configuration | **Repository implemented:** release app startup rejects non-HTTPS/placeholder/local endpoints; API production checks public storage/CORS origins. |
| | 8 | Android Digital Asset Links | **External blocker:** replace the placeholder fingerprint with the actual Play App Signing SHA-256, publish `assetlinks.json`, and verify from public networks. |
| | 9 | Apple Universal Links | **External blocker:** insert the real 10-character Apple Team ID in the association file, align the `saleeb.app` entitlement (or approved final domain), publish, and verify. |
| | 10 | Release configuration/app-link preflight | **Repository implemented:** `Saleeb App/tool/check_release_config.py` validates URL, bundle/package, association metadata, app flavor and optional published-file/signing checks. Python tests cover URL and identity rejection rules. |
| **3 - Backend deployment and operations** | 11 | Repeatable CI and dependency automation | **Repository implemented:** root workflows build/test .NET and Flutter, check API-doc drift, run live QA and SQL Server integration; root Dependabot covers Flutter, NuGet, and Actions. **Owner action:** review the first GitHub Actions run (workflows were not executed on GitHub from this workspace). |
| | 12 | Production configuration safety | **Repository implemented:** API startup rejects unsafe database, migration, demo-seed, Swagger, CORS, storage, recovery-provider and replica settings. Production `Deployment:ReplicaCount` remains fail-closed at 1 until shared state exists. Compose requires explicit public origins; local preview uses a named opt-in bypass. |
| | 13 | Database migration rehearsal and production SQL validation | **Repository implemented:** 39 migrations, regenerated `database/Saleeb_idempotent.sql` with 90 application tables / 173 indexes / 55 unique indexes, `has-pending-model-changes` clean, real-migration SQLite integration suite green. **Owner action:** rehearse the script on the provisioned SQL Server (fresh and upgrade), record rollback/forward-fix evidence, and run the SQL Server integration job. |
| | 14 | Durable media/object storage and access policy | **Repository implemented:** uploads are magic-byte + reference validated, embedded image metadata (EXIF/XMP/text) is stripped by `MediaMetadataSanitizer` (JPEG/PNG/WebP containers; no re-encode), per-user quotas (`Storage:MaxFilesPerUser=500`, `MaxBytesPerUser=512 MB`, `409 storage_quota_exceeded`), `/media` responses hardened, and every Flutter picker (`core/media/media_upload.dart`) uploads via `POST api/v1/media`. **External blocker:** provision production object storage/CDN, private access/retention/lifecycle controls, and test delivery. Current deployment media volume is local to its host. |
| | 15 | Backup/restore, monitoring, security, and capacity | **External blocker:** configure alerting/secret rotation, perform and record a restore drill, security review, and load/concurrency tests. Horizontal scaling (P1-01) is partially implemented only: push outbox claims and birthday/football/hot-campaign worker leases are DB-backed, but auth-state cache, rate limiters and wheel locks are still process-local, so `ReplicaCount` stays 1 in production. |
| **4 - Product, compliance, and launch validation** | 16 | Push notification delivery | **Repository implemented:** transactional push outbox rows written with each inbox notification; background `PushOutboxWorker` claims batches, retries with backoff, dead-letters after max attempts, records metrics and sends bilingual `title`/`titleEn` + `body`/`bodyEn`; `FirebasePushSender` batches FCM, disables unregistered tokens and throws on retryable failures so the outbox retries. Missing Firebase config is a safe no-op. **External blocker:** configure production FCM/APNs credentials, inject `google-services.json`/`GoogleService-Info.plist`, and verify delivery on physical devices. |
| | 17 | Chat moderation, reporting, blocking, and escalation | **Repository implemented:** users report another member's chat message into the family-scoped moderation queue and block private-chat contacts; the API rejects new private chats/messages when either side has blocked the other. Integration tests for reporting, duplicates, scope isolation, block/unblock and blocked messaging pass in the 149-test integration suite. **Still required:** validate the moderation queue with staff roles and define the operational escalation policy. See `docs/MODERATION_OPERATIONS.md`. |
| | 18 | Privacy, legal, age, and content-rights review | **Repository implemented:** published legal pages (`/privacy`, `/terms`, `/community-standards`, `/account-deletion`, `/legal/{key}`), `GET api/v1/legal/documents`, consent versioning (`UserConsents`, version `2026-12-23`), registration birth date/guardian consent fields, in-app account deletion (`POST api/v1/me/account-deletion`) plus public web deletion requests (`POST api/v1/public/account-deletion-requests`), and in-app Settings links. **External blocker:** obtain legal/privacy approval and confirm retention/licence obligations for launch countries. |
| | 19 | Physical-device beta and accessibility/localization | **Repository implemented:** bilingual additive parsing/writing and Arabic/English UI copy moved to l10n with parity tests (`test/core/l10n_test.dart`), bundled Cairo font, lifecycle-aware polling timers, 900 ms splash, and compact/tablet/large-text UI audit tests passing in both locales. **External blocker:** validate signed iOS/Android builds on real devices, including onboarding, permissions, links, accessibility, RTL/LTR, offline/error flows, push, and upgrades. |
| | 20 | Store review, staged rollout, and rollback | **External blocker:** complete TestFlight/Play internal testing and store review, then rehearse staged rollout, monitoring, and rollback with release owners. |

## Additional repository hardening

- Flutter and .NET SDK baselines are recorded in `Saleeb App/.fvmrc` and `Saleeb Backend/global.json`.
- Android compile/target SDK floors are set to API 36. Release signing requires protected upload-key inputs.
- Login is National ID + password for every role; `GET api/v1/auth/me/qr` returns a 120-second signed personal QR for every role. Password recovery supports `none`, `webhook` and `smtp` delivery providers (`RecoveryDelivery__*`) with retries/cooldown, staff lookup matches National IDs, and codes are only echoed in demo/testing.
- Chat room history returns the newest 500 messages in chronological display order; unread totals are aggregated in the database.
- Request pipeline: `UseRateLimiter()` now runs after `UseAuthentication()` (per-user write partitioning once authenticated, per-IP for auth) and before `UseAuthorization()`; forwarded headers trust only loopback plus explicitly configured `ReverseProxy:KnownProxies`/`KnownNetworks`.
- Performance: hot read paths use `AsNoTracking`, projections/batching, targeted composite indexes (latest `PerformanceIndexes` migration), response caching/ETag support for slow-changing catalogs, and `LifecyclePeriodicTimer` pauses polling in background lifecycle states.
- Diagnostics: debug builds log through `logger` + `pretty_dio_logger` with `LogRedactor` masking secrets and an in-app Talker diagnostics screen (`talker_flutter` pinned to `5.3.0`); release/profile builds stay silent; `ENABLE_LOGGING=false` disables debug logging.
- QA bootstrap scripts use the valid 14-digit National ID expected by backend seed validation.
- The API reference (`docs/swagger.json`, `docs/API_Documentation.md`) is generated and checked in CI drift checks.

## Release preflight

From `Saleeb App`, install Python 3 and provide deployment-specific values, then run:

```sh
API_BASE_URL=https://api.saleeb.app/api/v1/ \
WEB_BASE_URL=https://saleeb.app/ \
WEB_HOST=saleeb.app \
APPLE_TEAM_ID=ABCDEFGHIJ \
python tool/check_release_config.py
```

The domain and team values are examples only. The current association files intentionally contain placeholders, so preflight must fail until release owners replace them with actual values and align the iOS entitlement. To check that public association JSON exactly matches checked-in metadata, add `--verify-published-links`. To verify Android release-secret presence and keystore path, add `--android-signing` and provide `ANDROID_UPLOAD_KEYSTORE`, `ANDROID_UPLOAD_STORE_PASSWORD`, `ANDROID_UPLOAD_KEY_ALIAS`, and `ANDROID_UPLOAD_KEY_PASSWORD` through secure local/CI secrets. Never commit signing material.

Build release artifacts with Flutter defines matching the verified URLs; provide Android signing inputs through the environment consumed by `Saleeb App/android/app/build.gradle.kts`. iOS signing still requires Xcode and Apple-managed credentials.

## Verification caveats

The local environment now has Flutter 3.50.4/Dart 3.14.4, .NET SDK 11.0.101 and Python 3/Node. All backend and Flutter test suites, analyzer, API-doc drift and Python preflight tests pass as recorded above. Still unavailable/unverified here: production domains and TLS, store accounts and credentials, signing keys/profiles (including Apple Team ID and Play App Signing fingerprint), Firebase/APNs/SMS/email provider credentials, provisioned production SQL Server/object storage/Redis, physical iOS/Android devices, a macOS/Xcode runner, live GitHub Actions execution, SQL Server execution of the full integration suite, load/soak/failover/restore drills, and legal/store approvals.
