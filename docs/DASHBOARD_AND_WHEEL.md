# Web dashboard and Lucky Wheel

> **Status (2026-12-24): remote API backed.** `RemoteDashboardRepository`, `RemoteUserAdminRepository`, `RemoteWheelRepository` and `RemoteCompetitionRepository` call the authenticated API; wheel draws, eligibility, stock, limits and reporting run server-side. Sections below mentioning `MockWheelRepository`, in-memory mock data or **PROPOSED** endpoints are historical. See `API_INTEGRATION_STATUS.md`, `QA_TEST_PLAN.md` and workspace `docs/RELEASE_SCALE_PLAN.md`.

## Dashboard architecture

One reusable shell (`lib/features/dashboard/presentation/dashboard_shell.dart`) serves Admin, Secretary, Assistant Secretary and Servant. Students are denied by `RouteGuard` (`/dash*` needs `user.isStaff` and `Rbac.canAccessPath`) and are redirected to their home.

What differs per role:

- Navigation: `dashModulesFor(user)` filters `dash_modules.dart` by `Rbac.has(user, module.permission)`.
- Data: `DashboardRepository.summary(actor)` scopes every number with `Rbac.can(...)` (servant: own classes, assistant: own family, secretary: church, admin: all).
- Actions: quick-action menu and overview cards are built from the same permissions.

Navigation visibility is only a convenience. Access is enforced in `RouteGuard` and in the repositories (`Permission.manageWheel` etc.).

Layout: width >= 1100 expanded sidebar, 700-1100 icon rail, < 700 drawer. The sidebar can be collapsed on wide screens. "Open mobile view" opens the phone layout and stops the automatic landing redirect for that run.

Landing: staff on a screen >= 1000 px wide are sent to `/dash` once per run from `ServantShell`.

### Roles and permissions

`Roles & permissions` (admin only) edits the scope (none / own / classes / family / church / all) of every permission for Secretary, Assistant Secretary and Servant. Overrides are stored under `rbac_overrides_v1` and restored at startup. Admin always keeps everything and students never get staff permissions.

Custom roles: the admin can create roles with their own permission/scope table (based on Servant, Assistant Secretary or Secretary for routing). A user holds at most one custom role; `Rbac.scopeFor(user, permission)` checks it first. Admin and students can never hold one, and a role that is still assigned cannot be deleted. Roles and assignments persist through `RbacStore`.

User administration (`UserAdminRepository`): create, edit, deactivate/activate, reset password and delete for students and staff. Students need `manageStudents` in scope, staff need `manageUsers`. Guards: nobody changes, deactivates or deletes their own account, the last active admin cannot be removed, only an admin can create admins, and inactive accounts cannot sign in. The mock keeps accounts in memory (they reset when the app restarts); the production implementation calls the API, which must repeat every check.

Modules without a native dashboard page (events, shop, moderation, seasons) open the existing admin pages.

## Lucky Wheel

Domain (pure Dart, tested): `lib/features/lucky_wheel/domain/`.

- Probabilities are relative weights, not percentages. Chance = weight / sum of enabled weights. The editor shows both, validates, and offers "Make total 100".
- `WheelEngine.draw` picks the prize. The UI only animates to the segment returned (`WheelEngine.targetAngle`), so the animation cannot disagree with the result.
- Disabled, zero-weight, sold-out and expired prizes cannot be drawn. If nothing can be won the first "try again" prize is used; with none the spin fails with a clear message.
- Eligibility (`WheelEngine.eligibility`) returns a reason key for every refusal (disabled, not started, ended, user/grade/family list, minimum points, no prizes, total/day/week limits, cooldown).
- Publishing is refused while the probabilities are invalid.

Seasonal look resolution (`resolveSkin`): admin override season, then the wheel's skin for the active season, then colours derived from the season theme, then the wheel's default style. Theme, wheel look and prizes are independent.

### Moving to a backend

`MockWheelRepository` runs on the device. In production `WheelRepository.spin` must be a server operation: eligibility check, prize selection, inventory decrement and recording in one transaction, with the client key as idempotency key. The client must never choose prizes of real value.

## Tests

- `test/lucky_wheel/wheel_engine_test.dart`
- `test/dashboard/rbac_dashboard_test.dart`
