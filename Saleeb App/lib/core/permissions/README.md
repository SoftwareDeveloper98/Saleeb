# Dynamic role-based permissions

> **Status (2026-12-24): remote API backed for the enforced permission model.** `RemotePermissionRepository` (`lib/core/permissions/remote_permission_repository.dart`) and `RemotePermissionDirectory` (`remote_permission_directory.dart`) load the catalog, delegations and workspace from the API; the server enforces role defaults, custom roles, delegations and scope. Sections below describing an on-device mock phase or **PROPOSED** backend are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> Legend — ✅ implemented (mock/device) · 🧭 PROPOSED backend contract. The rules below run **on the device** in the mock phase and are **not security**; the future API must re-evaluate every request with the same rules.

## 1. Overview

Two layers cooperate:

1. **`Rbac`** (`lib/core/auth/rbac.dart`) — the original coarse matrix `role → Permission → Scope` (e.g. `manageEvents`), the route guard (`_guardedPrefixes`), custom roles and admin overrides (`rbac_overrides_v1`).
2. **`AuthorizationService`** (`lib/core/permissions/`) — granular **module actions** (`events.create`, `store.manage_orders`, …) that the Admin can grant or deny **per role** or **per user**, optionally limited to chosen families. It plugs into `Rbac` through two hooks (`Rbac.grantResolver`, `Rbac.extraFamilies`), so the existing route guard and `Rbac.can/has` calls pick up grants automatically.

Guarantees: the **Admin always has everything** and cannot be reduced; **Students never get management** access; a change made on `/dash/permissions` applies live (sidebar, mobile Tools hub, router redirects, open pages).

## 2. Naming

`<module>.<action>` — e.g. `lucky_wheel.edit_probabilities`. Every module has `view` as its first action; **granting any action implies `view`**. UI labels come from translation keys `perm.m.<module>` and `perm.a.<module>.<action>`.

## 3. Catalog (`management_catalog.dart`)

| Module | Gate `Permission` (coarse) | Actions | Web route | Mobile route |
|---|---|---|---|---|
| `events` | `manageEvents` | view, create, edit, delete, publish, manage_registrations, track_attendance, announce | `/dash/events` | `/staff/events` |
| `store` | `manageShop` | view, create, edit, delete, manage_categories, manage_inventory, manage_orders, view_transactions | `/dash/shop` | `/staff/shop` |
| `reports` | `moderateContent` | view, review, remove_content, warn_user, add_notes, view_history | `/dash/moderation` | `/staff/moderation` |
| `lucky_wheel` | `manageWheel` | view, create, delete, edit_prizes, edit_probabilities, edit_appearance, publish, view_analytics | `/dash/wheel` | `/dash/wheel` |
| `seasonal_theme` | `manageSeasons` | view, edit_themes, edit_content, activate, manage_calendar | `/dash/seasons` | `/staff/seasons` |
| `onboarding_first` | `manageOnboarding` | view, create, edit, delete, upload_assets, manage_seasonal_content, publish | `/dash/onboarding` | `/dash/onboarding` |
| `onboarding_internal` | `manageInternalOnboarding` | view, create, edit, delete, upload_assets, schedule, target_audience, manage_seasonal_content, publish | `/dash/tours` | `/dash/tours` |
| `home_page` | `manageHomePage` | view, edit, publish | `/dash/home` | `/dash/home` |
| `families` | `manageFamilyMembers` (+ `manageFamilies` ↔ `edit`) | view, create, edit, delete, manage_members | `/dash/families` | `/staff/families` |
| `announcements` | `announce` | view, create, delete | `/dash/notifications` | `/dash/notifications` |

Where the "mobile route" is a `/dash/...` path, the same responsive page is used on phones.

## 4. Shipped defaults (before any grant)

From `Rbac._matrix` (aligned with the family hierarchy): **Admin** → all permissions, scope `all`. **Secretary** → scope `family` (own family) for events, moderation, announcements, classes, students, attendance, points, family members and the new `manageOrg`; app-level config stays `church` (home page, both onboardings, shop); **no** `manageFamilies` (admin only), wheel, seasons, roles, users, app settings. **Assistant secretary** → scope `classes` (the groups they assist) for students, attendance, points, moderation and `manageOrg` (assign servants/students); no events/shop/families/home/onboarding. **Servant** → scope `classes` but only their *assigned students* (`studentInScope`). **Student** → `createPost` (self) only. New module `org` (`/dash/org`, `/staff/org`): see `lib/features/org/README.md`. New modules `accounts` (`manageAccounts`) and `password_resets` (`manageResets`): same scopes (secretary family; assistant/servant classes), actions listed in `ManagementCatalog`; creation additionally bound by the hard matrix in `AccountPolicy`, see `lib/features/accounts/README.md`.

