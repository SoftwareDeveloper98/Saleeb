# Splash

> **Status (2026-12-24): UI only, no repository.** The splash screen waits at least `AppConfig.splashDuration` (900 ms), restores the session through the auth/secure storage layer and routes to login or the role home; there is no mock data collection. Sections below mentioning mock seed files or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Animated start screen. Waits at least `AppConfig.splashDuration`, restores the session and decides the first route.

**Implemented:** animation, session restore hand-off, first-install detection.  
**Planned / not implemented:** none.

## 2. User flow

Open app → splash animation → `SplashCubit` waits for `AuthBloc` → route to onboarding (first install), login, or the role's home.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/splash/
  presentation/cubit/splash_cubit.dart
  presentation/pages/splash_page.dart
```

## 4. Data models

No models. `SplashCubit` only emits a ready state.

## 5. JSON examples

This feature has no JSON seed of its own; its data comes from other features (see section 8).

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| — | — | No backend calls of its own (uses auth restore). | — |

## 7. Backend implementation guide

Nothing to implement. A `GET /app/config` endpoint (PROPOSED) could later deliver a minimum-supported-version check so splash can force an update.

## 8. Current mock implementation

Fixed delay only.

## 9. Production integration guide

Optionally call a version/maintenance endpoint (PROPOSED) before navigating.

## 10. Testing

Covered indirectly by `test/features/router_redirect_test.dart`.
