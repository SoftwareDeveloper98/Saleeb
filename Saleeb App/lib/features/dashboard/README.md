# Web admin dashboard (`/dash`)

> **Status (2026-12-24): remote API backed.** `RemoteDashboardRepository` (`data/remote_dashboard_repository.dart`) and `RemoteUserAdminRepository` (`data/remote_user_admin_repository.dart`) call the authenticated API; sidebar modules are still filtered by effective server-backed permissions. Sections below mentioning mock data, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Responsive back-office shell for Admin, Secretary and Assistant Secretary. The sidebar is built from `DashModules` and filtered by effective permissions; it rebuilds live when grants change. Pages for overview, users, families, events, shop, moderation, wheel, seasons, home, onboarding (first install), in-app tours, dialogs theme and permissions.

**Implemented:** shell + sidebar, overview stats, users CRUD, dialogs theme page, permissions page, tours page; embeds the shared management pages (events, store, moderation) so mobile and web use the same code, repositories and rules.  
**Planned / not implemented:** server-side search/paging for large user lists, export (🧭).

## 2. User flow

Staff sign in → `/dash` (route guard checks `Rbac` + `AuthorizationService`) → pick a module in the sidebar. Hidden modules are also blocked by the route guard.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/dashboard/
  data/mock_dashboard_repository.dart
  data/mock_user_admin_repository.dart
  domain/dashboard_domain.dart
  domain/user_admin.dart
  presentation/dash_modules.dart
  presentation/dashboard_shell.dart
  presentation/pages/dash_dialogs_page.dart
  presentation/pages/dash_home_page.dart
  presentation/pages/dash_onboarding_page.dart
  presentation/pages/dash_pages.dart
  presentation/pages/dash_permissions_page.dart
  presentation/pages/dash_tours_page.dart
  presentation/pages/dash_users_page.dart
  presentation/widgets/dash_widgets.dart
  presentation/widgets/hex_color_field.dart
```

## 4. Data models

`DashboardSummary`, `PersonRow` (`dashboard_domain.dart`); `ManagedUser`, `UserDraft`, `UserLookups` (`user_admin.dart`).

## 5. JSON examples

This feature has no JSON seed of its own; its data comes from other features (see section 8).

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/admin/dashboard/summary` | counters for the overview | `dashboard` access |
| GET | `/admin/staff` | staff list | admin/secretary |
| GET | `/admin/users` | list users (scoped) | `manageUsers` + scope |
| POST | `/admin/users` | create user | `manageUsers` |
| PUT | `/admin/users/{id}` | update user | `manageUsers` |
| POST | `/admin/users/{id}/active` | enable/disable | `manageUsers` |
| POST | `/admin/users/{id}/password` | reset password | `manageUsers` |
| DELETE | `/admin/users/{id}` | delete user | admin |

## 7. Backend implementation guide

Apply the scope (own family / church / all) from `AuthorizationService` rules to every query. Users that outrank the actor (e.g. a secretary editing an admin) must be rejected.

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class DashboardRepository {
  Future<Result<DashboardSummary>> summary(AppUser actor);
  Future<Result<List<PersonRow>>> staff(AppUser actor);
}

abstract interface class UserAdminRepository {
  Future<Result<List<ManagedUser>>> list(AppUser actor);
  Future<Result<UserLookups>> lookups();
  Future<Result<ManagedUser>> create(AppUser actor, UserDraft draft);
  Future<Result<ManagedUser>> update(AppUser actor, String id, UserDraft draft);
  Future<Result<void>> setActive(AppUser actor, String id, bool active);
  Future<Result<void>> resetPassword(AppUser actor, String id, String password);
  Future<Result<void>> delete(AppUser actor, String id);
}
```

`MockDashboardRepository`, `MockUserAdminRepository` over the mock database.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).

## 10. Testing

`test/dashboard/rbac_dashboard_test.dart`, `test/dialogs/dialog_theme_test.dart`.
