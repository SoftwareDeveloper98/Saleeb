# Competition / leaderboard

> **Status (2026-12-24): remote API backed.** `RemoteCompetitionRepository` (`data/remote_competition_repository.dart`) calls the authenticated gamification/competition endpoints (multi-group and cross-family competitions, global leaderboard, submissions, points). Sections below mentioning mock seed files, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Leaderboards by period with the student's own rank.

**Implemented:** leaderboard by `LeaderboardPeriod`.  
**Planned / not implemented:** team/family competitions (🧭).

## 2. User flow

Competition tab → choose period → list + own rank.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/competition/
  data/mock_competition_repository.dart
  domain/competition_domain.dart
  presentation/cubit/competition_cubit.dart
  presentation/pages/competition_page.dart
```

## 4. Data models

`Leaderboard`, `LeaderboardPeriod` (`competition_domain.dart`).

## 5. JSON examples

Real seed record from `assets/mock/gamification/points.json`:

```json
{
  "balances": {
    "STU-0001": 250,
    "STU-0002": 310,
    "STU-0003": 420,
    "STU-0004": 380,
    "STU-0005": 190,
    "STU-0006": 140,
    "STU-0007": 120,
    "STU-0008": 90,
    "STU-0009": 75,
    "STU-0010": 60
  },
  "transactions": {
    "STU-0001": [
      {
        "id": "TX-STU-0001-1",
        "title": "حضور اجتماع الأسرة",
        "amount": 10,
        "minutesAgo": 9000
      },
      {
        "id": "TX-STU-0001-2",
        "title": "المشاركة في المسابقة الأسبوعية",
        "amount": 20,
        "minutesAgo": 12000
      }
    ],
    "STU-0002": [
      {
        "id": "TX-STU-0002-1",
        "title": "حضور اجتماع الأسرة",
        "amount": 10,
        "minutesAgo": 9000
      },
      {
        "id": "TX-STU-0002-2",
        "title": "المشاركة في المسابقة الأسبوعية",
        "amount": 20,
        "minutesAgo": 12000
      }
    ],
    "STU-0003": [
      {
  …
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/leaderboard?period=` | ranking + caller rank | signed-in |

## 7. Backend implementation guide

Aggregate the points ledger per period; cache and refresh periodically.

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class CompetitionRepository {
  Future<Result<Leaderboard>> getLeaderboard({
    required String studentId,
    required LeaderboardPeriod period,
  });
}
```

`MockCompetitionRepository` sums mock points.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).

## 10. Testing

No dedicated test.
