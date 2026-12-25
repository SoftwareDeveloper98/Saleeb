# First-installation onboarding (`first_installation`)

> **Status (2026-12-24): API with shipped-asset fallback.** `AssetOnboardingRepository` (`data/asset_onboarding_repository.dart`) calls `api/v1/onboarding` and shows the editor-published pages; it falls back to shipped onboarding pages only when nothing is published or the server is unreachable. Sections below mentioning mock seed files, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Walk-through shown once, before login, on a fresh install. **Independent** from the post-login system in `internal_onboarding/` (separate models, repository, storage, display and admin page). Content is admin-editable with draft/publish, seasonal variants and a language per slide.

**Implemented:** slides with image/icon/animation, seasonal slides, skip, draft → publish, reset, granular admin permissions (`onboarding_first.*`).  
**Planned / not implemented:** per-slide analytics, A/B variants (🧭).

## 2. User flow

1. First launch: `OnboardingFlow` reads the **published** config (+ active season variant) and shows slides; skip/finish stores a local flag.
2. Admin (`/dash/onboarding`): edit slides in a draft → preview → publish. Seasonal slides appear when the season engine reports an active season.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/onboarding/
  data/mock_onboarding_repository.dart
  domain/onboarding_config.dart
  domain/onboarding_repository.dart
  presentation/cubit/onboarding_cubit.dart
  presentation/onboarding_flow.dart
  presentation/pages/onboarding_page.dart
```

## 4. Data models

`OnboardingConfig` (`kind: 'first_installation'`, slides, seasonal slide sets, flags), `OnboardingDraft`. Defined in `domain/onboarding_config.dart`.

## 5. JSON examples

Real seed record from `assets/mock/onboarding/onboarding_config.json`:

```json
{
  "revision": 1,
  "seasonalEnabled": true,
  "settings": {
    "skipVisible": true,
    "showPrevious": true,
    "nextAr": "",
    "nextEn": "",
    "prevAr": "",
    "prevEn": "",
    "startAr": "",
    "startEn": "",
    "skipAr": "",
    "skipEn": ""
  },
  "pages": [
    {
      "id": "page-1",
      "enabled": true,
      "titleAr": "أسرة واحدة، فرحة واحدة",
      "titleEn": "One family, one joy",
      "subtitleAr": "اتابع اجتماعاتك وإشعارات الأسرة وآية اليوم في مكان واحد.",
      "subtitleEn": "Follow your meetings, family notifications and the verse of the day in one place.",
      "image": "assets/images/saleeb/hero_home.jpg",
      "animation": "slide",
      "layout": "imageTop",
      "align": "center"
    }
  ],
  "seasonal": {
    "nativity_feast": {
      "enabled": true,
      "patches": {
        "page-1": {
          "titleAr": "كل سنة وأنتم طيبين",
  …
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/onboarding/first-installation` | published config (public, cacheable) | public |
| GET | `/admin/onboarding/first-installation/draft` | draft + diff | `onboarding_first.view` |
| PUT | `/admin/onboarding/first-installation/draft` | save draft | `onboarding_first.edit/create/delete/upload_assets/manage_seasonal_content` (as per changes) |
| POST | `/admin/onboarding/first-installation/publish` | publish draft | `onboarding_first.publish` |
| DELETE | `/admin/onboarding/first-installation/draft` | discard draft | `onboarding_first.edit` |
| POST | `/admin/onboarding/first-installation/reset` | restore defaults | `onboarding_first.publish` |
| POST | `/media` | upload slide image | `onboarding_first.upload_assets` |

## 7. Backend implementation guide

Keep one published row + one draft row per kind. The `kind` column (`first_installation` | `internal_in_app`) must stay separate from the internal system's tables. Validate max slide count and URL/asset origin; compute the 'needed actions' server-side from the diff, exactly as `MockOnboardingRepository._neededActions` does.

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class OnboardingRepository {
  Future<Result<OnboardingConfig>> published();
  Future<Result<OnboardingDraft>> draft(AppUser actor);
  Future<Result<void>> saveDraft(AppUser actor, OnboardingConfig config);
  Future<Result<void>> publish(AppUser actor);
  Future<Result<void>> discardDraft(AppUser actor);
  Future<Result<void>> resetToDefault(AppUser actor);
}
```

`MockOnboardingRepository` seeds from the JSON above, stores draft/published in local storage, and enforces granular permissions through `AuthorizationService` (a failure dialog is shown when denied).

Local-storage keys used: `onboarding_draft_v1`, `onboarding_published_v1`.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).

## 10. Testing

`test/onboarding/onboarding_config_test.dart` (parsing, seasonal selection).
