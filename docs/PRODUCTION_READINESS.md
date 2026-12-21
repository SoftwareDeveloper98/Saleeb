# Osrety production-readiness status

This tracker distinguishes code delivered in this repository from operational work that cannot be completed here. “Implemented” means repository controls or automation exist; it does **not** mean production approval, successful deployment, or store acceptance.

## Four-phase tracker (20 work items)

| Phase | # | Work item | Status and next owner/action |
|---|---:|---|---|
| **1 — Store identity and signing** | 1 | Google Play developer account, legal identity, payments/tax profile | **External blocker:** account owner must enroll/verify the publisher and accept current Play terms. |
| | 2 | Apple Developer Program and App Store Connect enrollment | **External blocker:** organization owner must enroll/verify the legal entity and complete agreements. |
| | 3 | Android release signing configuration | **Repository implemented:** release builds no longer fall back to debug signing and require a dedicated upload keystore. **External blocker:** create/protect the keystore, configure Play App Signing, and supply secrets to CI. |
| | 4 | iOS signing, certificates, and provisioning | **External blocker:** Apple-managed signing identities/profiles and a macOS/Xcode release runner are required. |
| | 5 | App identity and release versioning | Existing Android/iOS app identity is retained; app version is advanced to `2.0.1+3`. **Owner action:** verify final identifiers, store records, and release version/build-number policy before submission. |
| **2 — Public domains and app links** | 6 | Production API, web, and media domains with TLS | **External blocker:** choose/control DNS names, provision certificates, and confirm public reachability. |
| | 7 | Fail-closed release URL configuration | **Repository implemented:** release app startup rejects non-HTTPS/placeholder/local endpoints; API production checks public storage/CORS origins. |
| | 8 | Android Digital Asset Links | **External blocker:** replace the placeholder fingerprint with the actual Play App Signing SHA-256, publish `assetlinks.json`, and verify from public networks. |
| | 9 | Apple Universal Links | **External blocker:** insert the real 10-character Apple Team ID in the association file, align the `saleeb.app` entitlement (or approved final domain), publish, and verify. |
| | 10 | Release configuration/app-link preflight | **Repository implemented:** `Saleeb App/tool/check_release_config.py` validates URL, bundle/package, association metadata, and optional published-file/signing checks. Python unit tests cover URL rejection rules. |
| **3 — Backend deployment and operations** | 11 | Repeatable CI and dependency automation | **Repository implemented, CI run pending:** root workflows build/test .NET and Flutter, check API-doc drift, run live QA and SQL Server integration; root Dependabot covers Flutter, NuGet, and Actions. First GitHub run must be reviewed. |
| | 12 | Production configuration safety | **Repository implemented:** API startup rejects unsafe database, migration, demo-seed, Swagger, CORS, storage, and replica settings. Compose requires explicit public origins; local preview uses a named opt-in bypass. |
| | 13 | Database migration rehearsal and production SQL validation | **Owner action:** rehearse migrations against the provisioned SQL Server and record rollback/forward recovery; automated CI SQL Server tests are added but unverified until CI runs. |
| | 14 | Durable media/object storage and access policy | **External blocker:** provision production storage, private access/retention controls, delivery/CDN policy, and test uploads/downloads. Current deployment media volume is local to its host. |
| | 15 | Backup/restore, monitoring, security, and capacity | **External blocker:** configure alerting/secret rotation, perform and record a restore drill, security review, and load/concurrency tests. Horizontal replicas are deliberately rejected because auth state, rate limits, wheel locks, and uploads are not yet shared/distributed. |
| **4 — Product, compliance, and launch validation** | 16 | Push notification delivery | **Not production-ready:** app push service is a no-op and backend sender only logs. Implement provider delivery, configure APNs/FCM credentials, and verify end-to-end on physical devices. The settings screen now explains unavailability rather than implying permission activation works. |
| | 17 | Chat moderation, reporting, blocking, and escalation | **Repository implementation added:** users can report another member’s chat message into the family-scoped moderation queue and block private-chat contacts; the API rejects new private chats and messages when either person has blocked the other. Integration tests were added for reporting, duplicate reports, scope isolation, block/unblock state, and blocked messaging; **they have not been run here**. **Still required:** validate the moderation queue with staff roles and define the operational escalation policy. |
| | 18 | Privacy, legal, age, and content-rights review | **External blocker:** obtain legal/privacy approval for terms, privacy notice, retention/deletion, consent/age obligations, SDK disclosures, store privacy declarations, and scripture/media/content licenses. |
| | 19 | Physical-device beta and accessibility/localization | **External blocker:** validate signed iOS/Android builds on real devices, including onboarding, permissions, links, accessibility, Arabic/English, offline/error flows, push, and upgrades. iOS permission prompts now have English/Arabic localized descriptions. |
| | 20 | Store review, staged rollout, and rollback | **External blocker:** complete TestFlight/Play internal testing and store review, then rehearse staged rollout, monitoring, and rollback with release owners. |

## Additional repository hardening

- Flutter and .NET SDK baselines are recorded in `Saleeb App/.fvmrc` and `Saleeb Backend/global.json`.
- Android compile/target SDK floors are set to API 36. Release signing requires protected upload-key inputs.
- Chat room history returns the newest 500 messages in chronological display order. Unread totals are aggregated in the database rather than by loading every candidate message timestamp; an integration regression test covers the history window.
- QA bootstrap scripts use the valid 14-digit National ID expected by backend seed validation.
- The API reference was regenerated from the existing OpenAPI document; its generator now normalizes embedded newlines so `git diff --check` stays clean.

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

The local environment has Python and Node, but no Flutter/Dart, .NET SDK, or Xcode toolchain. It also has no production domains, store accounts, credentials, SQL Server service, or physical devices. The Python preflight tests, YAML/JSON/plist parsing, shell syntax check, API-doc generation check, and `git diff --check` pass. Full Flutter/.NET builds and tests, SQL Server service CI, signed builds, public link verification, restore/load drills, and device/store validation remain pending.
