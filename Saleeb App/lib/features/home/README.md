# Home (student and servant)

> **Status (2026-12-24): remote API backed.** `RemoteHomeRepository` (`data/remote_home_repository.dart`) calls the authenticated API for the resolved student/servant home; layout configuration is served by `RemoteHomeConfigRepository`. Identical concurrent reads are coalesced per session. Sections below mentioning mock seed files, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Landing pages for students (points, streak, next session, shortcuts, configurable sections) and servants (today's sessions, quick actions). Composes data from attendance, rewards, notifications and the admin-configured layout in `home_config/`.

**Implemented:** student home aggregate, servant home, section rendering driven by `HomeConfig`.  
**Planned / not implemented:** server-side aggregation endpoint (🧭).

## 2. User flow

Login → role shell → home. Student home loads `GetStudentHome`; sections are ordered/hidden by the published home config. Tapping a card deep-links to the feature.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/home/
  data/mock_home_repository.dart
  domain/entities/student_home.dart
  domain/repositories/home_repository.dart
  domain/usecases/get_student_home.dart
  presentation/cubit/servant_home_cubit.dart
  presentation/cubit/student_home_cubit.dart
  presentation/pages/servant_home_page.dart
  presentation/pages/student_home_page.dart
```

## 4. Data models

`StudentHomeData` (`domain/entities/student_home.dart`): profile summary, balance, next session, recent items.

## 5. JSON examples

Real seed record from `assets/mock/community/feed_posts.json`:

```json
[
  {
    "id": "FP-01",
    "authorId": "SRV-0001",
    "text": "اجتماع الجمعة الجاية الساعة ٦ مساءً. متنسوش تجيبوا الإنجيل 🙏",
    "minutesAgo": 35,
    "media": [
      "assets/images/saleeb/card_weekly_lesson.jpg"
    ],
    "reactions": {
      "like": 12,
      "love": 8,
      "pray": 5,
      "clap": 3
    },
    "pinned": true,
    "classId": null
  }
]
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/home/student` | aggregated student home | student |
| GET | `/home/servant` | servant summary (sessions today, assigned students) | servant+ |

## 7. Backend implementation guide

Build the aggregate from existing tables with one query set; cache for a short time. Do not duplicate logic from attendance/rewards, reuse their services.

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class HomeRepository {
  Future<Result<StudentHomeData>> getStudentHome(String studentId);
}
```

`MockHomeRepository` combines mock attendance, points and feed data.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).

## 10. Testing

Covered via the repository tests of the features it aggregates; no dedicated test yet.
