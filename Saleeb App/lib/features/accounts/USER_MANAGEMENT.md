# User Management, Personal Data & Copy-to-Clipboard

> **Status (2026-12-24): remote API backed.** `RemoteAccountsRepository` (`data/remote_accounts_repository.dart`) and `RemoteResetRepository` (`remote_reset_repository.dart`) serve account management; the server enforces hierarchy, scope and protected fields. Sections below mentioning local mock data, `OrgTables` mock storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

Everything here runs locally on mock data. No backend is needed. Sections marked **PROPOSED** describe the backend the mock stands in for.

## 1. Hierarchy
Admin → Families → Secretary → Stages → Groups → Assistant Secretaries → Servants → Students.
Nothing is hardcoded: families, stages, groups and assignments come from `OrgTables` (see `lib/features/org`). A group can have several assistants; an assistant can serve several groups.

## 2. Who creates whom
| Creator | Creates |
|---|---|
| Admin | Secretary, Assistant Secretary, Servant, Student |
| Secretary | Assistant Secretary, Servant, Student |
| Assistant Secretary | Servant. Students only with an explicit Admin grant of `accounts.create_student` |
| Servant | Student |
| Student | nobody |

Source: `AccountPolicy.creatable` / `creatableWith` / `mayCreate`. Enforced again inside `MockAccountsRepository.create`.

## 3. Login
Every role signs in with the 14-digit National ID and password only. Phone, email, usernames, Student IDs, and account codes are contact/reference data and are not accepted as login credentials. Parent phones remain contact data.

## 4. Personal profile
Every user has a `UserProfile`: four-part name, date of birth, personal phone, national ID, confession father and church, deacon, regular attendance, inside/outside service area, notes, and an address split into building, street, branches from, landmark, floor, apartment. Students also have father and mother phones.

Edit rights are enforced by the server and mirrored by the UI:
- Admin: all accounts. Secretary: their family. Assistant: authorised staff and students in assigned groups. Servant: students in assigned groups. Students cannot edit their own account data after approval; they must request changes from their assigned servant.
- National ID changes require `edit_sensitive`. Profile editing is separate from credentials, reset, role, assignments and permissions.

## 5. Generated initial password
Leave the password empty (the "generate" switch) and `PasswordHasher.generateTemporary` creates one (`AppConfig.generatedPasswordLength`). Only the hash is stored. The plain value lives in `CreatedAccount` and is shown once in `account_created_dialog.dart` (selectable text, show/hide, Copy password with a confirmation after the clipboard call returns). `discardPassword()` runs when the dialog closes. It is never stored, logged, audited or notified. The user must change it at first login.

## 6. Copying
- `ClipboardService` (`lib/core/clipboard`) is the single abstraction; `SystemClipboardService` is the Flutter implementation. UI code calls `copyText` / `CopyIconButton` / `CopyableField` (`lib/core/widgets/copy_widgets.dart`), which show success only after the result.
- Scopes: one user, selected users, all filtered results. The directory filters by family, stage, group, role, manager and status.
- Formats (`UserExport`): labelled multi-line text per person, or a tab-separated table with one header row for spreadsheets.
- Never included: passwords, hashes, tokens. The national ID needs `view_national_id` + `export_sensitive`; notes need `export_sensitive`. A student copying themselves never gets either.
- Copies above `AppConfig.bulkCopyConfirmThreshold`, or sensitive ones, ask for confirmation. Every copy (and every denied attempt) is audited with counts and flags only.
- A copy button never grants anything. The repository re-checks scope and permission for every id; one id out of scope refuses the whole request.

## 7. Directory and bulk actions
`AccountsPage`: search (name, ID, phone), filters, lazy "load more", selection, bulk copy, bulk activate/deactivate (`bulk_status`) and bulk reassign students (`bulk_assign`). Bulk status is all-or-nothing; reassignment stops at the first failure. Details: `UserDetailsPage` (also "My personal information" in Settings).

## 8. Password reset hierarchy
Unchanged from `README.md` in this folder: Student → Servant → Assistant → Secretary → Admin, with each request visible only to the next authority. "Under Review" maps to the existing pending/in-review states.

## 9. Authorization
Order: scope, then role default, then user override; an explicit deny always wins. Actions of the `accounts` module: view, create_*, edit, edit_profile, edit_sensitive, view_national_id, copy, bulk_copy, export_sensitive, set_status, bulk_status, bulk_assign, view_history. Sensitive actions default to admin only. Enforced in the UI (hidden controls), routes (`Rbac`), and repositories (the real check).

## 10. Audit
`accountAudit` rows: `{id, action, createdUserId, createdByUserId, createdRole, familyId, at, detail, count, result}`. Actions: create, profile_update, status, copy, bulk_copy, bulk_status, bulk_assign, reset events. `detail` holds field names or a format flag, never values.

## 11. Mock data
`assets/mock/auth/profiles.json` (one record per user, synthetic):
```json
{"userId":"STU-0001","fullName4":"…","birthDate":"2010-05-04","nationalId":"29912010000000",
 "confessionFather":"…","confessionChurch":"…","isDeacon":false,"attendsRegularly":true,
 "inServiceArea":true,"notes":"","address":{"building":"10","street":"…","branchesFrom":"…","landmark":"…","floor":"2","apartment":"5"},
 "fatherPhone":"01000000000","motherPhone":"01000000001"}
```
Edits persist under `profiles_v1` in mock storage.

## 12. Mock vs backend
Mocked: profiles, clipboard-independent export text, audit, password generation, hashing. **PROPOSED** endpoints (not implemented):
- `GET /users`, `GET /users/{id}`, `POST /users` (returns the one-time password in the response body only)
- `PATCH /users/{id}/profile`, `POST /users/export` (server-side audit), `POST /users/bulk/status`, `POST /users/bulk/assign`
The server must re-check scope and permissions on every call and keep the national ID out of responses for callers without the grant.

## 13. Tests
`test/accounts/accounts_rules_test.dart` (pure rules, formatting, validators) and `accounts_flow_test.dart` (repository flows: creation matrix, generated password, profile limits, copy scope, sensitive data, audit, bulk actions). Manual scenarios: create a student as a servant and copy the password; try opening another family's user as a secretary; copy the filtered directory as a table and paste into a spreadsheet.
