# Internal in-app onboarding (`internal_in_app`)

> **Status (2026-12-24): remote API backed.** `RemoteTourRepository` (`data/remote_tour_repository.dart`) calls the authenticated API for guided tours, per-screen tips, replay and admin versioning. Sections below mentioning mock seed files, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Guided tours shown **after login** inside the app: welcome tours, 'new feature' tips and per-screen tips. Fully independent from first-installation onboarding (own models, repository, storage keys, display coordinator and admin page `/dash/tours`). Supports campaigns, slides, scheduling, priority, audience targeting (roles / families / users, OR-union), frequency rules, per-user and per-campaign tracking, skip/replay, preview, draft → publish, independent seasonal slide sets and a manual season override.

**Implemented:** everything above in 🟡 mock form; replay page `/shared/tours`; admin page with preview picker (season + language) and stats.  
**Planned / not implemented:** server-side tracking and analytics, push-driven tours, image upload to real storage (🧭).

## 2. User flow

1. After login (and on route changes) `TourCoordinator` asks `InternalOnboardingRepository.pending(user, route, seasonId)`.
2. The repository picks the highest-priority eligible campaign: enabled, inside its schedule window, targets the user, trigger matches (`afterLogin`, `featureOpen` + route, `newFeature`), frequency/revision not yet satisfied.
3. `TourDialog` shows slides (skip / back / next / done / optional action button). `markShown`, `markCompleted` or `markSkipped` are recorded per user and per campaign.
4. Users can replay tours that allow it from Settings → "Replay tours".
5. Admin: create/edit campaigns, preview, bump `revision` ("show again"), publish.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/internal_onboarding/
  data/mock_tour_repository.dart
  domain/tour_models.dart
  domain/tour_repository.dart
  presentation/tour_coordinator.dart
  presentation/tour_dialog.dart
  presentation/tour_replay_page.dart
```

## 4. Data models

* `TourCampaign`: `id`, names, `priority`, `trigger`, `featureRoute`, `frequency` (`once|interval|everyLogin`), `intervalDays`, `startsAt/endsAt`, `roles`, `groupIds`, `userIds` (inside the owning family; empty = every member; otherwise union), `canSkip`, `canReplay`, `revision`, `slides`, `seasonal` (map seasonId → `SeasonalSlides`).
* `TourSlide`: ar/en title and body, image, icon, animation, optional action route + labels.
* `TourConfig` (`kind: 'internal_in_app'`, campaigns, `seasonalEnabled`, `forcedSeasonId`), `TourProgress`, `TourStats`, `TourPlan`.

## 5. JSON examples

Real seed record from `assets/mock/internal_onboarding/internal_onboarding_config.json`:

```json
{
  "kind": "internal_in_app",
  "seasonalEnabled": true,
  "forcedSeasonId": null,
  "campaigns": [
    {
      "id": "welcome_tour",
      "nameAr": "جولة الترحيب",
      "nameEn": "Welcome tour",
      "enabled": true,
      "priority": 10,
      "trigger": "afterLogin",
      "frequency": "once",
      "intervalDays": 7,
      "roles": [],
      "groupIds": [],
      "userIds": [],
      "canSkip": true,
      "canReplay": true,
      "revision": 1,
      "slides": [
        {
          "id": "s1",
          "titleAr": "أهلاً بك في أسرتي",
          "titleEn": "Welcome to Osrety",
          "bodyAr": "هنا تجد اجتماعاتك وفعالياتك ونقاطك ومجتمع أسرتك في مكان واحد.",
          "bodyEn": "Your meetings, events, points and family community in one place.",
          "icon": "church",
          "animation": "fade"
        },
        {
          "id": "s2",
  …
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/tours/pending?route=&season=` | next eligible tour for the caller | any signed-in user |
| POST | `/tours/{id}/shown`  `/completed`  `/skipped` | record progress | any signed-in user |
| GET | `/tours/replayable` | tours the user may replay | any signed-in user |
| GET | `/admin/tours` | published + draft | `onboarding_internal.view` |
| PUT | `/admin/tours/draft` | save draft | `onboarding_internal.create/edit/delete/schedule/target_audience/manage_seasonal_content/upload_assets` |
| POST | `/admin/tours/publish` | publish | `onboarding_internal.publish` |
| GET | `/admin/tours/stats` | per-campaign counters | `onboarding_internal.view` |
| DELETE | `/admin/tours/draft`  ·  POST `/admin/tours/reset` | discard / reset | `onboarding_internal.edit` / `publish` |

## 7. Backend implementation guide

* Tables: `tour_campaigns` (+ JSON slides), `tour_progress(user_id, campaign_id, revision, shown_at, completed_at, skipped_at, count)`, `tour_stats` (or derive from progress).
* Evaluate eligibility on the server in `pending` so clients stay thin; the mock's rules (window → targeting → trigger/route → frequency/revision → priority) are the specification.
* Limits enforced by the mock and to keep: ≤ 30 campaigns, ≤ 12 slides per campaign, valid dates (`endsAt ≥ startsAt`), routes starting with `/`.

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class InternalOnboardingRepository {
  Future<Result<TourConfig>> published();
  // ---- admin (`onboarding_internal.*`)
  Future<Result<TourDraft>> draft(AppUser actor);
  Future<Result<void>> saveDraft(AppUser actor, TourConfig config);
  Future<Result<void>> publish(AppUser actor);
  Future<Result<void>> discardDraft(AppUser actor);
  Future<Result<void>> resetToDefault(AppUser actor);
  Future<Result<Map<String, TourStats>>> stats(AppUser actor);
  // ---- end users
  Future<Result<TourPlan?>> pending(AppUser user, {String? route, String? seasonId});
  Future<Result<void>> markShown(AppUser user, String campaignId);
  Future<Result<void>> markCompleted(AppUser user, String campaignId);
  Future<Result<void>> markSkipped(AppUser user, String campaignId);
  Future<Result<List<TourCampaign>>> replayable(AppUser user);
  Future<Result<TourPlan?>> planFor(AppUser user, String campaignId, {String? seasonId});
}
```

`MockTourRepository` (`data/mock_tour_repository.dart`) with keys listed below; seed `assets/mock/internal_onboarding/internal_onboarding_config.json` (campaigns `welcome_tour` with a `nativity_feast` seasonal variant, `wheel_new`, `events_tip`, `staff_tools`). `featureOpen` is detected from router-delegate path changes.

Local-storage keys used: `internal_onboarding_draft_v1`, `internal_onboarding_progress_v1`, `internal_onboarding_published_v1`, `internal_onboarding_stats_v1`.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).
4. Move per-user progress to the server so it follows the user across devices.

## 10. Testing

`test/internal_onboarding/tour_models_test.dart` (audience union, schedule window, seasonal selection, JSON round-trip, tolerant parsing, id generation) — passes in a pure-Dart harness; run `flutter test` for the real run.

> **Per family now.** Config, drafts, progress and stats are keyed by family; see `../family_content/FAMILY_CONTENT.md`. The storage keys above are the v1 (global) names; the live ones are `*_v2_<familyId>`.
