# Families (groups) management

> **Status (2026-12-24): remote API backed.** `RemoteFamilyRepository` (`data/remote_family_repository.dart`) calls the authenticated API for families, stages, groups, memberships, moves and the org tree; the server enforces role/scope rules. Sections below mentioning mock seed files, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Families as organisational groups: create/edit/enable/delete, members (servants/students), move and remove members, structure overview. Family scope also feeds the permission scope rules.

**Implemented:** CRUD, candidates, assign, move, remove, structure.  
**Planned / not implemented:** family chat/announcements (🧭).

## 2. User flow

Dashboard → Families → family detail → add/move/remove members.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/families/
  data/mock_family_repository.dart
  domain/family_domain.dart
  presentation/families_pages.dart
```

## 4. Data models

`Family`, `FamilyDetail`, `OrgFamily`, `FamilyDraft`, `FamilyCandidate` (`family_domain.dart`).

## 5. JSON examples

Real seed record from `assets/mock/church/families.json`:

```json
[
  {
    "id": "FAM-001",
    "churchId": "CH-001",
    "name": "أسرتي",
    "tagline": "خليها على الله"
  }
]
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/families`  `/families/{id}`  `/families/structure` | read | `families.view` (scoped) |
| POST/PUT/DELETE | `/families[/{id}]` | write | `families.create/edit/delete` |
| POST | `/families/{id}/enabled` | enable/disable | `families.edit` |
| GET | `/families/{id}/candidates` | assignable users | `families.manage_members` |
| POST | `/families/{id}/members`  `/families/move` | assign / move | `families.manage_members` |
| DELETE | `/families/{id}/members/{userId}` | remove | `families.manage_members` |

## 7. Backend implementation guide

Enforce one-family-per-user and role compatibility rules (see `test/families/family_rules_test.dart`).

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class FamilyRepository {
  Future<Result<List<Family>>> families(AppUser actor);
  Future<Result<FamilyDetail>> detail(AppUser actor, String familyId);
  Future<Result<List<OrgFamily>>> structure(AppUser actor);
  Future<Result<Family>> create(AppUser actor, FamilyDraft draft);
  Future<Result<Family>> update(AppUser actor, String familyId, FamilyDraft draft);
  Future<Result<void>> setEnabled(AppUser actor, String familyId, bool enabled);
  Future<Result<void>> delete(AppUser actor, String familyId);
  Future<Result<List<FamilyCandidate>>> candidates(AppUser actor, String familyId);
  Future<Result<void>> assign(AppUser actor, {required String familyId, required String userId, required UserRole role});
  Future<Result<void>> move(AppUser actor, {required String userId, required String toFamilyId});
  Future<Result<void>> remove(AppUser actor, {required String familyId, required String userId});
}
```

`MockFamilyRepository`.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).

## 10. Testing

`test/families/family_rules_test.dart`.


> **Hierarchy:** a family's stages, groups, assistants, servants and student placement now live in the organisation module — see [../org/README.md](../org/README.md). A family has `secretaryUserId` and `enabled`; changing the secretary goes through the org rules, and a servant who still has students cannot leave a family.


See also [FAMILY_WORKSPACE.md](FAMILY_WORKSPACE.md).
