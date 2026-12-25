# Placeholder / coming soon

> **Status (2026-12-24): static screen, no repository.** The placeholder page is UI only; features listed as "coming soon" are those the backend does not offer yet (operations without an endpoint return `ApiUnsupportedFailure`, never mock data). Sections below mentioning localStorage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Generic 'coming soon' page used for features not built yet (`/student/soon`).

**Implemented:** page.  
**Planned / not implemented:** remove when features ship.

## 2. User flow

Entry points that are not ready navigate to this page.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/placeholder/
  presentation/pages/coming_soon_page.dart
```

## 4. Data models

None.

## 5. JSON examples

This feature has no JSON seed of its own; its data comes from other features (see section 8).

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| — | — | none | — |

## 7. Backend implementation guide

Nothing.

## 8. Current mock implementation

Static page.

## 9. Production integration guide

Delete when unused.

## 10. Testing

None.
