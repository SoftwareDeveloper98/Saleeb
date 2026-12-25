# Attendance — QR check-in, sessions, history

> **Status (2026-12-24): remote API backed.** `RemoteAttendanceRepository` (`data/remote_attendance_repository.dart`) calls the authenticated API (sessions, signed short-lived QR, scan, manual marking, policy, summary, history, reopen). Sections below mentioning mock seed files, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Students show a QR code; servants open a session, scan codes or mark attendance manually. Students see their attendance history; servants see assigned students and session details.

**Implemented:** student QR, sessions list/detail, open/close session, scan by QR, manual mark (present/late/excused/absent), assigned students with search, student history.  
**Planned / not implemented:** signed short-lived QR tokens, offline queue for scans, absence follow-up automation (🧭).

## 2. User flow

1. Student → `/student/qr` shows the QR (`saleeb://attendance?v=1&sid=<studentId>&iat=<epoch>&n=<nonce>`).
2. Servant → Attendance → session → Scan → `recordByQr` → `/servant/scan-result` shows success or the failure reason (expired code, wrong class, already recorded, session closed).
3. Manual marking from the session detail list.
4. Student → Attendance history; missed sessions are summarised in `missed/`.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/attendance/
  data/mock_attendance_repository.dart
  domain/entities/attendance_entities.dart
  domain/entities/qr_payload.dart
  domain/entities/scan_outcome.dart
  domain/failures/attendance_failures.dart
  domain/repositories/attendance_repository.dart
  domain/usecases/attendance_usecases.dart
  presentation/attendance_ui.dart
  presentation/cubit/assigned_students_cubit.dart
  presentation/cubit/scanner_cubit.dart
  presentation/cubit/session_detail_cubit.dart
  presentation/cubit/sessions_cubit.dart
  presentation/cubit/student_history_cubit.dart
  presentation/cubit/student_qr_cubit.dart
  presentation/pages/attendance_history_page.dart
  presentation/pages/scan_result_page.dart
  presentation/pages/scanner_page.dart
  presentation/pages/servant_students_page.dart
  presentation/pages/session_detail_page.dart
  presentation/pages/sessions_page.dart
  presentation/pages/student_qr_page.dart
  presentation/widgets/session_card.dart
```

## 4. Data models

`AttendanceSession`, `SessionDetails`, `AttendanceRecord`, `AttendanceStatus`, `SessionStatus`, `StudentQrCode`, `StudentAttendanceEntry`, `AttendanceStudent`, `ScanSuccess` (`domain/entities`), `QrPayload` (encode/parse), failures in `domain/failures`.

## 5. JSON examples

Real seed record from `assets/mock/attendance/attendance_sessions.json`:

```json
[
  {
    "id": "SES-0003",
    "classId": "CLS-PREP2-A",
    "title": "اجتماع أسرتي",
    "scheduledAt": "2026-12-11T18:00:00",
    "status": "scheduled",
    "openedAt": null
  }
]
```

Real seed record from `assets/mock/attendance/attendance_records.json`:

```json
[
  {
    "id": "REC-0001",
    "sessionId": "SES-0001",
    "studentId": "STU-0001",
    "status": "present",
    "recordedAt": "2026-11-27T18:10:00",
    "method": "qr",
    "recordedBy": "SRV-0001"
  }
]
```

Real seed record from `assets/mock/attendance/student_qr_codes.json`:

```json
[
  {
    "studentId": "STU-0001",
    "qrId": "QR-STU-0001",
    "active": true
  }
]
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/students/{id}/qr` | issue a signed, short-lived QR token | the student themself |
| GET | `/students/{id}/attendance` | history | self or in-scope servant |
| GET | `/servants/{id}/sessions` | sessions | servant (own classes) |
| GET | `/sessions/{id}` | details + roster | servant of the class |
| POST | `/sessions/{id}/open`  `/close` | toggle | servant of the class |
| POST | `/sessions/{id}/scan` | body `{ token }` | servant of the class |
| PUT | `/sessions/{id}/attendance/{studentId}` | manual status | servant of the class |
| GET | `/servants/{id}/students?q=` | assigned students | servant |

## 7. Backend implementation guide

Sign the QR token (HMAC/JWT with `sub`, `iat`, `nonce`, ~60 s TTL) and verify signature, TTL, nonce reuse, session open state and the servant's class on scan. Record `(session, student)` uniquely so a repeat scan returns 'already recorded'.

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class AttendanceRepository {
  // Student side
  Future<Result<StudentQrCode>> getStudentQr(String studentId);
  Future<Result<List<StudentAttendanceEntry>>> getStudentHistory(
    String studentId,
  );
  // Servant side
  Future<Result<List<AttendanceSession>>> getSessions(String servantId);
  Future<Result<SessionDetails>> getSessionDetails({
    required String sessionId,
    required String servantId,
  });
  Future<Result<AttendanceSession>> setSessionOpen({
    required String sessionId,
    required String servantId,
    required bool open,
  });
  Future<Result<ScanSuccess>> recordByQr({
    required String sessionId,
    required String servantId,
    required QrPayload payload,
  });
  Future<Result<AttendanceRecord>> markManually({
    required String sessionId,
    required String servantId,
    required String studentId,
    required AttendanceStatus status,
  });
  Future<Result<List<AttendanceStudent>>> getAssignedStudents({
    required String servantId,
    String query = '',
  });
}
```

`MockAttendanceRepository` over `assets/mock/attendance/*.json`; QR payload is unsigned (documented in `qr_payload.dart`).

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).
4. Replace `QrPayload.parse` validation with token verification on the server; the app should only decode for display.

## 10. Testing

`test/features/attendance_repository_test.dart`, `test/core/qr_payload_test.dart`.
