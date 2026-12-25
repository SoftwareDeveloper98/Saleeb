# Lucky wheel (admin-configurable spin wheel)

> **Status (2026-12-24): remote API backed.** `RemoteWheelRepository` (`data/remote_wheel_repository.dart`) calls the authenticated API for wheels, spins, history, prizes, stock and settings; the server enforces eligibility, stock, daily limits and family scope. Sections below mentioning mock JSON, local storage, `MockWheelRepository` or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Family model (current):** every wheel now belongs to one family and the daily limits, reset policy and points spins are per family. See [LUCKY_WHEEL_FAMILY.md](LUCKY_WHEEL_FAMILY.md); where this file differs (global wheels, `/dash/wheel/edit`, per-wheel spin limits) the family document wins.


> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Seasonal, admin-managed wheels with weighted prizes, per-user spin limits, appearance settings and a spin history. The odds engine is pure Dart (`wheel_engine.dart`). See also `docs/DASHBOARD_AND_WHEEL.md`.

**Implemented:** wheel CRUD with draft diff-based permission checks, prizes and probabilities, appearance, publish/archive, spins with collect, history, analytics view.  
**Planned / not implemented:** server-side RNG with audit proof, prize fulfilment (🧭).

## 2. User flow

Student → Spin → wheel → result → Collect. Admin → `/dash/wheel` → prizes/probabilities/appearance/history.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/lucky_wheel/
  data/mock_wheel_repository.dart
  domain/wheel_engine.dart
  domain/wheel_models.dart
  domain/wheel_repository.dart
  presentation/admin/wheel_admin_pages.dart
  presentation/lucky_wheel_page.dart
  presentation/wheel_cubit.dart
  presentation/wheel_icons.dart
  presentation/wheel_skin.dart
  presentation/wheel_view.dart
```

## 4. Data models

`LuckyWheel`, `WheelSettings`, `WheelStatus`, `SpinOutcome`, `WheelSpin`, `SpinFilter` (`wheel_models.dart`), engine in `wheel_engine.dart`.

## 5. JSON examples

Real seed record from `assets/mock/wheel/wheels.json`:

```json
[
  {
    "id": "WHL-WEEKLY",
    "nameAr": "عجلة الحظ الأسبوعية",
    "nameEn": "Weekly Lucky Wheel",
    "descriptionAr": "لفّة كل يوم وجايزة مفاجأة!",
    "descriptionEn": "One spin a day and a surprise prize!",
    "enabled": true,
    "published": true,
    "archived": false,
    "start": null,
    "end": null,
    "rules": {
      "spinsPerStudent": null,
      "spinsPerDay": 1,
      "spinsPerWeek": 5,
      "cooldownHours": 0,
      "minPoints": 0,
      "gradeIds": [],
      "familyIds": [],
      "userIds": []
    },
    "style": {
      "template": "classic",
      "segmentColors": [
        "#7A1650",
        "#C9A227",
        "#B5476F",
        "#E7C873",
        "#5C0F3D"
      ],
      "borderColor": "#C9A227",
      "centerColor": "#7A1650",
      "pointerColor": "#7A1650",
      "backgroundColor": "#FFF6EC",
      "textColor": "#FFFFFF",
      "fontScale": 1.0,
  …
```

Real seed record from `assets/mock/wheel/spins.json`:

```json
[
  {
    "id": "SP-005",
    "wheelId": "WHL-WEEKLY",
    "userId": "STU-0007",
    "prizeId": "P-AGAIN",
    "prizeNameAr": "حاول مرة أخرى",
    "prizeNameEn": "Try again",
    "category": "none",
    "value": 0,
    "at": "2026-11-21T23:19:00",
    "gradeId": "GRD-PREP2",
    "familyId": "FAM-001",
    "collected": false,
    "key": null
  }
]
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/wheels/live` | active wheels | signed-in |
| GET | `/wheels/{id}/status` | remaining spins | signed-in |
| POST | `/wheels/{id}/spin` | spin (idempotency key) | signed-in |
| POST | `/spins/{id}/collect` | collect prize | owner |
| GET | `/admin/wheels` | all wheels | `lucky_wheel.view` |
| POST/PUT | `/admin/wheels[/{id}]` | create/edit | `lucky_wheel.create/edit_prizes/edit_probabilities/edit_appearance` |
| POST | `/admin/wheels/{id}/archive` | publish/archive | `lucky_wheel.publish` |
| DELETE | `/admin/wheels/{id}` | delete | `lucky_wheel.delete` |
| GET | `/admin/wheels/spins` | history | `lucky_wheel.view_analytics` |
| GET/PUT | `/admin/wheel/settings` | global settings | `lucky_wheel.edit_appearance` |

## 7. Backend implementation guide

Draw on the server with a CSPRNG using the same weight rules as `wheel_engine.dart`; the `key` argument is the client idempotency key. Credit points inside the same transaction.

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class WheelRepository {
  Future<Result<WheelSettings>> settings();
  Future<Result<void>> saveSettings(AppUser actor, WheelSettings settings);
  Future<Result<List<LuckyWheel>>> allWheels(AppUser actor);
  Future<Result<List<LuckyWheel>>> liveWheels();
  Future<Result<WheelStatus>> status(AppUser user, String wheelId);
  Future<Result<SpinOutcome>> spin(AppUser user, String wheelId, String key);
  Future<Result<void>> collect(AppUser user, String spinId);
  Future<Result<void>> saveWheel(AppUser actor, LuckyWheel wheel);
  Future<Result<void>> archiveWheel(AppUser actor, String id, {bool archived = true});
  Future<Result<void>> deleteWheel(AppUser actor, String id);
  Future<Result<List<WheelSpin>>> history(AppUser actor, SpinFilter filter);
}
```

`MockWheelRepository`; edits and spins persisted (`wheel_edits_v1`, `wheel_spins_v1`, `wheel_collected_v1`, `wheel_settings_v1`).

Local-storage keys used: `wheel_collected_v1`, `wheel_edits_v1`, `wheel_settings_v1`, `wheel_spins_v1`.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).

## 10. Testing

`test/lucky_wheel/wheel_engine_test.dart`.
