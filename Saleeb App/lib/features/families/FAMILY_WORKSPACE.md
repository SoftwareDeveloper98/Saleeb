# Family-first administration & strict family isolation

> **Status (2026-12-24): remote API backed.** `RemoteFamilyRepository` (`data/remote_family_repository.dart`) and the remote accounts/org repositories serve family workspaces and member administration; the server enforces family isolation and hierarchy rules. Sections below mentioning mock JSON, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

Everything runs on mock JSON. Sections marked **PROPOSED** describe the backend the mock stands in for; no backend endpoint exists yet.

## 1. Admin: family-first navigation (implemented)
- Dashboard → **Families** (`/dash/families`): a card per family (stats, groups, actions *Open family*, *Manage members*, *Statistics*), a totals strip across all families, create/edit family.
- **Family workspace** (`FamilyWorkspacePage`, `/dash/families/:id[/:section]`): breadcrumb `Admin Dashboard / Families / <family> / <section>`, a **Switch family** menu with *All families*, and tabs: Overview, Secretary, Stages, Groups, Assistant Secretaries, Servants, Students, Statistics, Settings.
- Member sections reuse the one existing `AccountsPage` with `familyId` + `role` set, so search, filters, create, edit, activate, copy and bulk actions all stay inside that family. Stages and groups reuse `OrgManagementPage(familyId:)`.
- The create form is narrowed to the workspace family (`AccountFormOptions.inFamily`): family fixed, only its stages, groups and servants.
- **Global view** (`/dash/accounts`, admin): search across every family; each row shows its family; chips jump into a family workspace.
- `FamilyContext` remembers the selected family and the filters used per section, so opening a person and coming back keeps your place. It is a usability aid only, admin only, tied to the account that set it, and cleared on sign-out.

## 2. Isolation (implemented, enforced in repositories)
| Role | Reach |
|---|---|
| Admin | every family (global) |
| Secretary | own family only |
| Assistant Secretary | own groups (own family) |
| Servant | own assigned students |
| Student | own page |

- `MockAccountsRepository` derives scope from the signed-in user (`_families`, `_groups`, `_canManage`). It never trusts a family id from the UI: `list(query.familyId)` outside the actor's families returns *Unauthorized*, not an empty list.
- Profile, copy/export, status and bulk operations re-check each id; one out-of-scope id refuses the whole request (and is audited as `denied`).
- Create validates that the group, stage and servant belong to the same family; a mismatch is rejected.
- `MockFamilyRepository` scopes `families`, `detail`, `structure`, `move`, `remove`; a secretary cannot see or move into another family.
- The workspace loads the family through the scoped repository first, so a changed URL shows "not allowed" and nothing else.
- Moving a person to another family is an explicit action (*Move*) with a confirmation, allowed only to someone who may manage both families (the admin by default), and audited by the family repository.

## 3. Copy and bulk operations
Same rules as `accounts/USER_MANAGEMENT.md`, with the family scope above. Global admin copy rows carry the family name. Passwords, hashes and tokens are never copied; national ID and notes need explicit grants.

## 4. Mock data
`assets/mock/church`: FAM-001 أسرتي (3 stages), FAM-002 أسرة العذراء (1 stage, 1 group), FAM-003 empty family. Each has its own secretary, assistant, servant and students (FAM-002: SEC-1002, AST-1007, SVT-1008, STU-0012, STU-0013). FAM-002 is small; add rows to the `church` and `auth` JSON files to grow it.

## 5. Tests
- `test/families/family_isolation_test.dart` (repository level, needs `flutter test`): admin global vs scoped lists, both secretaries refused across families (list, profile, copy, bulk, create, move), assistant/servant/student reach, audit.
- `test/families/family_context_test.dart` (pure): selection, account binding, per-family filters.

## 6. PROPOSED backend requirements
- Every list/detail/search/export endpoint must resolve the family from the authenticated user, ignore a client family id for non-admins, and return 403 (not an empty list) for an out-of-scope id.
- Cross-family moves must be a separate endpoint requiring a global permission, a reason and an audit row.
- Clear any client cache when the token or user changes.

## 7. Known limits
Mobile admin screens keep their existing family filter; the workspace layout is the web dashboard (`/dash/...`). Only family-scoped lists and the people screens were changed; other family-specific features (events, content) keep their existing family rules.
