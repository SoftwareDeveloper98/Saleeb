# Release readiness — publication gate

This is a **fail-closed** release checklist. A green local check does not substitute for store review, service-provider configuration, licensed content, or production operations. Mark a requirement complete only after its evidence has been checked in the intended production environment.

## Automated preflight

From `Saleeb App/`, run:

```bash
python tool/check_release_config.py --config-file env/production.release.json
python tool/check_release_config.py --config-file env/production.release.json --android-signing
python tool/check_release_config.py --config-file env/production.release.json --verify-published-links
```

Each invocation validates values from the specified Flutter JSON define file, including its `APP_FLAVOR`, API/web URLs and website host. `APPLE_TEAM_ID` must be supplied through the environment for every run. The Android signing check additionally requires protected environment variables `ANDROID_UPLOAD_KEYSTORE`, `ANDROID_UPLOAD_STORE_PASSWORD`, `ANDROID_UPLOAD_KEY_ALIAS`, and `ANDROID_UPLOAD_KEY_PASSWORD`. Signing credentials must come from the platform's protected secret store; never add them to a checked-in config, repository, or build log. The published-links option requires network access to both `/.well-known/assetlinks.json` and `/.well-known/apple-app-site-association` on `WEB_BASE_URL`.

The preflight validates HTTPS URLs with public-DNS-shaped hostnames, rejects placeholders and local/IP hosts, checks consistency between configured web host and iOS Associated Domains, checks Android/iOS app identifiers and association metadata, and can compare deployed association JSON with checked-in copies. It intentionally fails with the current placeholder values. It does **not** provision a domain, sign an app, verify store accounts, or prove that a deployed API is secure or healthy. Treat its success as configuration evidence only.

Flutter `--dart-define-from-file` consumes JSON. All `production.*.json` define files are JSON objects; do not convert them to shell `KEY=value` syntax. The release build must use the same reviewed file checked by preflight.

The Python tests run from `Saleeb App/` with:

```bash
python -m unittest discover -s test -p '*_test.py' -v
```

## Release gates and evidence still required

| Area | Workspace preparation | Required before publication |
|---|---|---|
| Domains, HTTPS, app links | Android/iOS/web association files and URL preflight exist. | Owner supplies final API/web domains, Apple Team ID, Android Play App Signing SHA-256 fingerprint. Publish both association files and pass `--verify-published-links`; verify links on real devices and store-signed builds. |
| Signing and store accounts | Android signing preflight checks all required inputs and keystore path. | Configure protected Android upload key, Apple distribution certificate/provisioning, Play Console and App Store Connect accounts, app records, privacy declarations, age/content ratings, and store listing. Never check credentials into source. |
| Artwork and licensed content | `assets/content/LICENSES.md` records source and rights notes; unresolved reference art is documented. | Replace placeholder/reference artwork with owned or licensed production assets; obtain written rights for any non-public-domain Bible/Agpeya material and ship only approved content. Confirm attribution and redistribution terms for every bundled asset. |
| Password recovery and notifications | Recovery delivery supports `none`/`webhook`/`smtp` behind `IRecoverySender` with retries, cooldown and audit; codes are echoed only in demo/testing. Notifications persist an inbox row plus a durable push outbox row delivered by a retrying worker (`PushOutboxWorker`) with localized `title`/`titleEn` and `body`/`bodyEn`; push client/platform setup is documented in `docs/FCM_SETUP.md`. | Select and configure production email/SMS delivery and push providers, verify sender/domain credentials, APNs/FCM credentials, token lifecycle, abuse/rate limits, delivery and opt-out behavior. Run end-to-end tests with real provider sandboxes/production accounts. No provider secrets were supplied. |
| Backend, database, media, deployment | Backend deployment and migration guides cover production setup; CI covers builds and integration suites. `database/Saleeb_idempotent.sql` matches all 39 migrations; image uploads are metadata-stripped (no re-encode) with per-user quotas, and production `Deployment:ReplicaCount` stays fail-closed at 1 (only DB-backed outbox/worker leases are replica-safe). | Provision production infrastructure, backups/PITR, restore drill, TLS, secrets, least-privilege DB/storage identities, upload size/type/quarantine policies, CDN/object-storage lifecycle, monitoring/alerts, migration/rollback plan, staging smoke test, and deployment approval. Confirm demo seeding is disabled and readiness/health checks behave correctly. |
| Publishing and moderation | Server remains authoritative for family/student publishing and interaction gates. A family-disabled interaction returns a stable `interaction_disabled` API code and gets a localized, actionable client message; this does not change permissions. | Verify role/family matrix for Reels create, share, and comments independently on server, and test moderation/report/block flows with representative student and staff accounts. Confirm escalation and response owners. |
| Privacy and child safety | Server-side authorization, family isolation and child-safety checks remain enforced; legal pages (`/privacy`, `/terms`, `/community-standards`, `/account-deletion`, `/legal/{key}`), consent versioning (`UserConsents`), registration age/guardian fields, in-app account deletion and the public deletion-request endpoint are implemented; reporting and blocking exist in the app/API. | Approve public privacy policy, terms, child-safety standards, data retention/deletion/export process, lawful basis/consent for the target region and age group, support contact, and incident-response contacts. Verify store privacy forms match actual analytics, diagnostics, push, and media processing. Obtain legal/owner sign-off. |
| QA, performance, media | CI defines Flutter/.NET builds and tests plus SQL Server integration tests; API docs drift check is available. Local gates pass on 2026-12-24: backend 260/260 tests, 39 migrations with clean model snapshot, Flutter analyzer clean, 1306 offline tests passed / 25 live skipped / 0 failed, 7 Python preflight tests. | Run full CI with supported Flutter/Dart/.NET versions, SQL Server integration tests, physical Android/iOS device matrix, accessibility/RTL, low-bandwidth and interruption cases, upload/playback/transcoding on production-equivalent storage, load/soak tests, restore and migration drills. Record representative performance baselines; do not infer improvement without measurements. |
| Logs and diagnostics | Release/profile Flutter logging is disabled by default and diagnostics redact sensitive headers, tokens, passwords and QR payloads. | Verify release builds do not emit personal data or secrets through application, proxy, crash, or provider logs. Set retention/access controls and test alert routing without exposing child data. |

## Current known blockers (checked 2026-12-24)

- `env/production.release.json` deliberately still points at `https://api.yourdomain.com/api/v1/`; the real production API/web domain and deployed host are not provided.
- Android `assetlinks.json` and Apple association metadata contain placeholder signing/team identifiers. Real Play App Signing fingerprint and Apple Team ID are required.
- Store accounts, signing credentials, deployment access, production database/storage, provider accounts/credentials, licensed content approvals and final artwork have not been supplied. None are represented as complete by this repository checklist.
- Production infrastructure remains single-replica by design: push outbox claims and scheduled worker leases are database-backed, but auth-state cache, rate limits and wheel locks are still process-local until shared stores are provisioned.
- Local coding checks are green as of 2026-12-24 (backend 260/260 tests, Flutter 1306 passed / 25 skipped / 0 failed, analyzer clean); CI on GitHub, standalone SQL Server integration, device/emulator QA, provider delivery and production deployment checks are still required before release.
- No production-scale benchmark or representative media pipeline verification has been performed.

Keep this checklist with the release candidate and attach evidence (build ID, CI run, device matrix, deployment revision, migration/restore result, provider test IDs, legal approvals and store submission status) in the team's release record. Do not put secrets or children's personal data in that evidence.