A role that already holds a module's gate permission may perform **every** action of that module (as before this feature) until a deny is configured.

## 5. Precedence (first level with an opinion wins)

1. **Admin** — always allowed.
2. **Student** — never allowed (management).
3. **Module `view` deny** — an explicit `deny` on `view` (user, then role) closes the whole module.
4. **User grant** for the action (`allow` / `deny`).
5. **Role grant** — custom role key (`custom:<id>`) first, then the built-in role (`UserRole.id`).
6. **Shipped default** (`Rbac.baseScopeFor`).

So: *user deny > user allow > role deny > role allow > default*, with the `view` gate overriding the actions beneath it.

**Scope:** user grant's scope, else the role grant's, else the base scope, else `church` for a role that was *given* access. A grant scope can only **narrow** the base scope. `family` = the user's own family **plus** `familyIds` listed in the grant. Repositories pass `familyId` when the target belongs to a family so family-limited users cannot touch other families.

## 6. Data model

```json
{
  "version": 1,
  "roles": {
    "secretary": {
      "lucky_wheel": { "actions": { "view": "allow", "edit_prizes": "allow" } }
    },
    "assistant_secretary": {
      "seasonal_theme": { "actions": { "view": "allow", "edit_themes": "allow" } }
    }
  },
  "users": {
    "SRV-0100": {
      "events": {
        "actions": { "view": "allow", "create": "allow", "edit": "allow" },
        "scope": "family",
        "familyIds": ["FAM-002"]
      }
    }
  },
  "audit": [
    { "at": "2026-12-12T13:00:00.000Z", "actorId": "ADM-0001", "target": "role:secretary", "module": "lucky_wheel", "summary": "…" }
  ]
}
```

Dart: `ModuleGrant{actions, scope, familyIds}`, `GrantEffect{allow,deny}`, `AuditEntry`, `PermissionGrants{roles,users,audit}` in `permission_grants.dart`. Keys: role = `UserRole.id` or `custom:<id>`; user = user id. Persisted locally under `permission_grants_v1` by `MockPermissionRepository`. The audit log keeps the latest 200 entries.

### Proposed database tables 🧭

```
permission_grants(id, subject_type ENUM('role','user'), subject_key, module, action, effect ENUM('allow','deny'),
                  scope ENUM('self','classes','family','church','all') NULL, created_by, created_at,
                  UNIQUE(subject_type, subject_key, module, action))
permission_grant_families(grant_id, family_id)           -- the optional extra families
permission_audit(id, at, actor_id, target, module, summary)
custom_roles(id, name_ar, name_en, base_role)
```

## 7. Code API (✅)

| Piece | Purpose |
|---|---|
| `AuthorizationService.can(user, module, action, {familyId})` | the decision; `canView`, `actionsOf`, `effectOf`, `moduleScope` |
| `AuthorizationService.deny(user, module, action, {familyId})` | returns `Failure?` for repositories (`UnauthorizedFailure`) |
| `PermissionManager` | **admin-only** writes: `setRoleGrant`, `setUserGrant`, `resetAll`; sanitises (allow ⇒ view; admin/student not grantable), writes the audit log, reloads the service, which notifies listeners |
| `ManagementNavigationBuilder.build(user)` | the list of management tools a user may see (drives the mobile Tools hub; the web sidebar uses `DashModules` filtered by `Rbac`) |
| `AuthorizationService` as `Listenable` | `GoRouter.refreshListenable`, `DashboardShell` and `StaffToolsPage` rebuild live |

Enforcement points: (1) **routes** — `Rbac.canOpen` / `_guardedPrefixes` (includes `/dash/permissions` → `manageRoles`, `/dash/tours` → `manageInternalOnboarding`); (2) **UI** — buttons hidden per action; (3) **repositories** — every mutating method calls `AuthorizationService.deny` (events, store, reports, wheel, seasons, home, both onboardings). Example:

```dart
final f = AuthorizationService.instance.deny(actor, 'events', 'delete', familyId: event.familyId);
if (f != null) return Err(f);
```

## 8. Admin UI

