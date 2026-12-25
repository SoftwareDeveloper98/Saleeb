# Staff tools (mobile)

> **Status (2026-12-24): remote API backed.** `RemoteStaffRepository` (`data/remote_staff_repository.dart`) calls the authenticated API for assigned students, points, families/classes and management tools; the server enforces role, permission and scope checks. Sections below mentioning mock seed files, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Hub for servants and secretaries: students list/detail, award points, families and classes, plus **management tools generated from effective permissions** (events, store, reports, wheel, seasons, onboarding, home, families, announcements).

**Implemented:** tools hub that updates live (`ListenableBuilder` on `AuthorizationService`), students, award points, families, classes.  
**Planned / not implemented:** bulk point awards (🧭).

## 2. User flow

Servant/secretary → Tools → fixed items + permission-driven tools (each opens its `mobileRoute`).

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/staff/
  data/mock_staff_repository.dart
  domain/staff_domain.dart
  presentation/pages/staff_pages.dart
  presentation/staff_cubits.dart
```

## 4. Data models

`StudentRow`, `StudentDetail`, `GroupRow`, `GroupDetail` (`staff_domain.dart`).

## 5. JSON examples

This feature has no JSON seed of its own; its data comes from other features (see section 8).

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/staff/students`  `/staff/students/{id}` | scoped students | servant+ (scope) |
| POST | `/staff/students/{id}/points` | award points (amount, reason) | `awardPoints` + scope |
| GET | `/staff/families`  `/staff/classes` | groups | servant+ |

## 7. Backend implementation guide

Apply the scope rules (own classes / family / church / all) in every query; cap the amount per award and write the ledger row with `actorId`.

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class StaffRepository {
  Future<Result<List<StudentRow>>> students(String actorId);
  Future<Result<StudentDetail>> student(String actorId, String studentId);
  Future<Result<void>> awardPoints({
    required String actorId,
    required String studentId,
    required int amount,
    required String reason,
  });
  Future<Result<List<GroupRow>>> families(String actorId);
  Future<Result<GroupDetail>> family(String actorId, String id);
  Future<Result<List<GroupRow>>> classes(String actorId);
  Future<Result<GroupDetail>> classDetail(String actorId, String id);
}
```

`MockStaffRepository`; tool list from `ManagementNavigationBuilder`.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).

## 10. Testing

Navigation generation covered in `test/permissions/authorization_test.dart`.
