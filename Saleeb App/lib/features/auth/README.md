# Auth — login, registration, session, password reset

> **Status (2026-12-24): remote API backed.** `RemoteAuthRepository` (`data/remote_auth_repository.dart`) and `RemoteStudentRegistrationRepository` (`data/remote_student_registration_repository.dart`) call the authenticated API: National ID + password login for every role, refresh rotation, recovery-code reset, personal QR (`features/user_qr`), legal consent and registration compliance fields. Sections below mentioning mock codes, local tokens or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

National ID + password authentication for the five roles (student, servant, assistant secretary, secretary, admin). Every login requires the 14-digit National ID; phone, email, username, and account codes are never accepted. Owns the `AppUser` entity used by every other feature, the `AuthBloc` (session state that drives GoRouter redirects) and the login / register / forgot-password screens.

**Implemented:** login, register (student, grade picker), session restore, logout, forgot-password with a mock reset code, per-user password overrides (🟡 mock).  
**Planned / not implemented:** real tokens (JWT + refresh), SMS/WhatsApp delivery of the reset code, rate limiting / lockout, device sessions (🧭 PROPOSED).

## 2. User flow

1. Splash → `AuthBloc` restores the session; no session → onboarding (first install only) → login.
2. Login: National ID + password → `LoginCubit` → `AuthRepository.logIn`. On success the router redirects by role (`student` → `/student/home`, staff → `/servant/home`, admin/secretary also reach `/dash`).
3. Register: full name, phone, password, grade → creates a student.
4. Forgot password: phone → `requestPasswordReset` returns a code (shown in the testing flavor only) → `resetPassword(phone, code, newPassword)`.
5. Logout clears the session and the permission/tour caches that depend on the user.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/auth/
  data/repositories/mock_auth_repository.dart
  domain/entities/app_user.dart
  domain/failures/auth_failures.dart
  domain/repositories/auth_repository.dart
  domain/usecases/auth_usecases.dart
  presentation/auth_failure_message.dart
  presentation/bloc/auth_bloc.dart
  presentation/cubit/forgot_password_cubit.dart
  presentation/cubit/login_cubit.dart
  presentation/cubit/register_cubit.dart
  presentation/pages/forgot_password_page.dart
  presentation/pages/login_page.dart
  presentation/pages/register_page.dart
```

## 4. Data models

* `AppUser` (`domain/entities/app_user.dart`): `id`, `role` (`UserRole`), `fullName`, `displayName`, `phone`, `familyId?`, `churchId?`, class/grade links, `active`.
* `GradeOption` (grade picker).
* Failures (`domain/failures/auth_failures.dart`) map to translation keys in `auth_failure_message.dart`.

## 5. JSON examples

Real seed record from `assets/mock/auth/users.json`:

```json
[
  {
    "id": "STU-0001",
    "role": "student",
    "phone": "01000000001",
    "password": "123456"
  }
]
```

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

Real seed record from `assets/mock/auth/servants.json`:

```json
[
  {
    "id": "SRV-0001",
    "fullName": "كيرلس ميخائيل",
    "displayName": "كيرلس",
    "phone": "01000000100",
    "churchId": "CH-001",
    "familyId": "FAM-001",
    "classIds": [
      "CLS-PREP2-A"
    ],
    "avatar": null
  }
]
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| POST | `/auth/login` | National ID + password → tokens + user | public |
| POST | `/auth/register` | create a student account | public |
| POST | `/auth/refresh` | rotate access token | refresh token |
| POST | `/auth/logout` | revoke refresh token | any user |
| GET | `/auth/me` | current user (= `refreshUser`) | any user |
| GET | `/grades` | grade options for registration | public |
| POST | `/auth/password-reset/request` | send a code to the phone | public, rate limited |
| POST | `/auth/password-reset/confirm` | phone + code + new password | public, rate limited |

## 7. Backend implementation guide

* Store the password with Argon2id/bcrypt; never return it. National ID is the sole login identifier; phone is contact data only.
* Issue short-lived access tokens + rotating refresh tokens; include `role`, `familyId`, `churchId` as claims, but re-read roles/grants from the database on each request so permission changes apply immediately (see permissions README).
* Reset codes: 6 digits, 10 min TTL, 5 attempts, stored hashed.
* Students may only be created by self-registration or by an admin; staff accounts are created by admin only (`/dash/users`).

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class AuthRepository {
  Future<Result<AppUser?>> restoreSession();
  Future<Result<AppUser>> logIn({
    required String phone,
    required String password,
  });
  Future<Result<AppUser>> register({
    required String fullName,
    required String phone,
    required String password,
    required String gradeId,
  });
  Future<Result<void>> logOut();
  Future<Result<List<GradeOption>>> getGrades();
  Future<Result<AppUser>> refreshUser(String userId);
  Future<Result<String?>> requestPasswordReset(String phone);
  Future<Result<void>> resetPassword({
    required String phone,
    required String code,
    required String newPassword,
  });
}
```

`MockAuthRepository` reads `assets/mock/auth/*.json`, accepts the demo password `123456` and keeps password changes in local storage (`password_overrides_v1`). In the production flavor demo accounts are hidden. Session persistence uses `core/storage`. This is **not** secure: it only reproduces the contract.

Local-storage keys used: `password_overrides_v1`.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).
4. Store tokens in secure storage; add a Dio interceptor that refreshes on 401 and logs out when refresh fails (`core/network`).

## 10. Testing

`test/features/auth_repository_test.dart`, `test/features/router_redirect_test.dart`, `test/core/validators_test.dart`. Manual: log in with each demo account from the root README.
