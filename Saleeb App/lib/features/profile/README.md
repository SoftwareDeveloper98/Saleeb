# Student profile

> **Status (2026-12-24): remote API backed.** `RemoteProfileRepository` (`data/remote_profile_repository.dart`) calls the authenticated API for student/servant profiles, avatar upload and profile edits; the server enforces protected fields and scope. Sections below mentioning mock seed files, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Student profile screen (points, level, attendance summary), editing of name/avatar, and 'remove photo'. Servant profile page lives here as well.

**Implemented:** view, edit, remove photo, servant profile.  
**Planned / not implemented:** avatar upload to storage (🧭).

## 2. User flow

Account tab → profile → Edit → save; Remove photo clears the avatar.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/profile/
  data/mock_profile_repository.dart
  domain/entities/student_profile.dart
  domain/repositories/profile_repository.dart
  domain/usecases/profile_usecases.dart
  presentation/cubit/profile_cubit.dart
  presentation/pages/edit_profile_page.dart
  presentation/pages/servant_profile_page.dart
  presentation/pages/student_profile_page.dart
```

## 4. Data models

`StudentProfile`, `ProfileUpdate` (`domain`).

## 5. JSON examples

Real seed record from `assets/mock/auth/students.json`:

```json
[
  {
    "id": "STU-0001",
    "fullName": "مينا ماجد صبحي",
    "displayName": "مينا",
    "phone": "01000000001",
    "gradeId": "GRD-PREP2",
    "classId": "CLS-PREP2-A",
    "familyId": "FAM-001",
    "churchId": "CH-001",
    "avatar": "assets/images/saleeb/avatar_mina.jpg",
    "birthDate": "2012-12-07",
    "confessionFather": null,
    "talents": [
      "موسيقى",
      "رسم",
      "رياضة"
    ],
    "guardian": {
      "name": "ماجد صبحي (الأب)",
      "phone": "01200000001",
      "relation": "أب"
    },
    "joinedAt": "2026-09-18"
  }
]
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/students/{id}/profile` | profile | self or in-scope staff |
| PATCH | `/students/{id}/profile` | name, avatar | self |
| DELETE | `/students/{id}/avatar` | remove photo | self |
| POST | `/media` | upload avatar | self |

## 7. Backend implementation guide

Validate image type/size, generate thumbnails, store URL only. Name changes may need staff review for minors (policy decision).

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class ProfileRepository {
  Future<Result<StudentProfile>> getProfile(String studentId);
  Future<Result<StudentProfile>> updateProfile(
    String studentId,
    ProfileUpdate update,
  );
}
```

`MockProfileRepository`.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).

## 10. Testing

Covered by auth/profile flows manually; no dedicated test.

> The student account tab and edit page now live in `features/my_account` (see its README). The old `StudentProfilePage` / `EditProfilePage` were removed.
