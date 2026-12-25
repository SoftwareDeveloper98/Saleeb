# Engagement — events (student side), achievements, challenges, daily spin, offers, redemptions

> **Status (2026-12-24): remote API backed.** `RemoteEventsRepository` (`data/remote_events_repository.dart`) calls the authenticated API; legacy engagement members are served by `/api/v1/engagement/...` (backed by gamification, wheel and shop tables). Sections below mentioning mock seed files, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Student-facing gamification. Event **management** moved to `management/`; this feature still serves the student views (list, RSVP) and save/delete used by legacy callers (guarded by `events.*`).

**Implemented:** events list/RSVP (only published, non-archived events), achievements, challenges (join/complete), daily spin (once per day), offers, redemptions and coupon detail.  
**Planned / not implemented:** server-side challenge verification, richer offers (🧭).

## 2. User flow

Events → RSVP. Achievements/Challenges pages. Spin page (daily). Offers/Redemptions in the shop area.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/engagement/
  data/mock_engagement_repository.dart
  domain/engagement_domain.dart
  presentation/engagement_cubits.dart
  presentation/pages/events_pages.dart
  presentation/pages/gamification_pages.dart
  presentation/pages/shop_extra_pages.dart
```

## 4. Data models

`EventItem`, `Achievement`, `Challenge`, `SpinStatus`, `SpinResult`, `Offer`, `Redemption` (`engagement_domain.dart`).

## 5. JSON examples

Real seed record from `assets/mock/events/events.json`:

```json
[
  {
    "id": "EV-01",
    "type": "trip",
    "title": "رحلة الأسرة",
    "description": "رحلة يوم واحد للأسرة كلها. التفاصيل والمعاد قريباً.",
    "startsInDays": 14,
    "location": "كنيسة الأسرة",
    "capacity": 40,
    "attendeeIds": [],
    "allDay": false
  }
]
```

Real seed record from `assets/mock/gamification/achievements.json`:

```json
{
  "definitions": [
    {
      "id": "ACH-001",
      "title": "أول حضور",
      "description": "سجّلت حضورك لأول مرة",
      "icon": "calendar",
      "stafro": 10
    }
  ],
  "unlocked": {
    "STU-0001": [
      "ACH-001",
      "ACH-002",
      "ACH-004"
    ],
    "STU-0002": [
      "ACH-001",
      "ACH-002",
      "ACH-003"
    ],
    "STU-0003": [
      "ACH-001",
      "ACH-002",
      "ACH-005"
    ],
    "STU-0004": [
      "ACH-001"
    ]
  }
}
```

Real seed record from `assets/mock/gamification/challenges.json`:

```json
{
  "weekly": [
    {
      "studentId": "STU-0003",
      "points": 95
    }
  ],
  "monthly": [
    {
      "studentId": "STU-0003",
      "points": 292
    }
  ],
  "challenges": [
    {
      "id": "CH-01",
      "title": "تحدي الكتاب المقدس",
      "description": "اقرأ إصحاح كل يوم لمدة أسبوع",
      "rewardStafro": 50,
      "endsInDays": 4
    }
  ]
}
```

Real seed record from `assets/mock/gamification/daily_spin.json`:

```json
{
  "segments": [
    {
      "id": "S1",
      "points": 5
    }
  ]
}
```

Real seed record from `assets/mock/shop/offers.json`:

```json
[
  {
    "id": "OF-01",
    "rewardId": "RW-01",
    "discountPercent": 20,
    "endsInDays": 5,
    "title": "عرض الأسبوع"
  }
]
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/events` | published events | signed-in |
| POST | `/events/{id}/rsvp` | toggle RSVP | signed-in |
| GET | `/achievements`  `/challenges` | progress | signed-in |
| POST | `/challenges/{id}/join`  `/complete` | challenge state | signed-in |
| GET | `/spin/status`  POST `/spin` | daily spin | signed-in |
| GET | `/offers` | offers | signed-in |
| GET | `/me/redemptions[/{id}]` | history | signed-in |

## 7. Backend implementation guide

Daily spin must be decided server-side (random + once per day per user, in a transaction with the points credit).

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class EngagementRepository {
  Future<Result<List<EventItem>>> events();
  Future<Result<EventItem>> event(String id);
  Future<Result<EventItem>> toggleRsvp(String userId, String eventId);
  Future<Result<void>> saveEvent({
    required String actorId,
    String? id,
    required String title,
    required String description,
    required String location,
    required DateTime startsAt,
    required int capacity,
  });
  Future<Result<void>> deleteEvent(String actorId, String id);
  Future<Result<List<Achievement>>> achievements(String userId);
  Future<Result<List<Challenge>>> challenges(String userId);
  Future<Result<void>> joinChallenge(String userId, String challengeId);
  Future<Result<void>> completeChallenge(String userId, String challengeId);
  Future<Result<SpinStatus>> spinStatus(String userId);
  Future<Result<SpinResult>> spin(String userId);
  Future<Result<List<Offer>>> offers();
  Future<Result<Reward>> reward(String id);
  Future<Result<List<Redemption>>> redemptions(String userId);
  Future<Result<Redemption>> redemption(String id);
}
```

`MockEngagementRepository`; events read through `EventStore`.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).

## 10. Testing

No dedicated test; the spin odds engine for the admin wheel is tested in `test/lucky_wheel/`.
