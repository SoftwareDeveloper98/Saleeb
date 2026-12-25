# Home page configuration (admin-managed layout)

> **Status (2026-12-24): remote API backed.** `RemoteHomeConfigRepository` (`data/remote_home_config_repository.dart`) calls the authenticated API (draft, publish, history, restore). Sections below mentioning mock seed files, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Admin-editable ordering, visibility and content of the home sections (hero, quick links, featured post/event/offer, etc.) with a draft → publish workflow. Rendered by `HomeSectionsView`.

**Implemented:** sections, featured references (post/event/offer) with resolve, presets, draft/publish/reset, granular permissions `home_page.view/edit/publish`.  
**Planned / not implemented:** scheduling, per-role layouts (🧭).

## 2. User flow

Admin opens `/dash/home` → edits sections in a draft → preview → publish. Students/servants always read the **published** config.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/home_config/
  data/mock_home_config_repository.dart
  domain/home_config.dart
  domain/home_config_repository.dart
  domain/home_routes.dart
  presentation/home_config_cubit.dart
  presentation/home_presets.dart
  presentation/home_sections_view.dart
```

## 4. Data models

`HomeConfig`, `HomeDraft`, `FeaturedSource`, `HomeResolved`, `HomeRefOption` (`domain/home_config.dart`); allowed routes in `home_routes.dart`; presets in `presentation/home_presets.dart`.

## 5. JSON examples

Real seed record from `assets/mock/home/home_config.json`:

```json
{
  "sections": [
    {
      "id": "verse",
      "type": "verse",
      "enabled": true,
      "titleAr": "آية اليوم",
      "titleEn": "Verse of the day",
      "image": "assets/images/saleeb/hero_home.jpg"
    }
  ]
}
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/home/config` | published layout | public to signed-in |
| GET | `/admin/home/config/draft` | draft | `home_page.view` |
| PUT | `/admin/home/config/draft` | save draft | `home_page.edit` |
| POST | `/admin/home/config/publish` | publish | `home_page.publish` |
| DELETE | `/admin/home/config/draft` | discard | `home_page.edit` |
| POST | `/admin/home/config/reset` | reset to default | `home_page.publish` |
| GET | `/admin/home/options?source=` | reference options for featured pickers | `home_page.edit` |

## 7. Backend implementation guide

One published JSON document + one draft per tenant. Validate every route against the allow-list in `home_routes.dart` and every referenced id against its table.

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class HomeConfigRepository {
  Future<Result<HomeConfig>> published();
  Future<Result<HomeDraft>> draft(AppUser actor);
  Future<Result<void>> saveDraft(AppUser actor, HomeConfig config);
  Future<Result<void>> publish(AppUser actor);
  Future<Result<void>> discardDraft(AppUser actor);
  Future<Result<void>> resetToDefault(AppUser actor);
  Future<Result<List<HomeRefOption>>> options(AppUser actor, FeaturedSource source);
  Future<Result<HomeResolved?>> resolve(FeaturedSource source, String refId);
}
```

`MockHomeConfigRepository` (granular checks via `_can(actor, action)`).

Local-storage keys used: `home_config_draft_v1`, `home_config_published_v1`.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).

## 10. Testing

`test/home_config/home_config_test.dart`.

> **Per family now.** Config, drafts, progress and stats are keyed by family; see `../family_content/FAMILY_CONTENT.md`. The storage keys above are the v1 (global) names; the live ones are `*_v2_<familyId>`.

> **Dynamic home page.** Multi-banner carousel, Shop offers section, module sections, granular `home_page.*` permissions, history/restore: see [HOME_PAGE_MANAGEMENT.md](HOME_PAGE_MANAGEMENT.md).