`/dash/permissions` (`DashPermissionsPage`, requires `manageRoles`): choose **role** or **user** → for each module: *Full / Deny all / Clear*, a tri-state per action (inherit / allow / deny), a scope selector (inherit / family / church / all) with family chips, effective-permission pills (user mode), audit dialog, reset all. Changes autosave.

## 9. Scenarios (covered by `test/permissions/authorization_test.dart`)

* Admin gives the **Secretary** `lucky_wheel.view + edit_prizes` → the wheel tool appears in her Tools hub and sidebar immediately; `edit_probabilities` stays denied. Clearing the grant removes it again.
* Admin gives the **Assistant secretary** `seasonal_theme.edit_themes`.
* A **Servant** gets `events.view/create/edit` with scope `family` → allowed for their family, denied for other families and for `delete`.
* A user-level `deny` beats a role-level `allow`; a `view` deny hides the whole module and its route.

## 10. Proposed backend API 🧭

| Method | Path | Purpose | Auth |
|---|---|---|---|
| GET | `/api/v1/me/permissions` | effective permissions of the caller: `{ modules: { events: { actions: [...], scope, familyIds } } }` | any signed-in user |
| GET | `/api/v1/admin/permissions` | all grants (roles + users) | `manageRoles` |
| PUT | `/api/v1/admin/permissions/roles/{roleKey}/{module}` | set/clear a role grant | admin |
| PUT | `/api/v1/admin/permissions/users/{userId}/{module}` | set/clear a user grant | admin |
| POST | `/api/v1/admin/permissions/reset` | clear all grants | admin |
| GET | `/api/v1/admin/permissions/audit` | audit log | admin |

### Authorization middleware (backend)

```
authorize(user, module, action, resource?) :
  if user.role == admin: allow
  if user.role == student: deny
  if grant(user,module,'view') == deny: deny
  g = grant(user,module,action) ?? roleGrant(user.customRole, module, action) ?? roleGrant(user.role, module, action)
  if g == deny: deny
  if g == allow or defaultAllows(user.role, module): check scope(resource.familyId …) → allow/deny
```

Re-read grants per request (or invalidate caches on write) so revocations are immediate; return the effective permission set from `/me/permissions` after login and when the client receives a "permissions changed" push/event 🧭.

## 11. Production integration

1. Implement `RemotePermissionRepository` (`load` from `/me/permissions` for the caller and `/admin/permissions` for the editor) and register it instead of `MockPermissionRepository` in `injection_container.dart`.
2. Call `AuthorizationService.load(...)` after login and whenever the server signals a change (polling or push). The UI, router and Tools hub update through the existing listener.
3. Replace the local `PermissionManager` writes with the admin endpoints; keep the sanitising rules on the server.
4. Server must enforce everything; the client checks stay as UX only.

## 12. Testing

`test/permissions/authorization_test.dart` — 11 tests: admin/student rules, shipped defaults, the three scenarios above, family scope + extra families, deny precedence, admin-only writes, notifications, JSON round-trip. They were run in a pure-Dart harness here; run `flutter test` locally for the real run.

## Hot Campaigns module (`hot_campaigns`)

Gate `Permission.manageHotCampaigns` (admin by default). Actions: `view`, `create`, `edit`, `delete`, `publish`, `pause`, `manage_schedule`, `manage_audience`, `manage_prizes`, `manage_appearance`, `manage_notifications`, `view_analytics`. Routes `/dash/hot-campaigns` and `/staff/hot-campaigns` are guarded. See `lib/features/hot_campaigns/README.md`.

---

# Hierarchical delegation (RBAC v2)

Built **on top of** the system above (nothing was replaced): `AuthorizationService` is still the one place that
resolves `<module>.<action>` grants; the new layer adds *who may change whose grants*, *scope*, *expiry*, *templates*,
*family policy* and a richer audit trail.

## Hierarchy and structure

`Admin → Secretary (أمين الأسرة) → Assistant Secretary (أمين مساعد) → Servant (خادم) → Student (مخدوم)`

`Family → Stage → Group → Assistant(s) → Servant(s) → Students` — read from `OrgTables` (relation tables). Nothing is
counted or hard-coded: families, stages, groups and people are rows. Roles and organisational relations are **separate
from** permission assignments: moving a servant to another group changes their reach, not their grants.

## Files

