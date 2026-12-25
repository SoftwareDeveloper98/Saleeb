# Settings and More

> **Status (2026-12-24): remote API backed.** `RemoteAboutInfoRepository` (`data/remote_about_info_repository.dart`), `RemoteAccountDeletionRepository` (`data/remote_account_deletion_repository.dart`) and `RemoteLegalRepository` (`lib/features/legal/data/remote_legal_repository.dart`) call the authenticated API; Settings hosts language/theme, about, legal links (privacy, terms, community standards), personal QR (`/shared/qr`) and in-app account deletion. Sections below mentioning mock seed files, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Settings (language, theme, about, **replay tours**) and the 'More' menu.

**Implemented:** language switch (ar/en, RTL/LTR), about, replay tours entry.  
**Planned / not implemented:** notification preferences, account deletion (🧭).

## 2. User flow

More → Settings → Language / About / Replay tours.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/settings/
  presentation/pages/more_pages.dart
```

## 4. Data models

No domain models (uses `core/l10n` and the tours feature).

## 5. JSON examples

This feature has no JSON seed of its own; its data comes from other features (see section 8).

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| PATCH | `/me/settings` | language/notification preferences (optional) | signed-in |

## 7. Backend implementation guide

Settings can stay local; store only what must follow the user across devices.

## 8. Current mock implementation

Local storage.

## 9. Production integration guide

Optional: sync preferences.

## 10. Testing

`test/core/l10n_test.dart` covers translation parity.
