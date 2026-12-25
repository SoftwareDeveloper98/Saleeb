# Missed sessions

> **Status (2026-12-24): remote API backed, no repository of its own.** This screen reads attendance history through `AttendanceRepository` / `RemoteAttendanceRepository` (`lib/features/attendance/data/remote_attendance_repository.dart`); there is no mock layer. Sections below mentioning mock seed files, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Student screen listing sessions the student missed so servants/students can follow up. Reads attendance history only.

**Implemented:** list screen.  
**Planned / not implemented:** catch-up content, follow-up requests (🧭).

## 2. User flow

Student → account/home shortcut → `/student/missed` → list of absences.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/missed/
  presentation/pages/missed_page.dart
```

## 4. Data models

Uses `StudentAttendanceEntry` from `attendance/`.

## 5. JSON examples

This feature has no JSON seed of its own; its data comes from other features (see section 8).

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/students/{id}/attendance?status=absent` | absences (filter on the attendance endpoint) | self |

## 7. Backend implementation guide

Reuse the attendance history query with a status filter.

## 8. Current mock implementation

Derived from `MockAttendanceRepository`.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).

## 10. Testing

No dedicated test.