| File | Role |
|---|---|
| `permission_catalog.dart` | `PermissionDefinition` (key, AR/EN name, description, category, applicable roles, scopes, delegatable, requiresApproval, sensitive, active), `PermissionCatalog`, `AccessScope(Type)` |
| `access_engine.dart` | `AccessEngine`: `hasPermission`, `canManageUser`, `canManageGroup`, `canManageFamily`, `validateGrant`, `resolveAll`; `PermissionDirectory` (source of org facts) |
| `delegation_manager.dart` | `DelegationManager`: `grant`, `revoke`, `restoreDefaults`, `applyTemplate`, `saveTemplate`, `deleteTemplate`, `setPolicy`, `sweepExpired`; `DefaultTemplates` |
| `permission_grants.dart` | extended: `GrantMeta` (who/when/expiry/template/locked), group & stage pins, `PermissionTemplate`, `FamilyPermissionPolicy`, richer `AuditEntry` |
| `mock_permission_directory.dart` | mock-database implementation of `PermissionDirectory` |
| `features/permissions/presentation/*` | the management UI (`/dash/access`, `/staff/access`) |
| `features/gamification/domain/gami_access.dart` | `challengeError(...)`: challenge target rules |

## Catalog

Keys are stable `<module>.<action>` (e.g. `gamification.challenges_create`); the catalog is **generated** from
`ManagementCatalog`, so a new module needs no second registration. Names are the existing `perm.a.<module>.<action>`
translations. Spec-style aliases (`challenges.create`, `groups.assign_servant`, `shop.distribute_currency`, …) resolve
through `PermissionCatalog.byKey`. 18 categories (`perm.cat.*`): users, family, stages, groups, competitions, challenges,
achievements, leaderboards, points, shop, home_page, events, community, media, notifications, reports, permissions, others.
`PermissionCatalog.validate()` (tested) rejects duplicates, missing names and unknown modules.
Student own-account permissions live in module `self` (`self.join_challenges`, …) and are on by default.

## Decision order (`hasPermission(user, key, scope)`)

1. **Identity**: the user is re-read from the directory; a claimed role that differs from the stored one is rejected.
2. **Definition**: known, active, applicable to the role. Admin → allow.
3. **Family / org scope**: the family of the target is *re-resolved* from stored relations; a supplied `familyId` that
   disagrees is rejected (`perm.deny.tampered`); the family must be one of the user's.
4. **Role + hierarchy + defaults + explicit grants/denies + expiry + Admin restrictions** (inside `AuthorizationService.effectOf`):
   family policy (module off, locked key) → delegated grant only counts while its **grantor still holds the right** →
   an Admin role-level `deny` beats a delegated user `allow` → user grant > role grant > shipped default (per-module default tables).
5. **Scope containment**: group / stage / assigned student must be inside the user's reach (own groups, own students,
   narrowed by a grant's group/stage pins).
The answer is always an explicit `AccessDecision(allowed, reason key)`.

## Delegation rules (`validateGrant`, enforced again inside every `DelegationManager` call)

* the manager must `canManageUser(target)`: strictly higher rank, same family (Admin: any family), no self, never an Admin;
  Assistant → only servants of her own groups; Servant → only his assigned students (needs `permissions.manage` explicitly);
  Student targets need the Admin to switch `studentPermissionsEnabled` on for that family;
* the permission must apply to the target role and be **held by the manager** (you cannot give what you lack);
* not `delegatable` / `requiresApproval` → Admin only; passing `permissions.manage|delegate` needs `permissions.delegate`;
* the family policy can switch modules off, lock keys (mandatory restrictions) and limit what a manager role may give a target role;
* an entry set by a higher rank, or **locked** by the Admin, cannot be changed or removed by a lower one;
* sensitive permissions need an explicit confirmation (`confirmed: true`; the UI shows a dialog);
* group / stage pins must lie inside the manager's own reach; expiry must be in the future.
Removal is immediate: every write persists and calls `AuthorizationService.load` (bumps `revision`, notifies listeners);
nothing is cached per user. Revoking a manager's right silently kills what they delegated.

## Challenges and competitions (business rules, enforced in the data layer)

`GamiAccess.challengeError` runs inside `MockGamiRepository.saveChallenge` (and the cross-stage rule inside
`_validateCompetition`): challenges are for **students only**, inside **one family** (a group of another family, a student
of another family, or a staff id are rejected); **Secretary** any groups/stages of her family (cross-stage allowed);
**Assistant** only her assigned groups and one stage unless the Admin granted `competitions_manage_scope`; **Servant** only the
students assigned to him (`Challenge.studentIds`, auto-filled with his students); **Student** cannot create.
Cross-family *competitions* remain an Admin-only aggregate board (existing feature); challenges never cross families.

## Data models (backend-ready)

| Spec model | Here |
|---|---|
| `PermissionDefinition` | `PermissionDefinition` (code-generated catalog; backend table `permission_definitions`) |
| `RolePermissionTemplate` | `PermissionTemplate` {id, name, role, familyId('' = global, Admin only), permissions{key→allow/deny}, createdBy, updatedAt} |
| `UserPermissionAssignment` | `ModuleGrant.actions` + `GrantMeta` {grantedBy, grantedByRole, at, expiresAt, template, locked} + `groupIds/stageIds/scope` |
| `PermissionDelegationPolicy` | `FamilyPermissionPolicy` {allowedModules, delegation[`manager>target`→keys], studentPermissionsEnabled, lockedDeny} |
| `PermissionAuditLog` | `AuditEntry` {actorId, target, action(grant/revoke/deny/restore/template/expire/override/policy), permissionKey, previous, next, familyId, scope, reason, at} |
Everything round-trips through `PermissionGrants.toJson/fromJson` (`permission_grants_v1`).

## How to …

* **add a permission**: add the action to the module's action list (e.g. `GamiPerm.all`) and the `perm.a.<module>.<action>`
  translations (ar + en). It appears in the catalog and the UI. Mark it sensitive / admin-only / approval-gated in the sets at the
  top of `PermissionCatalog`.
* **protect a feature**: repository → `AccessEngine.hasPermission(user, key, scope: …)` (or the module's `*Access.can`);
  route → add the prefix to `Rbac._guardedPrefixes`; UI → hide/disable with the same call. Never rely on the UI alone.
* **add a template**: Admin/Secretary → *Team access → Templates* (stored, editable). Shipped starting templates are in
  `DefaultTemplates` and are copied to storage once.
* **add a role**: extend `UserRole`, `AccessEngine.rank`, `Rbac._matrix` and the per-module default tables.

## Mock data

Two families (`FAM-001`: 3 stages, 6 groups; `FAM-002`: 1 stage, 1 group), 1 Admin, 2 Secretaries, 7 Assistants (one spans two
stages: `SRV-0015`), 8 Servants, 13 Students. Scenarios (all covered by tests): Admin manages both families; a Secretary only hers;
an Assistant manages servants of her groups; a Servant cannot step outside; Students cannot manage; no granting of unheld
permissions; the Assistant cannot create a cross-stage challenge by default but the Secretary can; a Servant creates for his own
students; staff targets and cross-family are rejected; a revoked permission blocks immediately.

## Tests

* `test/permissions/access_engine_test.dart` (51, pure Dart): catalog, hierarchy, delegation, locks/policy/expiry/audit, JSON,
  templates, scope (group/stage/family/student, tampered ids, identity lie, account switching), challenge rules, UI contracts.
* `test/permissions/access_flow_test.dart` (needs `flutter test`): the same rules over the real mock JSON and `MockGamiRepository`.
* `test/permissions/authorization_test.dart` (12): the original grant system.
* Not covered: widget tests of the management screen (no Flutter runtime was available while writing it).

## Implemented vs future

**Implemented (mock, on device):** catalog with metadata; engine; hierarchical delegation with all rules above; templates;
per-family policy; expiry; locked Admin restrictions; audit with previous/new values; challenge business rules in the repository;
management UI (people, per-permission switches with inherited/direct/granted-by/when/expiry, group pins, compare, templates, family
policy, audit log, confirmations, RTL/LTR); route guard for `/dash/access` and `/staff/access`.

**Mocked / not real security:** all checks run on the device, the grants live in local storage, the "directory" is the mock database.
`requiresApproval` is modelled as "Admin only" (no approval queue). Student exceptions (a student creating challenges) are
representable but not wired into the repositories. Media / community / reels use coarse `Rbac` permissions and are not in the
granular catalog yet.

**Needs backend enforcement (do not ship without):** every rule in *Decision order* and *Delegation rules* re-run server-side per
request from the authenticated principal (never from client-sent role/family/group ids); family-scoped queries; transactional grants
with an append-only audit table; server-side expiry; cache invalidation (token claims or a permission version) after each change;
an approval workflow for `requiresApproval` keys; rate limiting and alerting on sensitive changes. Proposed endpoints:
`GET /permissions/catalog`, `GET/PUT /users/{id}/permissions`, `POST /users/{id}/permissions:apply-template`,
`GET/PUT /families/{id}/permission-policy`, `GET/PUT /permission-templates`, `GET /permission-audit?familyId=`.
