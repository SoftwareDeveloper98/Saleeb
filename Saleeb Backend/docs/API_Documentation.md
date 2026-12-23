# Osrety — API Reference

> Generated from the live OpenAPI document (`docs/swagger.json`, 458 operations) by `tools/generate-api-docs.mjs`. Live docs: `/swagger` (enabled in Development/Testing, disabled in Production by default; set `Swagger__Enabled=true` to expose it).

## Conventions

- **Base URL:** `{host}/api/v1` — Testing `https://test-api.example.com/api/v1`, Production `https://api.example.com/api/v1` (replace with your real hosts).
- **Auth:** `Authorization: Bearer <accessToken>`. Access tokens live 15 minutes; renew with `POST /auth/refresh`. Refresh tokens rotate; re-using an old one revokes the whole session.
- **JSON:** camelCase names, camelCase string enums, dates as ISO-8601 UTC (`2026-12-14T09:30:00.000Z`), IDs as GUID strings, absent values are `null`.
- **Naming bridge with the Flutter app:** `gradeId` = Stage id, `classId` = Group id, `classIds` = all group ids of the user. (The merged Church Management module under `/church-management` has its own `grades` and `classes` resources; those are registry records ported from Backend 2 and are unrelated to the Flutter stage/group naming bridge.)
- **Pagination (server side, in the database):** list endpoints accept `page` (≥1, default 1), `pageSize` (1–100, default 20), `q` (search), `sort`, `dir` (`asc`|`desc`) and return

```json
{ "items": [], "page": 1, "pageSize": 20, "totalCount": 0, "totalPages": 0, "hasNext": false, "hasPrevious": false }
```

  Invalid paging values and unknown `sort` keys return `400`. A page past the end returns an empty `items`.
- **Errors (RFC 7807 plus `code`, `errors`, `traceId`):**

```json
{ "type": "https://httpstatuses.io/400", "title": "Validation failed.", "status": 400, "code": "validation", "errors": { "field": ["message"] }, "traceId": "00-…" }
```

  Every response (success or error) carries an `X-Correlation-Id` header whose value equals the error body `traceId`. A `429` response also carries `Retry-After` (seconds).

| Status | Meaning |
|---|---|
| 400 | validation / malformed request (`code`: `validation` or `bad_request`; `errors` lists the fields) |
| 401 | missing/invalid/expired token or bad credentials (`code`: `unauthorized`, `invalid_token`, `token_expired`, `invalid_credentials`, `token_reused`) |
| 403 | authenticated, but the role/permission does not allow it (`code`: `forbidden` for JWT policy failures) |
| 404 | not found **or outside your family/group/student scope** (existence is never leaked) |
| 409 | business conflict (`insufficient_balance`, `out_of_stock`, `duplicate_submission`, `already_registered`, `event_full`, `idempotency_mismatch`, `grade_exists`, `assignment_overlap`, `*_in_use`, …) |
| 413 | upload too large |
| 423 | account temporarily locked (5 failed logins → 10 minutes) |
| 429 | rate limited (`code`: `rate_limited`, plus `Retry-After` seconds; auth and write endpoints) |
| 500 | unexpected error (`code`: `server_error`; details are in the server log, matched by `traceId` / `X-Correlation-Id`) |

- **Roles:** `admin`, `secretary`, `assistant_secretary`, `servant`, `student`. Scope: admin = everything; secretary = own family; assistant/servant = assigned groups and their students; student = self. Each endpoint also checks a fine-grained permission key from `GET /permissions/catalog` (223 keys: the 220 Flutter keys + 3 merged `church_management.*` keys; role defaults + per-user delegation).
- **Idempotency:** `POST /families/{familyId}/shop/me/orders` requires an `Idempotency-Key` header (≤64 chars); repeating it returns the original receipt without charging twice.

### Modules merged from Backend 2

- **Scripture** — Bible catalog, reading progress/bookmarks, search, chapter import and the Agpeya hours under `/api/v1/bible` and `/api/v1/agpeya`. All endpoints require a signed-in account. No Bible or Agpeya text is bundled; configure editions/metadata and prayers as described in [`SCRIPTURE.md`](SCRIPTURE.md).
- **Church Management** — grades, classes, guardians, servants, student registry, parent links, sensitive private information and time-bounded assignments under `/api/v1/church-management`. Requires one of `church_management.view`, `church_management.manage` or `church_management.view_private` (all admin-only by default, delegatable). Semantics and rules are described in [`CHURCH_MANAGEMENT.md`](CHURCH_MANAGEMENT.md).


## Endpoint index

| Area | Endpoints |
|---|---|
| About | 3 |
| Accounts | 17 |
| Agpeya | 2 |
| Attendance | 12 |
| Auth | 12 |
| Bible | 11 |
| Branding | 4 |
| Chat | 9 |
| ChurchManagement | 35 |
| Community | 20 |
| CommunityBlocks | 2 |
| CommunityComments | 2 |
| ContentPolicy | 3 |
| DailyVerse | 17 |
| Dashboard | 1 |
| Engagement | 10 |
| Events | 16 |
| Gamification | 36 |
| GamificationGlobal | 9 |
| Home | 15 |
| HomeResolve | 2 |
| HotCampaign | 10 |
| Interaction | 26 |
| LegalConsent | 3 |
| Media | 3 |
| Notifications | 8 |
| Onboarding | 6 |
| Org | 29 |
| PasswordReset | 12 |
| Permissions | 10 |
| Profile | 13 |
| PublicCompliance | 8 |
| Seasons | 8 |
| Shop | 33 |
| Social | 8 |
| Students | 2 |
| Tour | 20 |
| Wheel | 21 |
| **Total** | **458** |


---

## About

### `GET /api/v1/about`

All entries ordered.

- **Auth:** Bearer token
- **Responses:** `200` → `AboutDto[]`, `401`, `403`

<details><summary>Models</summary>

**`AboutDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| key | string |  |  |
| titleAr | string |  |  |
| titleEn | string |  |  |
| valueAr | string |  |  |
| valueEn | string |  |  |
| order | integer (int32) |  |  |

</details>

### `PUT /api/v1/about`

Creates or updates an entry by key (admin).

- **Auth:** Bearer token
- **Request body** (`application/json`): `AboutWrite`
- **Responses:** `200` → `AboutDto`, `401`, `403`

<details><summary>Models</summary>

**`AboutWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| key | string |  |  |
| titleAr | string \\| null |  |  |
| titleEn | string \\| null |  |  |
| valueAr | string \\| null |  |  |
| valueEn | string \\| null |  |  |
| order | integer (int32) |  |  |

**`AboutDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| key | string |  |  |
| titleAr | string |  |  |
| titleEn | string |  |  |
| valueAr | string |  |  |
| valueEn | string |  |  |
| order | integer (int32) |  |  |

</details>

### `DELETE /api/v1/about/{id}`

Deletes an entry (admin).

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

---

## Accounts

### `GET /api/v1/accounts`

Users the caller may manage/see. Admin: everyone; secretary: members of their families; assistant/servant: students in their groups. Filters: role, familyId, groupId, active. Search matches name, phone, email, account id.

- **Auth:** Bearer token
- **Parameters:** `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `role` (query, string), `familyId` (query, guid), `groupId` (query, guid), `active` (query, boolean)
- **Responses:** `200` → `PagedResult<AccountRowDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<AccountRowDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | AccountRowDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`AccountRowDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| accountId | string \\| null |  |  |
| fullName | string |  |  |
| role | string |  |  |
| active | boolean |  |  |
| email | string \\| null |  |  |
| phone | string \\| null |  |  |
| familyId | guid \\| null |  |  |
| familyName | string |  |  |
| groupNames | string[] |  |  |
| mustChangePassword | boolean |  |  |
| joinedAt | ISO-8601 UTC |  |  |
| customRoleId | string \\| null |  |  |
| familyNameEn | string \\| null |  |  |
| groupNamesEn | string[] \\| null |  |  |

</details>

### `POST /api/v1/accounts`

Creates an account. The caller's role must outrank the new role (admin may create any staff/student) and hold accounts.create_{role}. When no password is supplied a temporary one is generated and returned ONCE; the user must change it at first login.

- **Auth:** Bearer token
- **Request body** (`application/json`): `CreateAccountRequest`
- **Responses:** `201` → `CreatedAccountDto`, `401`, `403`

<details><summary>Models</summary>

**`CreateAccountRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| role | string |  |  |
| fullName | string |  |  |
| phone | string |  |  |
| email | string \\| null |  |  |
| accountId | string \\| null |  |  |
| password | string \\| null |  |  |
| familyId | guid |  |  |
| groupId | guid \\| null |  |  |
| groupIds | guid[] \\| null |  |  |
| active | boolean |  |  |
| guardianName | string \\| null |  |  |
| guardianPhone | string \\| null |  |  |
| confessionFather | string \\| null |  |  |
| confessionChurch | string \\| null |  |  |
| isDeacon | boolean \\| null |  |  |
| bio | string \\| null |  |  |
| fatherPhone | string \\| null |  |  |
| motherPhone | string \\| null |  |  |
| customRoleId | string \\| null |  |  |
| nationalId | string \\| null |  |  |
| bioEn | string \\| null |  |  |
| confessionFatherEn | string \\| null |  |  |
| confessionChurchEn | string \\| null |  |  |
| birthDate | ISO-8601 UTC \\| null |  |  |
| whatsAppPhone | string \\| null |  |  |
| outsideArea | boolean \\| null |  |  |
| registrationNotes | string \\| null |  |  |
| address | AccountAddressDto |  |  |
| serviceClass | string \\| null |  |  |
| serviceClassYear | string \\| null |  |  |
| stageIds | guid[] \\| null |  |  |

**`AccountAddressDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| building | string \\| null |  |  |
| street | string \\| null |  |  |
| branchesFrom | string \\| null |  |  |
| landmark | string \\| null |  |  |
| floor | string \\| null |  |  |
| apartment | string \\| null |  |  |

**`CreatedAccountDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| accountId | string |  |  |
| fullName | string |  |  |
| role | string |  |  |
| nationalId | string |  |  |
| generatedPassword | string \\| null |  |  |

</details>

### `GET /api/v1/accounts/pending-registrations`

Student registrations awaiting review within the caller's family/group responsibility.

- **Auth:** Bearer token
- **Parameters:** `familyId` (query, guid), `groupId` (query, guid)
- **Responses:** `200` → `PendingStudentRegistrationDto[]`, `401`, `403`

<details><summary>Models</summary>

**`PendingStudentRegistrationDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| fullName | string |  |  |
| phone | string |  |  |
| nationalId | string \\| null |  |  |
| joinedAt | ISO-8601 UTC |  |  |
| familyId | guid |  |  |
| familyName | string |  |  |
| stageId | guid |  |  |
| stageName | string |  |  |
| groupId | guid |  |  |
| groupName | string |  |  |
| guardianName | string \\| null |  |  |
| guardianPhone | string \\| null |  |  |
| fatherPhone | string \\| null |  |  |
| motherPhone | string \\| null |  |  |
| confessionFather | string \\| null |  |  |
| confessionChurch | string \\| null |  |  |
| isDeacon | boolean |  |  |
| outsideArea | boolean |  |  |
| whatsAppPhone | string \\| null |  |  |
| registrationNotes | string \\| null |  |  |
| familyNameEn | string \\| null |  |  |
| stageNameEn | string \\| null |  |  |
| groupNameEn | string \\| null |  |  |

</details>

### `POST /api/v1/accounts/{id}/registration-review`

Approves a pending registration or rejects it with a required reason. Only the assigned servant/assistant or the family secretary/admin may decide.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `RegistrationReviewRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`RegistrationReviewRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| approve | boolean |  |  |
| rejectionReason | string \\| null |  |  |

</details>

### `GET /api/v1/accounts/{id}`

One account with profile fields. National id is only returned with permission accounts.view_national_id.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `AccountDetailDto`, `401`, `403`

<details><summary>Models</summary>

**`AccountDetailDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| row | AccountRowDto |  |  |
| displayName | string \\| null |  |  |
| avatar | string \\| null |  |  |
| birthDate | ISO-8601 UTC \\| null |  |  |
| nationalId | string \\| null |  |  |
| groupIds | guid[] |  |  |
| guardianName | string \\| null |  |  |
| guardianPhone | string \\| null |  |  |
| confessionFather | string \\| null |  |  |
| confessionChurch | string \\| null |  |  |
| isDeacon | boolean \\| null |  |  |
| bio | string \\| null |  |  |
| fatherPhone | string \\| null |  |  |
| motherPhone | string \\| null |  |  |
| customRoleId | string \\| null |  |  |
| bioEn | string \\| null |  |  |
| confessionFatherEn | string \\| null |  |  |
| confessionChurchEn | string \\| null |  |  |
| whatsAppPhone | string \\| null |  |  |
| outsideArea | boolean \\| null |  |  |
| registrationNotes | string \\| null |  |  |
| address | AccountAddressDto |  |  |
| serviceClass | string \\| null |  |  |
| serviceClassYear | string \\| null |  |  |
| talents | string[] \\| null |  |  |

**`AccountRowDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| accountId | string \\| null |  |  |
| fullName | string |  |  |
| role | string |  |  |
| active | boolean |  |  |
| email | string \\| null |  |  |
| phone | string \\| null |  |  |
| familyId | guid \\| null |  |  |
| familyName | string |  |  |
| groupNames | string[] |  |  |
| mustChangePassword | boolean |  |  |
| joinedAt | ISO-8601 UTC |  |  |
| customRoleId | string \\| null |  |  |
| familyNameEn | string \\| null |  |  |
| groupNamesEn | string[] \\| null |  |  |

**`AccountAddressDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| building | string \\| null |  |  |
| street | string \\| null |  |  |
| branchesFrom | string \\| null |  |  |
| landmark | string \\| null |  |  |
| floor | string \\| null |  |  |
| apartment | string \\| null |  |  |

</details>

### `PUT /api/v1/accounts/{id}`

Edits an account's profile. Only users below the caller (or the caller themselves, staff only) can be edited; national id needs accounts.edit_sensitive.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `UpdateAccountRequest`
- **Responses:** `200` → `AccountDetailDto`, `401`, `403`

<details><summary>Models</summary>

**`UpdateAccountRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| fullName | string |  |  |
| displayName | string \\| null |  |  |
| phone | string \\| null |  |  |
| email | string \\| null |  |  |
| avatar | string \\| null |  |  |
| birthDate | ISO-8601 UTC \\| null |  |  |
| nationalId | string \\| null |  |  |
| guardianName | string \\| null |  |  |
| guardianPhone | string \\| null |  |  |
| confessionFather | string \\| null |  |  |
| confessionChurch | string \\| null |  |  |
| isDeacon | boolean \\| null |  |  |
| bio | string \\| null |  |  |
| fatherPhone | string \\| null |  |  |
| motherPhone | string \\| null |  |  |
| customRoleId | string \\| null |  |  |
| bioEn | string \\| null |  |  |
| confessionFatherEn | string \\| null |  |  |
| confessionChurchEn | string \\| null |  |  |
| whatsAppPhone | string \\| null |  |  |
| outsideArea | boolean \\| null |  |  |
| registrationNotes | string \\| null |  |  |
| address | AccountAddressDto |  |  |
| serviceClass | string \\| null |  |  |
| serviceClassYear | string \\| null |  |  |
| talents | string[] \\| null |  |  |

**`AccountAddressDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| building | string \\| null |  |  |
| street | string \\| null |  |  |
| branchesFrom | string \\| null |  |  |
| landmark | string \\| null |  |  |
| floor | string \\| null |  |  |
| apartment | string \\| null |  |  |

**`AccountDetailDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| row | AccountRowDto |  |  |
| displayName | string \\| null |  |  |
| avatar | string \\| null |  |  |
| birthDate | ISO-8601 UTC \\| null |  |  |
| nationalId | string \\| null |  |  |
| groupIds | guid[] |  |  |
| guardianName | string \\| null |  |  |
| guardianPhone | string \\| null |  |  |
| confessionFather | string \\| null |  |  |
| confessionChurch | string \\| null |  |  |
| isDeacon | boolean \\| null |  |  |
| bio | string \\| null |  |  |
| fatherPhone | string \\| null |  |  |
| motherPhone | string \\| null |  |  |
| customRoleId | string \\| null |  |  |
| bioEn | string \\| null |  |  |
| confessionFatherEn | string \\| null |  |  |
| confessionChurchEn | string \\| null |  |  |
| whatsAppPhone | string \\| null |  |  |
| outsideArea | boolean \\| null |  |  |
| registrationNotes | string \\| null |  |  |
| address | AccountAddressDto |  |  |
| serviceClass | string \\| null |  |  |
| serviceClassYear | string \\| null |  |  |
| talents | string[] \\| null |  |  |

**`AccountRowDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| accountId | string \\| null |  |  |
| fullName | string |  |  |
| role | string |  |  |
| active | boolean |  |  |
| email | string \\| null |  |  |
| phone | string \\| null |  |  |
| familyId | guid \\| null |  |  |
| familyName | string |  |  |
| groupNames | string[] |  |  |
| mustChangePassword | boolean |  |  |
| joinedAt | ISO-8601 UTC |  |  |
| customRoleId | string \\| null |  |  |
| familyNameEn | string \\| null |  |  |
| groupNamesEn | string[] \\| null |  |  |

</details>

### `DELETE /api/v1/accounts/{id}`

Deletes an account (admin only; soft - the history stays).

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `PUT /api/v1/accounts/{id}/status`

Activates/deactivates an account (accounts.set_status). Deactivation revokes the user's sessions immediately. You cannot deactivate yourself.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `StatusRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`StatusRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| active | boolean |  |  |

</details>

### `POST /api/v1/accounts/{id}/reset-password`

Generates a temporary password (returned once), forces a change at next login and revokes all sessions. Requires password_resets.generate_temporary.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `TempPasswordDto`, `401`, `403`

<details><summary>Models</summary>

**`TempPasswordDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| temporaryPassword | string |  |  |

</details>

### `POST /api/v1/accounts/{id}/set-password`

The caller chooses the account's new password (password_resets.set_password); forces a change at next login and revokes all sessions.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `SetPasswordRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`SetPasswordRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| password | string |  |  |

</details>

### `POST /api/v1/accounts/reassign`

Moves students to another group of the same family (accounts.bulk_assign).

- **Auth:** Bearer token
- **Request body** (`application/json`): `ReassignRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`ReassignRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| studentIds | guid[] |  |  |
| groupId | guid |  |  |

</details>

### `POST /api/v1/accounts/copy-log`

Checks the copy/export permission for every account and records the copy (counts only).

- **Auth:** Bearer token
- **Request body** (`application/json`): `CopyLogRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`CopyLogRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| ids | guid[] |  |  |
| format | string \\| null |  |  |
| sensitive | boolean |  |  |

</details>

### `GET /api/v1/accounts/history`

Recent account actions (accounts.view_history).

- **Auth:** Bearer token
- **Responses:** `200` → `AccountHistoryDto[]`, `401`, `403`

<details><summary>Models</summary>

**`AccountHistoryDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| at | ISO-8601 UTC |  |  |
| action | string |  |  |
| actorId | guid \\| null |  |  |
| actorName | string |  |  |
| targetId | guid \\| null |  |  |
| targetName | string |  |  |
| targetAccountId | string |  |  |
| targetRole | string |  |  |
| detail | string \\| null |  |  |

</details>

### `GET /api/v1/accounts/import/template`

Downloads a fixed CSV/XLSX user import template containing dummy values only.

- **Auth:** Bearer token
- **Parameters:** `format` (query, "csv" \| "xlsx", required)
- **Responses:** `200` → `binary`, `401`, `403`

### `POST /api/v1/accounts/import/preview`

Validates all rows in a bounded CSV/XLSX upload, including at least one parent contact for students, and returns row-level preview errors. Existing account records are not returned.

- **Auth:** Bearer token
- **Request body** (`multipart/form-data`): `object`
- **Responses:** `200` → `UserImportPreviewDto`, `401`, `403`

<details><summary>Models</summary>

**`UserImportPreviewDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| totalRows | integer (int32) |  |  |
| validRows | integer (int32) |  |  |
| invalidRows | integer (int32) |  |  |
| rows | UserImportPreviewRowDto[] |  |  |

**`UserImportPreviewRowDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| rowNumber | integer (int32) |  |  |
| fullName | string |  |  |
| role | string |  |  |
| phone | string |  |  |
| isValid | boolean |  |  |
| errors | string[] |  |  |

</details>

### `POST /api/v1/accounts/import`

Revalidates the reviewed CSV/XLSX upload, including parent-contact requirements for students, and imports valid rows using account-management authorization.

- **Auth:** Bearer token
- **Request body** (`multipart/form-data`): `object`
- **Responses:** `200` → `UserImportResultDto`, `401`, `403`

<details><summary>Models</summary>

**`UserImportResultDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| imported | integer (int32) |  |  |
| failed | integer (int32) |  |  |
| errors | UserImportErrorDto[] |  |  |

**`UserImportErrorDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| rowNumber | integer (int32) |  |  |
| fullName | string |  |  |
| role | string |  |  |
| phone | string |  |  |
| email | string \\| null |  |  |
| errors | string[] |  |  |

</details>

### `POST /api/v1/accounts/export-real-data`

System-Admin-only real user data export. Selected fields, filters, record count, and timestamp are audited.

- **Auth:** Bearer token
- **Request body** (`application/json`): `UserDataExportRequest`
- **Responses:** `200` → `binary`, `401`, `403`

<details><summary>Models</summary>

**`UserDataExportRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| fields | string[] | yes |  |
| format | string |  |  |
| familyId | guid \\| null |  |  |
| stageId | guid \\| null |  |  |
| groupId | guid \\| null |  |  |
| role | string \\| null |  |  |
| status | string \\| null |  |  |

</details>

---

## Agpeya

### `POST /api/v1/agpeya/hours`

The seven hours with `hasText` telling the client which prayers are available. Returns 201 like Backend 2.

- **Auth:** Bearer token
- **Responses:** `200` → `AgpeyaHourDto[]`, `401`, `403`

<details><summary>Models</summary>

**`AgpeyaHourDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | string |  |  |
| order | integer (int32) |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| time | string |  |  |
| hasText | boolean |  |  |

</details>

### `POST /api/v1/agpeya/prayer/{hourId}`

One hour's prayer; 404 while no authorized text has been configured.

- **Auth:** Bearer token
- **Parameters:** `hourId` (path, string, required)
- **Responses:** `200` → `AgpeyaPrayerDto`, `401`, `403`

<details><summary>Models</summary>

**`AgpeyaPrayerDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| hour | AgpeyaHourDto |  |  |
| source | string |  |  |
| sections | AgpeyaSectionOptions[] |  |  |

**`AgpeyaHourDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | string |  |  |
| order | integer (int32) |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| time | string |  |  |
| hasText | boolean |  |  |

**`AgpeyaSectionOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| title | string |  |  |
| paragraphs | string[] |  |  |

</details>

---

## Attendance

### `GET /api/v1/families/{familyId}/attendance/sessions`

Sessions in the caller's groups. Filters: groupId, status, from, to. Sort: scheduledAt (default desc) | title.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `groupId` (query, guid), `status` (query, string), `from` (query, ISO-8601 UTC), `to` (query, ISO-8601 UTC)
- **Responses:** `200` → `PagedResult<SessionDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<SessionDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | SessionDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`SessionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| groupId | guid |  |  |
| className | string |  |  |
| title | string |  |  |
| scheduledAt | ISO-8601 UTC |  |  |
| status | string |  |  |
| presentCount | integer (int32) |  |  |
| lateCount | integer (int32) |  |  |
| excusedCount | integer (int32) |  |  |
| totalStudents | integer (int32) |  |  |
| titleEn | string \\| null |  |  |
| classNameEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/attendance/sessions`

Creates a session for a group the caller serves (secretary/admin: any group of the family).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `SessionWrite`
- **Responses:** `201` → `SessionDto`, `401`, `403`

<details><summary>Models</summary>

**`SessionWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| groupId | guid |  |  |
| title | string |  |  |
| scheduledAt | ISO-8601 UTC |  |  |
| titleEn | string \\| null |  |  |

**`SessionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| groupId | guid |  |  |
| className | string |  |  |
| title | string |  |  |
| scheduledAt | ISO-8601 UTC |  |  |
| status | string |  |  |
| presentCount | integer (int32) |  |  |
| lateCount | integer (int32) |  |  |
| excusedCount | integer (int32) |  |  |
| totalStudents | integer (int32) |  |  |
| titleEn | string \\| null |  |  |
| classNameEn | string \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/attendance/sessions/{sessionId}`

Session with the roster of the group's students and their marks.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `sessionId` (path, guid, required)
- **Responses:** `200` → `SessionDetailDto`, `401`, `403`

<details><summary>Models</summary>

**`SessionDetailDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| session | SessionDto |  |  |
| roster | RosterRow[] |  |  |

**`SessionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| groupId | guid |  |  |
| className | string |  |  |
| title | string |  |  |
| scheduledAt | ISO-8601 UTC |  |  |
| status | string |  |  |
| presentCount | integer (int32) |  |  |
| lateCount | integer (int32) |  |  |
| excusedCount | integer (int32) |  |  |
| totalStudents | integer (int32) |  |  |
| titleEn | string \\| null |  |  |
| classNameEn | string \\| null |  |  |

**`RosterRow`**

| Field | Type | Required | Notes |
|---|---|---|---|
| studentId | guid |  |  |
| name | string |  |  |
| avatar | string \\| null |  |  |
| status | string \\| null |  |  |
| method | string \\| null |  |  |
| recordedAt | ISO-8601 UTC \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/attendance/sessions/{sessionId}/close`

Closes the session (no more scans).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `sessionId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/families/{familyId}/attendance/sessions/{sessionId}/reopen`

Re-opens a closed session (scans accepted again). Same rights as closing.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `sessionId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `PUT /api/v1/families/{familyId}/attendance/sessions/{sessionId}/records/{studentId}`

Marks (or corrects) a student's attendance manually: present | late | absent | excused. Points follow the policy and are corrected, never duplicated.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `sessionId` (path, guid, required), `studentId` (path, guid, required)
- **Request body** (`application/json`): `MarkRequest`
- **Responses:** `200` → `ScanResultDto`, `401`, `403`

<details><summary>Models</summary>

**`MarkRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| status | string |  |  |

**`ScanResultDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| recordId | guid |  |  |
| studentId | guid |  |  |
| studentName | string |  |  |
| status | string |  |  |
| pointsAwarded | integer (int32) |  |  |

</details>

### `GET /api/v1/attendance/my-qr`

The signed QR payload a student shows to staff (valid for the family's `qrValiditySeconds`, default 60 s). Students only.

- **Auth:** Bearer token
- **Responses:** `200` → `QrDto`, `401`, `403`

<details><summary>Models</summary>

**`QrDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| studentId | guid |  |  |
| payload | string |  |  |
| issuedAt | ISO-8601 UTC |  |  |
| expiresAt | ISO-8601 UTC |  |  |

</details>

### `POST /api/v1/attendance/scan`

Check-in by scanning a student's QR (staff). The token is verified (signature + age); duplicates answer 409 `duplicate_attendance`.

- **Auth:** Bearer token
- **Request body** (`application/json`): `ScanRequest`
- **Responses:** `200` → `ScanResultDto`, `401`, `403`

<details><summary>Models</summary>

**`ScanRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| sessionId | guid |  |  |
| token | string |  |  |

**`ScanResultDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| recordId | guid |  |  |
| studentId | guid |  |  |
| studentName | string |  |  |
| status | string |  |  |
| pointsAwarded | integer (int32) |  |  |

</details>

### `GET /api/v1/attendance/my-history`

The caller's own attendance history (students). Paginated, newest first.

- **Auth:** Bearer token
- **Parameters:** `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean)
- **Responses:** `200` → `PagedResult<MyAttendanceDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<MyAttendanceDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | MyAttendanceDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`MyAttendanceDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| sessionId | guid |  |  |
| title | string |  |  |
| scheduledAt | ISO-8601 UTC |  |  |
| status | string |  |  |
| titleEn | string \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/attendance/policy`

Family attendance policy.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `PolicyDto`, `401`, `403`

<details><summary>Models</summary>

**`PolicyDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| lateAfterMinutes | integer (int32) |  |  |
| pointsForPresent | integer (int32) |  |  |
| pointsForLate | integer (int32) |  |  |
| qrValiditySeconds | integer (int32) |  |  |
| allowOtherClassStudents | boolean |  |  |

</details>

### `PUT /api/v1/families/{familyId}/attendance/policy`

Updates the policy (secretary/admin).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `PolicyDto`
- **Responses:** `200` → `PolicyDto`, `401`, `403`

<details><summary>Models</summary>

**`PolicyDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| lateAfterMinutes | integer (int32) |  |  |
| pointsForPresent | integer (int32) |  |  |
| pointsForLate | integer (int32) |  |  |
| qrValiditySeconds | integer (int32) |  |  |
| allowOtherClassStudents | boolean |  |  |

</details>

### `GET /api/v1/families/{familyId}/attendance/summary`

Counts by status and the attendance rate for the caller's groups in a date range (present+late ÷ all records).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `from` (query, ISO-8601 UTC), `to` (query, ISO-8601 UTC)
- **Responses:** `200` → `AttendanceSummaryDto`, `401`, `403`

<details><summary>Models</summary>

**`AttendanceSummaryDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| sessions | integer (int32) |  |  |
| records | integer (int32) |  |  |
| present | integer (int32) |  |  |
| late | integer (int32) |  |  |
| absent | integer (int32) |  |  |
| excused | integer (int32) |  |  |
| rate | number (double) \\| null |  |  |

</details>

---

## Auth

### `POST /api/v1/auth/login`

Signs in with the user's 14-digit National ID and password only.

Phone numbers, emails, usernames, and legacy account codes are not accepted for sign-in.

- **Auth:** Public
- **Request body** (`application/json`): `LoginRequest`
- **Responses:** `200` → `AuthResponse`

<details><summary>Models</summary>

**`LoginRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| nationalId | string |  |  |
| password | string |  |  |
| deviceId | string \\| null |  |  |

**`AuthResponse`**

| Field | Type | Required | Notes |
|---|---|---|---|
| user | AppUserDto |  |  |
| accessToken | string |  |  |
| refreshToken | string |  |  |
| expiresIn | integer (int32) |  |  |

**`AppUserDto`** — Matches the Flutter `AppUser` model one-to-one (gradeId = stage id, classId = group id).

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| role | string |  |  |
| fullName | string |  |  |
| displayName | string |  |  |
| phone | string |  |  |
| email | string \\| null |  |  |
| accountId | string \\| null |  |  |
| mustChangePassword | boolean |  |  |
| avatar | string \\| null |  |  |
| gradeId | guid \\| null |  |  |
| classId | guid \\| null |  |  |
| familyId | guid \\| null |  |  |
| churchId | string \\| null |  |  |
| classIds | guid[] |  |  |
| nationalId | string \\| null |  |  |
| qrPayload | string \\| null |  |  |
| qrIssuedAt | ISO-8601 UTC \\| null |  |  |
| qrExpiresAt | ISO-8601 UTC \\| null |  |  |

</details>

### `POST /api/v1/auth/refresh`

Exchanges a refresh token for a new access + refresh token (rotation). Re-use of a rotated token revokes all of the user's sessions.

- **Auth:** Public
- **Request body** (`application/json`): `RefreshRequest`
- **Responses:** `200` → `AuthResponse`

<details><summary>Models</summary>

**`RefreshRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| refreshToken | string |  |  |
| deviceId | string \\| null |  |  |

**`AuthResponse`**

| Field | Type | Required | Notes |
|---|---|---|---|
| user | AppUserDto |  |  |
| accessToken | string |  |  |
| refreshToken | string |  |  |
| expiresIn | integer (int32) |  |  |

**`AppUserDto`** — Matches the Flutter `AppUser` model one-to-one (gradeId = stage id, classId = group id).

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| role | string |  |  |
| fullName | string |  |  |
| displayName | string |  |  |
| phone | string |  |  |
| email | string \\| null |  |  |
| accountId | string \\| null |  |  |
| mustChangePassword | boolean |  |  |
| avatar | string \\| null |  |  |
| gradeId | guid \\| null |  |  |
| classId | guid \\| null |  |  |
| familyId | guid \\| null |  |  |
| churchId | string \\| null |  |  |
| classIds | guid[] |  |  |
| nationalId | string \\| null |  |  |
| qrPayload | string \\| null |  |  |
| qrIssuedAt | ISO-8601 UTC \\| null |  |  |
| qrExpiresAt | ISO-8601 UTC \\| null |  |  |

</details>

### `POST /api/v1/auth/logout`

Revokes the given refresh token (idempotent).

- **Auth:** Public
- **Request body** (`application/json`): `RefreshRequest`
- **Responses:** `200`

<details><summary>Models</summary>

**`RefreshRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| refreshToken | string |  |  |
| deviceId | string \\| null |  |  |

</details>

### `POST /api/v1/auth/register`

Submits a student registration for review. Provide a father or mother mobile number; either field may be empty, but not both. The account remains pending and receives 202 with no access or refresh tokens until an assigned servant, assistant secretary, family secretary, or admin approves it. Development/Testing only: legacy clients that omit `groupId` still receive the old direct-activation 201 session response.

- **Auth:** Public
- **Request body** (`application/json`): `RegisterRequest`
- **Responses:** `201` → `AuthResponse`, `202` → `RegistrationSubmittedDto`

<details><summary>Models</summary>

**`RegisterRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| fullName | string |  |  |
| phone | string |  |  |
| password | string |  |  |
| gradeId | guid |  |  |
| egyptianFootballTeamId | guid \\| null |  |  |
| internationalFootballTeamId | guid \\| null |  |  |
| nationalId | string |  |  |
| fatherPhone | string \\| null |  |  |
| motherPhone | string \\| null |  |  |
| confessionFather | string |  |  |
| confessionChurch | string |  |  |
| isDeacon | boolean \\| null |  |  |
| outsideArea | boolean \\| null |  |  |
| whatsAppPhone | string \\| null |  |  |
| registrationNotes | string \\| null |  |  |
| groupId | guid \\| null |  |  |
| acceptedLegalVersion | string \\| null |  |  |
| birthDate | string \\| null |  |  |
| guardianName | string \\| null |  |  |
| guardianPhone | string \\| null |  |  |
| guardianConsent | boolean \\| null |  |  |

**`AuthResponse`**

| Field | Type | Required | Notes |
|---|---|---|---|
| user | AppUserDto |  |  |
| accessToken | string |  |  |
| refreshToken | string |  |  |
| expiresIn | integer (int32) |  |  |

**`AppUserDto`** — Matches the Flutter `AppUser` model one-to-one (gradeId = stage id, classId = group id).

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| role | string |  |  |
| fullName | string |  |  |
| displayName | string |  |  |
| phone | string |  |  |
| email | string \\| null |  |  |
| accountId | string \\| null |  |  |
| mustChangePassword | boolean |  |  |
| avatar | string \\| null |  |  |
| gradeId | guid \\| null |  |  |
| classId | guid \\| null |  |  |
| familyId | guid \\| null |  |  |
| churchId | string \\| null |  |  |
| classIds | guid[] |  |  |
| nationalId | string \\| null |  |  |
| qrPayload | string \\| null |  |  |
| qrIssuedAt | ISO-8601 UTC \\| null |  |  |
| qrExpiresAt | ISO-8601 UTC \\| null |  |  |

**`RegistrationSubmittedDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| fullName | string |  |  |
| nationalId | string |  |  |
| status | string |  |  |

</details>

### `GET /api/v1/auth/grades`

Public list of stages a new student can register in ("grades" in the Flutter app).

- **Auth:** Public
- **Responses:** `200` → `IdName[]`

<details><summary>Models</summary>

**`IdName`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |

</details>

### `GET /api/v1/auth/grades/{gradeId}/groups`

Active classes under a public-registration academic year.

- **Auth:** Public
- **Parameters:** `gradeId` (path, guid, required)
- **Responses:** `200` → `GroupOption[]`

<details><summary>Models</summary>

**`GroupOption`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| nameEn | string \\| null |  |  |

</details>

### `GET /api/v1/auth/teams`

Searchable public football-club catalog for registration. `category` is `egyptian` or `international`; the international category contains a curated worldwide shortlist of 150 clubs. Each option includes an API-relative `logoUrl` served by the versioned public assets route.

- **Auth:** Public
- **Parameters:** `category` (query, string, required), `search` (query, string)
- **Responses:** `200` → `FootballTeamOption[]`

<details><summary>Models</summary>

**`FootballTeamOption`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| country | string |  |  |
| kind | string |  |  |
| nameAr | string |  |  |
| countryAr | string |  |  |
| logoUrl | string |  |  |

</details>

### `GET /api/v1/auth/me`

The signed-in user (equivalent of `refreshUser`/`restoreSession` in the app).

- **Auth:** Bearer token
- **Responses:** `200` → `AppUserDto`, `401`, `403`

<details><summary>Models</summary>

**`AppUserDto`** — Matches the Flutter `AppUser` model one-to-one (gradeId = stage id, classId = group id).

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| role | string |  |  |
| fullName | string |  |  |
| displayName | string |  |  |
| phone | string |  |  |
| email | string \\| null |  |  |
| accountId | string \\| null |  |  |
| mustChangePassword | boolean |  |  |
| avatar | string \\| null |  |  |
| gradeId | guid \\| null |  |  |
| classId | guid \\| null |  |  |
| familyId | guid \\| null |  |  |
| churchId | string \\| null |  |  |
| classIds | guid[] |  |  |
| nationalId | string \\| null |  |  |
| qrPayload | string \\| null |  |  |
| qrIssuedAt | ISO-8601 UTC \\| null |  |  |
| qrExpiresAt | ISO-8601 UTC \\| null |  |  |

</details>

### `GET /api/v1/auth/me/qr`

Universal personal QR code for the signed-in account (any role).

- **Auth:** Bearer token
- **Responses:** `200` → `UserQrDto`, `401`, `403`

<details><summary>Models</summary>

**`UserQrDto`** — Universal personal QR code for any signed-in account (role-independent).

| Field | Type | Required | Notes |
|---|---|---|---|
| userId | guid |  |  |
| role | string |  |  |
| fullName | string |  |  |
| nationalId | string \\| null |  |  |
| payload | string |  |  |
| issuedAt | ISO-8601 UTC |  |  |
| expiresAt | ISO-8601 UTC |  |  |

</details>

### `POST /api/v1/auth/change-password`

Changes the caller's password, clears `mustChangePassword`, and revokes all other sessions.

- **Auth:** Bearer token
- **Request body** (`application/json`): `ChangePasswordRequest`
- **Responses:** `200` → `AuthResponse`, `401`, `403`

<details><summary>Models</summary>

**`ChangePasswordRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| current | string |  |  |
| next | string |  |  |
| confirm | string |  |  |

**`AuthResponse`**

| Field | Type | Required | Notes |
|---|---|---|---|
| user | AppUserDto |  |  |
| accessToken | string |  |  |
| refreshToken | string |  |  |
| expiresIn | integer (int32) |  |  |

**`AppUserDto`** — Matches the Flutter `AppUser` model one-to-one (gradeId = stage id, classId = group id).

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| role | string |  |  |
| fullName | string |  |  |
| displayName | string |  |  |
| phone | string |  |  |
| email | string \\| null |  |  |
| accountId | string \\| null |  |  |
| mustChangePassword | boolean |  |  |
| avatar | string \\| null |  |  |
| gradeId | guid \\| null |  |  |
| classId | guid \\| null |  |  |
| familyId | guid \\| null |  |  |
| churchId | string \\| null |  |  |
| classIds | guid[] |  |  |
| nationalId | string \\| null |  |  |
| qrPayload | string \\| null |  |  |
| qrIssuedAt | ISO-8601 UTC \\| null |  |  |
| qrExpiresAt | ISO-8601 UTC \\| null |  |  |

</details>

### `POST /api/v1/auth/password-reset/request`

Starts a self-service password recovery: issues a 6-digit code valid for 10 minutes (5 attempts). The answer is the same for unknown accounts; `code` is only returned in demo/testing builds (always "123456"), null in production where it is delivered out of band.

- **Auth:** Public
- **Request body** (`application/json`): `RecoveryRequestDto`
- **Responses:** `200` → `RecoveryCodeDto`

<details><summary>Models</summary>

**`RecoveryRequestDto`** — Starts a self-service password recovery: the server issues a 6-digit code valid for 10 minutes (5 attempts). The response never reveals whether the account exists; `code` is only populated in demo/testing environments (always 123456).

| Field | Type | Required | Notes |
|---|---|---|---|
| identifier | string |  |  |

**`RecoveryCodeDto`** — Recovery code envelope. `code` is null in production (the code is only delivered out-of-band / in demo builds) and "123456" in demo/testing.

| Field | Type | Required | Notes |
|---|---|---|---|
| code | string \\| null |  |  |

</details>

### `POST /api/v1/auth/password-reset/confirm`

Completes a self-service password recovery with the 6-digit code: validates the new password, bumps the credential version (revoking all sessions) and unlocks the account. Errors: 400 validation (code field when invalid/expired).

- **Auth:** Public
- **Request body** (`application/json`): `RecoveryConfirmRequest`
- **Responses:** `200`

<details><summary>Models</summary>

**`RecoveryConfirmRequest`** — Completes a self-service password recovery with the emailed/communicated 6-digit code and the new password.

| Field | Type | Required | Notes |
|---|---|---|---|
| identifier | string |  |  |
| code | string |  |  |
| newPassword | string |  |  |

</details>

---

## Bible

### `GET /api/v1/bible/home/{userId}`

Books of the current edition, chapters the caller completed and the last chapter read.

- **Auth:** Bearer token
- **Parameters:** `userId` (path, guid, required)
- **Responses:** `200` → `BibleHomeDto`, `401`, `403`

<details><summary>Models</summary>

**`BibleHomeDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| books | BibleBookInfoDto[] |  |  |
| available | string[] |  |  |
| readChapters | object |  |  |
| lastRead | VerseRef |  |  |

**`BibleBookInfoDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| code | string |  |  |
| nameAr | string \\| null |  |  |
| nameEn | string \\| null |  |  |
| chapters | integer (int32) |  |  |
| isOldTestament | boolean \\| null |  |  |
| order | integer (int32) |  |  |

**`VerseRef`**

| Field | Type | Required | Notes |
|---|---|---|---|
| bookCode | string |  |  |
| chapter | integer (int32) |  |  |
| verse | integer (int32) |  |  |

</details>

### `POST /api/v1/bible/chapter`

One chapter of the current edition as an ordered list of verse texts. Returns 201 like Backend 2.

- **Auth:** Bearer token
- **Request body** (`application/json`): `ChapterRequest`
- **Responses:** `200` → `BibleChapterResponse`, `401`, `403`

<details><summary>Models</summary>

**`ChapterRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| bookCode | string |  |  |
| chapter | integer (int32) |  |  |

**`BibleChapterResponse`**

| Field | Type | Required | Notes |
|---|---|---|---|
| book | BibleBookInfoDto |  |  |
| chapter | integer (int32) |  |  |
| verses | string[] |  |  |

**`BibleBookInfoDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| code | string |  |  |
| nameAr | string \\| null |  |  |
| nameEn | string \\| null |  |  |
| chapters | integer (int32) |  |  |
| isOldTestament | boolean \\| null |  |  |
| order | integer (int32) |  |  |

</details>

### `GET /api/v1/bible/search`

Full-text verse search in the current edition (50 hits per page).

- **Auth:** Bearer token
- **Parameters:** `query` (query, string), `page` (query, integer (int32))
- **Responses:** `200` → `BibleSearchHit[]`, `401`, `403`

<details><summary>Models</summary>

**`BibleSearchHit`**

| Field | Type | Required | Notes |
|---|---|---|---|
| ref | VerseRef |  |  |
| text | string |  |  |

**`VerseRef`**

| Field | Type | Required | Notes |
|---|---|---|---|
| bookCode | string |  |  |
| chapter | integer (int32) |  |  |
| verse | integer (int32) |  |  |

</details>

### `POST /api/v1/bible/bookmarks/{userId}`

The caller's bookmarked verses in the current edition. Kept as POST to match Backend 2.

- **Auth:** Bearer token
- **Parameters:** `userId` (path, guid, required)
- **Responses:** `200` → `BibleBookmarkDto[]`, `401`, `403`

<details><summary>Models</summary>

**`BibleBookmarkDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| ref | VerseRef |  |  |
| text | string |  |  |
| createdAt | ISO-8601 UTC |  |  |

**`VerseRef`**

| Field | Type | Required | Notes |
|---|---|---|---|
| bookCode | string |  |  |
| chapter | integer (int32) |  |  |
| verse | integer (int32) |  |  |

</details>

### `GET /api/v1/bible/is-bookmarked/{userId}`

- **Auth:** Bearer token
- **Parameters:** `userId` (path, guid, required), `bookCode` (query, string), `chapter` (query, integer (int32)), `verse` (query, integer (int32))
- **Responses:** `200` → `boolean`, `401`, `403`

### `PUT /api/v1/bible/toggle-bookmark/{userId}`

Toggles a verse bookmark (a repeated toggle undoes the previous one).

- **Auth:** Bearer token
- **Parameters:** `userId` (path, guid, required)
- **Request body** (`application/json`): `BookmarkInput`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`BookmarkInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| ref | VerseRef |  |  |

**`VerseRef`**

| Field | Type | Required | Notes |
|---|---|---|---|
| bookCode | string |  |  |
| chapter | integer (int32) |  |  |
| verse | integer (int32) |  |  |

</details>

### `PUT /api/v1/bible/mark-read/{userId}`

Marks a chapter as read (idempotent upsert of the completion mark).

- **Auth:** Bearer token
- **Parameters:** `userId` (path, guid, required)
- **Request body** (`application/json`): `ChapterRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`ChapterRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| bookCode | string |  |  |
| chapter | integer (int32) |  |  |

</details>

### `GET /api/v1/bible/{edition}/books`

- **Auth:** Bearer token
- **Parameters:** `edition` (path, string, required)
- **Responses:** `200` → `BibleBookDto[]`, `401`, `403`

<details><summary>Models</summary>

**`BibleBookDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| code | string |  |  |
| name | string |  |  |

</details>

### `GET /api/v1/bible/{edition}/books/{book}/chapters`

- **Auth:** Bearer token
- **Parameters:** `edition` (path, string, required), `book` (path, string, required)
- **Responses:** `200` → `integer (int32)[]`, `401`, `403`

### `GET /api/v1/bible/{edition}/books/{book}/chapters/{number}`

- **Auth:** Bearer token
- **Parameters:** `edition` (path, string, required), `book` (path, string, required), `number` (path, integer (int32), required)
- **Responses:** `200` → `BibleChapterDto`, `401`, `403`

<details><summary>Models</summary>

**`BibleChapterDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| number | integer (int32) |  |  |
| verses | BibleVerseInput[] |  |  |

**`BibleVerseInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| number | integer (int32) |  |  |
| text | string |  |  |

</details>

### `POST /api/v1/bible/import/chapters`

Imports one approved chapter. Restricted to `Scripture:ImporterUserId` when configured, otherwise to administrators.

- **Auth:** Bearer token
- **Request body** (`application/json`): `BibleChapterInput`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`BibleChapterInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| edition | string |  |  |
| bookCode | string |  |  |
| bookName | string |  |  |
| number | integer (int32) |  |  |
| verses | BibleVerseInput[] |  |  |

**`BibleVerseInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| number | integer (int32) |  |  |
| text | string |  |  |

</details>

---

## Branding

### `GET /api/v1/branding`

The current branding. Public; cacheable for a minute.

- **Auth:** Public
- **Responses:** `200` → `BrandingDto`

<details><summary>Models</summary>

**`BrandingDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| name | string |  | Application name (default "أسرتي"). |
| subtitle | string |  | Line under the name (default "على الله"). |
| logoUrl | string \\| null |  | Absolute URL of the uploaded logo, or null = use the logo shipped with the app. |
| version | string |  | Changes whenever anything changes: clients use it to refresh their cache. |

</details>

### `PUT /api/v1/branding`

Saves name and subtitle (admin).

- **Auth:** Bearer token
- **Request body** (`application/json`): `BrandingWrite`
- **Responses:** `200` → `BrandingDto`, `401`, `403`

<details><summary>Models</summary>

**`BrandingWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| name | string |  |  |
| subtitle | string |  |  |

**`BrandingDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| name | string |  | Application name (default "أسرتي"). |
| subtitle | string |  | Line under the name (default "على الله"). |
| logoUrl | string \\| null |  | Absolute URL of the uploaded logo, or null = use the logo shipped with the app. |
| version | string |  | Changes whenever anything changes: clients use it to refresh their cache. |

</details>

### `DELETE /api/v1/branding`

Restores the defaults: name, subtitle and the logo shipped with the app (admin).

- **Auth:** Bearer token
- **Responses:** `200` → `BrandingDto`, `401`, `403`

<details><summary>Models</summary>

**`BrandingDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| name | string |  | Application name (default "أسرتي"). |
| subtitle | string |  | Line under the name (default "على الله"). |
| logoUrl | string \\| null |  | Absolute URL of the uploaded logo, or null = use the logo shipped with the app. |
| version | string |  | Changes whenever anything changes: clients use it to refresh their cache. |

</details>

### `PUT /api/v1/branding/logo`

Uploads or replaces the logo (admin). PNG, JPEG or WebP, up to 2 MB, 64–4096 px per side.

- **Auth:** Bearer token
- **Request body** (`multipart/form-data`): `object`
- **Responses:** `200` → `BrandingDto`, `401`, `403`

<details><summary>Models</summary>

**`BrandingDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| name | string |  | Application name (default "أسرتي"). |
| subtitle | string |  | Line under the name (default "على الله"). |
| logoUrl | string \\| null |  | Absolute URL of the uploaded logo, or null = use the logo shipped with the app. |
| version | string |  | Changes whenever anything changes: clients use it to refresh their cache. |

</details>

---

## Chat

### `GET /api/v1/chat/conversations`

- **Auth:** Bearer token
- **Responses:** `200` → `ConversationDto[]`, `401`, `403`

<details><summary>Models</summary>

**`ConversationDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| isGroup | boolean |  |  |
| title | string |  |  |
| members | PersonDto[] |  |  |
| lastMessage | string \\| null |  |  |
| lastAt | ISO-8601 UTC \\| null |  |  |
| unread | integer (int32) |  |  |
| other | PersonDto |  |  |
| titleEn | string \\| null |  |  |

**`PersonDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| avatar | string \\| null |  |  |
| role | string |  |  |

</details>

### `GET /api/v1/chat/conversations/{id}`

Opens a conversation (marks it read for me).

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `ChatRoomDto`, `401`, `403`

<details><summary>Models</summary>

**`ChatRoomDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| conversation | ConversationDto |  |  |
| messages | ChatMessageDto[] |  |  |
| otherBlockedByMe | boolean |  |  |

**`ConversationDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| isGroup | boolean |  |  |
| title | string |  |  |
| members | PersonDto[] |  |  |
| lastMessage | string \\| null |  |  |
| lastAt | ISO-8601 UTC \\| null |  |  |
| unread | integer (int32) |  |  |
| other | PersonDto |  |  |
| titleEn | string \\| null |  |  |

**`PersonDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| avatar | string \\| null |  |  |
| role | string |  |  |

**`ChatMessageDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| sender | PersonDto |  |  |
| text | string |  |  |
| media | string \\| null |  |  |
| createdAt | ISO-8601 UTC |  |  |
| readBy | guid[] |  |  |
| reactions | object |  |  |
| mine | boolean |  |  |
| textEn | string \\| null |  |  |

</details>

### `POST /api/v1/chat/conversations/{id}/messages`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `SendMessageRequest`
- **Responses:** `201` → `IdDto`, `401`, `403`

<details><summary>Models</summary>

**`SendMessageRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| text | string \\| null |  |  |
| media | string \\| null |  |  |
| textEn | string \\| null |  |  |

**`IdDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |

</details>

### `POST /api/v1/chat/families/{familyId}/messages/{id}/report`

Reports a message to the moderation queue for a family the caller may access.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `ReportWrite`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`ReportWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| reason | string |  |  |
| reasonEn | string \\| null |  |  |

</details>

### `PUT /api/v1/chat/messages/{id}/reaction`

Sets my reaction on a message; null/empty emoji or the same emoji again removes it.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `ReactRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`ReactRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| emoji | string \\| null |  |  |

</details>

### `GET /api/v1/chat/contacts`

- **Auth:** Bearer token
- **Responses:** `200` → `PersonDto[]`, `401`, `403`

<details><summary>Models</summary>

**`PersonDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| avatar | string \\| null |  |  |
| role | string |  |  |

</details>

### `POST /api/v1/chat/conversations/private`

- **Auth:** Bearer token
- **Request body** (`application/json`): `StartPrivateRequest`
- **Responses:** `200` → `IdDto`, `401`, `403`

<details><summary>Models</summary>

**`StartPrivateRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| otherId | guid |  |  |

**`IdDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |

</details>

### `POST /api/v1/chat/conversations/group`

- **Auth:** Bearer token
- **Request body** (`application/json`): `CreateGroupRequest`
- **Responses:** `200` → `IdDto`, `401`, `403`

<details><summary>Models</summary>

**`CreateGroupRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| title | string |  |  |
| memberIds | guid[] |  |  |
| titleEn | string \\| null |  |  |

**`IdDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |

</details>

### `GET /api/v1/chat/search`

- **Auth:** Bearer token
- **Parameters:** `q` (query, string)
- **Responses:** `200` → `ChatMessageDto[]`, `401`, `403`

<details><summary>Models</summary>

**`ChatMessageDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| sender | PersonDto |  |  |
| text | string |  |  |
| media | string \\| null |  |  |
| createdAt | ISO-8601 UTC |  |  |
| readBy | guid[] |  |  |
| reactions | object |  |  |
| mine | boolean |  |  |
| textEn | string \\| null |  |  |

**`PersonDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| avatar | string \\| null |  |  |
| role | string |  |  |

</details>

---

## ChurchManagement

### `GET /api/v1/church-management/grades`

Grades with paging and optional name search (q).

- **Auth:** Bearer token
- **Parameters:** `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean)
- **Responses:** `200` → `PagedResult<GradeDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<GradeDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | GradeDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`GradeDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |

</details>

### `POST /api/v1/church-management/grades`

Creates a grade (church_management.manage). Names are unique.

- **Auth:** Bearer token
- **Request body** (`application/json`): `GradeInput`
- **Responses:** `201` → `GradeDto`, `401`, `403`

<details><summary>Models</summary>

**`GradeInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| name | string |  |  |

**`GradeDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |

</details>

### `GET /api/v1/church-management/grades/{id}`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `GradeDto`, `401`, `403`

<details><summary>Models</summary>

**`GradeDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |

</details>

### `PUT /api/v1/church-management/grades/{id}`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `GradeInput`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`GradeInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| name | string |  |  |

</details>

### `DELETE /api/v1/church-management/grades/{id}`

Soft-deletes a grade; 409 while classes still use it.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/church-management/classes`

Classes with paging, optional familyId / gradeId filters and name search (q).

- **Auth:** Bearer token
- **Parameters:** `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `familyId` (query, guid), `gradeId` (query, guid)
- **Responses:** `200` → `PagedResult<ClassDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<ClassDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | ClassDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`ClassDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| gradeId | guid |  |  |
| name | string |  |  |

</details>

### `POST /api/v1/church-management/classes`

Creates a class inside an existing family and grade. Returns 201 with a Location header.

- **Auth:** Bearer token
- **Request body** (`application/json`): `ClassInput`
- **Responses:** `201` → `ClassDto`, `401`, `403`

<details><summary>Models</summary>

**`ClassInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| familyId | guid |  |  |
| gradeId | guid |  |  |
| name | string |  |  |

**`ClassDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| gradeId | guid |  |  |
| name | string |  |  |

</details>

### `GET /api/v1/church-management/classes/{id}`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `ClassDto`, `401`, `403`

<details><summary>Models</summary>

**`ClassDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| gradeId | guid |  |  |
| name | string |  |  |

</details>

### `PUT /api/v1/church-management/classes/{id}`

Renames a class; the family and grade of a class cannot be changed.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `ClassInput`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`ClassInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| familyId | guid |  |  |
| gradeId | guid |  |  |
| name | string |  |  |

</details>

### `DELETE /api/v1/church-management/classes/{id}`

Soft-deletes a class; 409 while servants or enrollments reference it.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/church-management/classes/{classId}/servants`

Assigns a servant to a class for [fromDate, toDate). Returns 200 with { id } like Backend 2.

- **Auth:** Bearer token
- **Parameters:** `classId` (path, guid, required)
- **Request body** (`application/json`): `AssignmentInput`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`AssignmentInput`** — Assignment period: `fromDate` is inclusive, `toDate` is exclusive and null while active.

| Field | Type | Required | Notes |
|---|---|---|---|
| targetId | guid |  |  |
| fromDate | date (YYYY-MM-DD) |  |  |
| toDate | date (YYYY-MM-DD) \\| null |  |  |

</details>

### `PUT /api/v1/church-management/classes/{classId}/servants/{assignmentId}`

Ends an open class-servant assignment by setting its exclusive end date.

- **Auth:** Bearer token
- **Parameters:** `classId` (path, guid, required), `assignmentId` (path, guid, required)
- **Request body** (`application/json`): `EndAssignmentInput`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`EndAssignmentInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| toDate | date (YYYY-MM-DD) |  |  |

</details>

### `GET /api/v1/church-management/guardians`

Guardians (reusable parent contacts) with paging and optional search on name or phone (q).

- **Auth:** Bearer token
- **Parameters:** `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean)
- **Responses:** `200` → `PagedResult<GuardianDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<GuardianDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | GuardianDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`GuardianDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| fullName | string |  |  |
| phoneNumber | string |  |  |

</details>

### `POST /api/v1/church-management/guardians`

- **Auth:** Bearer token
- **Request body** (`application/json`): `GuardianInput`
- **Responses:** `201` → `GuardianDto`, `401`, `403`

<details><summary>Models</summary>

**`GuardianInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| fullName | string |  |  |
| phoneNumber | string |  |  |

**`GuardianDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| fullName | string |  |  |
| phoneNumber | string |  |  |

</details>

### `GET /api/v1/church-management/guardians/{id}`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `GuardianDto`, `401`, `403`

<details><summary>Models</summary>

**`GuardianDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| fullName | string |  |  |
| phoneNumber | string |  |  |

</details>

### `PUT /api/v1/church-management/guardians/{id}`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `GuardianInput`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`GuardianInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| fullName | string |  |  |
| phoneNumber | string |  |  |

</details>

### `DELETE /api/v1/church-management/guardians/{id}`

Soft-deletes a guardian; 409 while linked to a student.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/church-management/servants`

Church members registered as assignable servants.

- **Auth:** Bearer token
- **Parameters:** `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean)
- **Responses:** `200` → `PagedResult<ServantDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<ServantDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | ServantDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`ServantDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| userId | guid |  |  |

</details>

### `POST /api/v1/church-management/servants`

Registers an existing user as a servant. Grants no permissions; attendance access still follows roles.

- **Auth:** Bearer token
- **Request body** (`application/json`): `ServantInput`
- **Responses:** `201` → `ServantDto`, `401`, `403`

<details><summary>Models</summary>

**`ServantInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| userId | guid |  |  |

**`ServantDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| userId | guid |  |  |

</details>

### `GET /api/v1/church-management/servants/{id}`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `ServantDto`, `401`, `403`

<details><summary>Models</summary>

**`ServantDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| userId | guid |  |  |

</details>

### `DELETE /api/v1/church-management/servants/{id}`

Soft-deletes a servant; 409 while class or student assignments reference it.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/church-management/students`

Students with paging and optional search (name or code), active familyId / classId / servantId filters.

- **Auth:** Bearer token
- **Parameters:** `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `search` (query, string), `familyId` (query, guid), `classId` (query, guid), `servantId` (query, guid)
- **Responses:** `200` → `PagedResult<StudentDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<StudentDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | StudentDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`StudentDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| studentCode | string |  |  |
| fullName | string |  |  |
| phoneNumber | string |  |  |
| userId | guid \\| null |  |  |

</details>

### `POST /api/v1/church-management/students`

Creates a student registry record. The student may exist without a login; userId optionally links a student account.

- **Auth:** Bearer token
- **Request body** (`application/json`): `StudentInput`
- **Responses:** `201` → `StudentDto`, `401`, `403`

<details><summary>Models</summary>

**`StudentInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| studentCode | string |  |  |
| fullName | string |  |  |
| phoneNumber | string |  |  |
| userId | guid \\| null |  |  |

**`StudentDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| studentCode | string |  |  |
| fullName | string |  |  |
| phoneNumber | string |  |  |
| userId | guid \\| null |  |  |

</details>

### `GET /api/v1/church-management/students/{id}`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `StudentDto`, `401`, `403`

<details><summary>Models</summary>

**`StudentDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| studentCode | string |  |  |
| fullName | string |  |  |
| phoneNumber | string |  |  |
| userId | guid \\| null |  |  |

</details>

### `PUT /api/v1/church-management/students/{id}`

Updates name, phone and linked account. The student code is immutable.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `StudentInput`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`StudentInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| studentCode | string |  |  |
| fullName | string |  |  |
| phoneNumber | string |  |  |
| userId | guid \\| null |  |  |

</details>

### `DELETE /api/v1/church-management/students/{id}`

Soft-deletes a student; 409 while guardians, private info or assignments reference the record.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `PUT /api/v1/church-management/students/{studentId}/guardians`

Sets (or replaces) the student's Father or Mother guardian link.

- **Auth:** Bearer token
- **Parameters:** `studentId` (path, guid, required)
- **Request body** (`application/json`): `ParentInput`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`ParentInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| guardianId | guid |  |  |
| relationship | string |  |  |

</details>

### `GET /api/v1/church-management/students/{studentId}/private-information`

Sensitive details (address, birth date, confession father). Requires church_management.view_private; 404 when none stored.

- **Auth:** Bearer token
- **Parameters:** `studentId` (path, guid, required)
- **Responses:** `200` → `PrivateStudentInput`, `401`, `403`

<details><summary>Models</summary>

**`PrivateStudentInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| address | string \\| null |  |  |
| birthDate | date (YYYY-MM-DD) \\| null |  |  |
| confessionFatherName | string \\| null |  |  |

</details>

### `PUT /api/v1/church-management/students/{studentId}/private-information`

Creates or replaces the student's sensitive details (church_management.view_private).

- **Auth:** Bearer token
- **Parameters:** `studentId` (path, guid, required)
- **Request body** (`application/json`): `PrivateStudentInput`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`PrivateStudentInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| address | string \\| null |  |  |
| birthDate | date (YYYY-MM-DD) \\| null |  |  |
| confessionFatherName | string \\| null |  |  |

</details>

### `POST /api/v1/church-management/students/{studentId}/families`

Opens a family assignment. Periods of one student may not overlap. Returns 200 with { id }.

- **Auth:** Bearer token
- **Parameters:** `studentId` (path, guid, required)
- **Request body** (`application/json`): `AssignmentInput`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`AssignmentInput`** — Assignment period: `fromDate` is inclusive, `toDate` is exclusive and null while active.

| Field | Type | Required | Notes |
|---|---|---|---|
| targetId | guid |  |  |
| fromDate | date (YYYY-MM-DD) |  |  |
| toDate | date (YYYY-MM-DD) \\| null |  |  |

</details>

### `PUT /api/v1/church-management/students/{studentId}/families/{assignmentId}`

Ends an open family assignment; affected class enrollments of that family must end first.

- **Auth:** Bearer token
- **Parameters:** `studentId` (path, guid, required), `assignmentId` (path, guid, required)
- **Request body** (`application/json`): `EndAssignmentInput`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`EndAssignmentInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| toDate | date (YYYY-MM-DD) |  |  |

</details>

### `POST /api/v1/church-management/students/{studentId}/servants`

Assigns a responsible servant for [fromDate, toDate). Returns 200 with { id }.

- **Auth:** Bearer token
- **Parameters:** `studentId` (path, guid, required)
- **Request body** (`application/json`): `AssignmentInput`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`AssignmentInput`** — Assignment period: `fromDate` is inclusive, `toDate` is exclusive and null while active.

| Field | Type | Required | Notes |
|---|---|---|---|
| targetId | guid |  |  |
| fromDate | date (YYYY-MM-DD) |  |  |
| toDate | date (YYYY-MM-DD) \\| null |  |  |

</details>

### `PUT /api/v1/church-management/students/{studentId}/servants/{assignmentId}`

Ends an open student-servant assignment.

- **Auth:** Bearer token
- **Parameters:** `studentId` (path, guid, required), `assignmentId` (path, guid, required)
- **Request body** (`application/json`): `EndAssignmentInput`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`EndAssignmentInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| toDate | date (YYYY-MM-DD) |  |  |

</details>

### `POST /api/v1/church-management/students/{studentId}/enrollments`

Enrolls a student in a class. An active family assignment for the class's family must cover the period.

- **Auth:** Bearer token
- **Parameters:** `studentId` (path, guid, required)
- **Request body** (`application/json`): `AssignmentInput`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`AssignmentInput`** — Assignment period: `fromDate` is inclusive, `toDate` is exclusive and null while active.

| Field | Type | Required | Notes |
|---|---|---|---|
| targetId | guid |  |  |
| fromDate | date (YYYY-MM-DD) |  |  |
| toDate | date (YYYY-MM-DD) \\| null |  |  |

</details>

### `PUT /api/v1/church-management/students/{studentId}/enrollments/{assignmentId}`

Ends an open class enrollment.

- **Auth:** Bearer token
- **Parameters:** `studentId` (path, guid, required), `assignmentId` (path, guid, required)
- **Request body** (`application/json`): `EndAssignmentInput`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`EndAssignmentInput`**

| Field | Type | Required | Notes |
|---|---|---|---|
| toDate | date (YYYY-MM-DD) |  |  |

</details>

---

## Community

### `GET /api/v1/families/{familyId}/community/posts`

Feed, pinned first then newest. kind=reel (or reels) returns photo/video posts newest-first for the Reels player; aroundId centers the first page on a reel for shared links. Other kind filters are text|photo|video. Hidden posts are visible only to their author and moderators.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `kind` (query, string), `authorId` (query, guid), `aroundId` (query, guid)
- **Responses:** `200` → `PagedResult<PostDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<PostDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | PostDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`PostDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| authorId | guid |  |  |
| authorName | string |  |  |
| authorAvatar | string \\| null |  |  |
| kind | string |  |  |
| text | string \\| null |  |  |
| mediaUrl | string \\| null |  |  |
| pinned | boolean |  |  |
| status | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| likes | integer (int32) |  |  |
| comments | integer (int32) |  |  |
| likedByMe | boolean |  |  |
| canEdit | boolean |  |  |
| canDelete | boolean |  |  |
| myReaction | string \\| null |  |  |
| reactions | object \\| null |  |  |
| shares | integer (int32) |  |  |
| savedByMe | boolean |  |  |
| authorRole | string \\| null |  |  |
| durationSeconds | integer (int32) \\| null |  |  |
| thumbnailUrl | string \\| null |  |  |
| textEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/community/posts`

Creates a post. Text posts require community.create; photo/video posts (Reels) require community.reels_create for staff or the student's independent Reels publishing grant.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `PostWrite`
- **Responses:** `201` → `PostDto`, `401`, `403`

<details><summary>Models</summary>

**`PostWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| text | string \\| null |  |  |
| mediaUrl | string \\| null |  |  |
| kind | string |  |  |
| durationSeconds | integer (int32) \\| null |  |  |
| thumbnailUrl | string \\| null |  |  |
| textEn | string \\| null |  |  |

**`PostDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| authorId | guid |  |  |
| authorName | string |  |  |
| authorAvatar | string \\| null |  |  |
| kind | string |  |  |
| text | string \\| null |  |  |
| mediaUrl | string \\| null |  |  |
| pinned | boolean |  |  |
| status | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| likes | integer (int32) |  |  |
| comments | integer (int32) |  |  |
| likedByMe | boolean |  |  |
| canEdit | boolean |  |  |
| canDelete | boolean |  |  |
| myReaction | string \\| null |  |  |
| reactions | object \\| null |  |  |
| shares | integer (int32) |  |  |
| savedByMe | boolean |  |  |
| authorRole | string \\| null |  |  |
| durationSeconds | integer (int32) \\| null |  |  |
| thumbnailUrl | string \\| null |  |  |
| textEn | string \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/community/posts/{id}`

One post (hidden posts only for their author and moderators).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200` → `PostDto`, `401`, `403`

<details><summary>Models</summary>

**`PostDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| authorId | guid |  |  |
| authorName | string |  |  |
| authorAvatar | string \\| null |  |  |
| kind | string |  |  |
| text | string \\| null |  |  |
| mediaUrl | string \\| null |  |  |
| pinned | boolean |  |  |
| status | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| likes | integer (int32) |  |  |
| comments | integer (int32) |  |  |
| likedByMe | boolean |  |  |
| canEdit | boolean |  |  |
| canDelete | boolean |  |  |
| myReaction | string \\| null |  |  |
| reactions | object \\| null |  |  |
| shares | integer (int32) |  |  |
| savedByMe | boolean |  |  |
| authorRole | string \\| null |  |  |
| durationSeconds | integer (int32) \\| null |  |  |
| thumbnailUrl | string \\| null |  |  |
| textEn | string \\| null |  |  |

</details>

### `PUT /api/v1/families/{familyId}/community/posts/{id}`

Edits a post: author with community.edit_own (students: always their own), or community.edit_any.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `PostWrite`
- **Responses:** `200` → `PostDto`, `401`, `403`

<details><summary>Models</summary>

**`PostWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| text | string \\| null |  |  |
| mediaUrl | string \\| null |  |  |
| kind | string |  |  |
| durationSeconds | integer (int32) \\| null |  |  |
| thumbnailUrl | string \\| null |  |  |
| textEn | string \\| null |  |  |

**`PostDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| authorId | guid |  |  |
| authorName | string |  |  |
| authorAvatar | string \\| null |  |  |
| kind | string |  |  |
| text | string \\| null |  |  |
| mediaUrl | string \\| null |  |  |
| pinned | boolean |  |  |
| status | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| likes | integer (int32) |  |  |
| comments | integer (int32) |  |  |
| likedByMe | boolean |  |  |
| canEdit | boolean |  |  |
| canDelete | boolean |  |  |
| myReaction | string \\| null |  |  |
| reactions | object \\| null |  |  |
| shares | integer (int32) |  |  |
| savedByMe | boolean |  |  |
| authorRole | string \\| null |  |  |
| durationSeconds | integer (int32) \\| null |  |  |
| thumbnailUrl | string \\| null |  |  |
| textEn | string \\| null |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/community/posts/{id}`

Deletes (soft) a post: author (community.delete_own; students own) or community.delete_any.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/families/{familyId}/community/posts/{id}/{op}`

Pins/unpins (community.publish) or hides/unhides (community.manage_comments) a post. op = pin|unpin|hide|unhide.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required), `op` (path, string, required)
- **Responses:** `200`, `401`, `403`

### `PUT /api/v1/families/{familyId}/community/posts/{id}/like`

Likes a post (idempotent).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200` → `ReactionState`, `401`, `403`

<details><summary>Models</summary>

**`ReactionState`**

| Field | Type | Required | Notes |
|---|---|---|---|
| likes | integer (int32) |  |  |
| likedByMe | boolean |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/community/posts/{id}/like`

Removes the caller's like (idempotent).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200` → `ReactionState`, `401`, `403`

<details><summary>Models</summary>

**`ReactionState`**

| Field | Type | Required | Notes |
|---|---|---|---|
| likes | integer (int32) |  |  |
| likedByMe | boolean |  |  |

</details>

### `GET /api/v1/families/{familyId}/community/posts/{id}/comments`

Comments of a post, oldest first.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean)
- **Responses:** `200` → `PagedResult<CommentDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<CommentDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | CommentDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`CommentDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| postId | guid |  |  |
| authorId | guid |  |  |
| authorName | string |  |  |
| parentId | guid \\| null |  |  |
| text | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| canDelete | boolean |  |  |
| textAr | string \\| null |  |  |
| textEn | string \\| null |  |  |
| predefinedId | guid \\| null |  |  |
| likes | integer (int32) |  |  |
| likedByMe | boolean |  |  |
| authorRole | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/community/posts/{id}/comments`

Adds a comment (any family member). A reply's parent must belong to the same post.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `CommentWrite`
- **Responses:** `201` → `CommentDto`, `401`, `403`

<details><summary>Models</summary>

**`CommentWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| text | string |  |  |
| parentId | guid \\| null |  |  |
| textEn | string \\| null |  |  |

**`CommentDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| postId | guid |  |  |
| authorId | guid |  |  |
| authorName | string |  |  |
| parentId | guid \\| null |  |  |
| text | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| canDelete | boolean |  |  |
| textAr | string \\| null |  |  |
| textEn | string \\| null |  |  |
| predefinedId | guid \\| null |  |  |
| likes | integer (int32) |  |  |
| likedByMe | boolean |  |  |
| authorRole | string \\| null |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/community/posts/{id}/comments/{commentId}`

Deletes a comment: its author, or community.manage_comments.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required), `commentId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/families/{familyId}/community/posts/{id}/report`

Reports a post (any family member). One open report per user per post.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `ReportWrite`
- **Responses:** `201` → `MessageDto`, `401`, `403`

<details><summary>Models</summary>

**`ReportWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| reason | string |  |  |
| reasonEn | string \\| null |  |  |

**`MessageDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| message | string |  |  |

</details>

### `GET /api/v1/families/{familyId}/community/reports`

Moderation queue (community.manage_comments). Filter: status (open|resolved|dismissed).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `status` (query, string)
- **Responses:** `200` → `PagedResult<ReportDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<ReportDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | ReportDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`ReportDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| targetType | string |  |  |
| targetId | guid |  |  |
| reason | string |  |  |
| status | string |  |  |
| reporterId | guid |  |  |
| reporterName | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| resolution | string \\| null |  |  |
| excerpt | string |  |  |
| ownerId | guid \\| null |  |  |
| ownerName | string \\| null |  |  |
| mediaUrl | string \\| null |  |  |
| reviewerName | string \\| null |  |  |
| reviewedAt | ISO-8601 UTC \\| null |  |  |
| warned | boolean |  |  |
| contentRemoved | boolean |  |  |
| notes | ReportNoteDto[] \\| null |  |  |
| reasonEn | string \\| null |  |  |

**`ReportNoteDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| at | ISO-8601 UTC |  |  |
| authorName | string |  |  |
| text | string |  |  |

</details>

### `POST /api/v1/families/{familyId}/community/reports`

Reports a post, comment, profile or photo (any family member). One open report per user per target.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `ReportCreate`
- **Responses:** `201` → `MessageDto`, `401`, `403`

<details><summary>Models</summary>

**`ReportCreate`**

| Field | Type | Required | Notes |
|---|---|---|---|
| targetType | string |  |  |
| targetId | guid |  |  |
| reason | string |  |  |
| mediaUrl | string \\| null |  |  |
| reasonEn | string \\| null |  |  |

**`MessageDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| message | string |  |  |

</details>

### `POST /api/v1/families/{familyId}/community/reports/{reportId}/resolve`

Resolves a report: action dismiss | hide (hides the post) | delete (deletes the post).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `reportId` (path, guid, required)
- **Request body** (`application/json`): `ResolveReport`
- **Responses:** `200` → `ReportDto`, `401`, `403`

<details><summary>Models</summary>

**`ResolveReport`**

| Field | Type | Required | Notes |
|---|---|---|---|
| action | string |  |  |
| note | string \\| null |  |  |
| warn | boolean |  |  |

**`ReportDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| targetType | string |  |  |
| targetId | guid |  |  |
| reason | string |  |  |
| status | string |  |  |
| reporterId | guid |  |  |
| reporterName | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| resolution | string \\| null |  |  |
| excerpt | string |  |  |
| ownerId | guid \\| null |  |  |
| ownerName | string \\| null |  |  |
| mediaUrl | string \\| null |  |  |
| reviewerName | string \\| null |  |  |
| reviewedAt | ISO-8601 UTC \\| null |  |  |
| warned | boolean |  |  |
| contentRemoved | boolean |  |  |
| notes | ReportNoteDto[] \\| null |  |  |
| reasonEn | string \\| null |  |  |

**`ReportNoteDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| at | ISO-8601 UTC |  |  |
| authorName | string |  |  |
| text | string |  |  |

</details>

### `POST /api/v1/families/{familyId}/community/reports/{reportId}/notes`

Adds a moderator note to a report (reports.add_notes).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `reportId` (path, guid, required)
- **Request body** (`application/json`): `ReportNoteWrite`
- **Responses:** `200` → `ReportDto`, `401`, `403`

<details><summary>Models</summary>

**`ReportNoteWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| text | string |  |  |

**`ReportDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| targetType | string |  |  |
| targetId | guid |  |  |
| reason | string |  |  |
| status | string |  |  |
| reporterId | guid |  |  |
| reporterName | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| resolution | string \\| null |  |  |
| excerpt | string |  |  |
| ownerId | guid \\| null |  |  |
| ownerName | string \\| null |  |  |
| mediaUrl | string \\| null |  |  |
| reviewerName | string \\| null |  |  |
| reviewedAt | ISO-8601 UTC \\| null |  |  |
| warned | boolean |  |  |
| contentRemoved | boolean |  |  |
| notes | ReportNoteDto[] \\| null |  |  |
| reasonEn | string \\| null |  |  |

**`ReportNoteDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| at | ISO-8601 UTC |  |  |
| authorName | string |  |  |
| text | string |  |  |

</details>

### `GET /api/v1/families/{familyId}/community/moderation-log`

Moderation log: reviews, removals, warnings, notes (reports.view_history), newest first.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `ModerationLogDto[]`, `401`, `403`

<details><summary>Models</summary>

**`ModerationLogDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| at | ISO-8601 UTC |  |  |
| actorName | string |  |  |
| action | string |  |  |
| reportId | guid |  |  |
| detail | string |  |  |

</details>

### `GET /api/v1/families/{familyId}/community/publish-grants`

Students allowed to publish in the community (community.students_community_create). Only students in the caller's scope.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `PublishGrantDto[]`, `401`, `403`

<details><summary>Models</summary>

**`PublishGrantDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| studentId | guid |  |  |
| studentName | string |  |  |
| kind | string |  |  |

</details>

### `PUT /api/v1/families/{familyId}/community/publish-grants`

Allows a student (in scope) to publish.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `GrantWrite`
- **Responses:** `200` → `PublishGrantDto`, `401`, `403`

<details><summary>Models</summary>

**`GrantWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| studentId | guid |  |  |
| kind | string |  |  |

**`PublishGrantDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| studentId | guid |  |  |
| studentName | string |  |  |
| kind | string |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/community/publish-grants/{studentId}`

Revokes a student's publishing right.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `studentId` (path, guid, required), `kind` (query, string)
- **Responses:** `200`, `401`, `403`

---

## CommunityBlocks

### `PUT /api/v1/community/blocks/{userId}`

- **Auth:** Bearer token
- **Parameters:** `userId` (path, guid, required)
- **Responses:** `200` → `BlockState`, `401`, `403`

<details><summary>Models</summary>

**`BlockState`**

| Field | Type | Required | Notes |
|---|---|---|---|
| blocked | boolean |  |  |

</details>

### `DELETE /api/v1/community/blocks/{userId}`

- **Auth:** Bearer token
- **Parameters:** `userId` (path, guid, required)
- **Responses:** `200` → `BlockState`, `401`, `403`

<details><summary>Models</summary>

**`BlockState`**

| Field | Type | Required | Notes |
|---|---|---|---|
| blocked | boolean |  |  |

</details>

---

## CommunityComments

### `POST /api/v1/community/comments/{commentId}/like`

Likes / un-likes a comment for the caller.

- **Auth:** Bearer token
- **Parameters:** `commentId` (path, guid, required)
- **Responses:** `200` → `CommentLikeState`, `401`, `403`

<details><summary>Models</summary>

**`CommentLikeState`**

| Field | Type | Required | Notes |
|---|---|---|---|
| liked | boolean |  |  |
| likes | integer (int32) |  |  |

</details>

### `DELETE /api/v1/community/comments/{commentId}`

Deletes a comment: its author, or a moderator (community.manage_comments) of the post's family.

- **Auth:** Bearer token
- **Parameters:** `commentId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

---

## ContentPolicy

### `GET /api/v1/families/{familyId}/content-policy`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `ContentPolicyDto`, `401`, `403`

<details><summary>Models</summary>

**`ContentPolicyDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| required | boolean |  |  |
| chain | string[] |  |  |

</details>

### `PUT /api/v1/families/{familyId}/content-policy`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `ContentPolicyDto`
- **Responses:** `200` → `ContentPolicyDto`, `401`, `403`

<details><summary>Models</summary>

**`ContentPolicyDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| required | boolean |  |  |
| chain | string[] |  |  |

</details>

### `GET /api/v1/families/{familyId}/content-policy/audit`

The family's recent content changes (home layout, daily verse, introduction), newest first. Needs view_audit on the home page or the introduction module.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `kind` (query, string), `limit` (query, integer (int32))
- **Responses:** `200` → `ContentAuditDto[]`, `401`, `403`

<details><summary>Models</summary>

**`ContentAuditDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| kind | string |  |  |
| contentId | string |  |  |
| actorId | string |  |  |
| action | string |  |  |
| from | string \\| null |  |  |
| to | string \\| null |  |  |
| detail | string |  |  |
| at | ISO-8601 UTC |  |  |

</details>

---

## DailyVerse

### `GET /api/v1/content/verses/families/{familyId}`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

### `POST /api/v1/content/verses`

- **Auth:** Bearer token
- **Request body** (`application/json`): `object`
- **Responses:** `200`, `401`, `403`

### `PUT /api/v1/content/verses/{id}`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `object`
- **Responses:** `200` → `object`, `401`, `403`

### `DELETE /api/v1/content/verses/{id}`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/content/verses/{id}/submit`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `POST /api/v1/content/verses/{id}/review`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `VerseReviewRequest`
- **Responses:** `200` → `object`, `401`, `403`

<details><summary>Models</summary>

**`VerseReviewRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| decision | string |  |  |
| comment | string \\| null |  |  |

</details>

### `POST /api/v1/content/verses/{id}/publish`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `POST /api/v1/content/verses/{id}/unpublish`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `POST /api/v1/content/verses/{id}/archive`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `POST /api/v1/content/verses/{id}/restore`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `POST /api/v1/content/verses/{id}/copy`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `VerseCopyRequest`
- **Responses:** `200` → `object`, `401`, `403`

<details><summary>Models</summary>

**`VerseCopyRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| toFamilyId | guid |  |  |

</details>

### `PUT /api/v1/content/verses/families/{familyId}/order`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `VerseOrderRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`VerseOrderRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| ids | guid[] |  |  |

</details>

### `GET /api/v1/content/verses/families/{familyId}/next-free-start`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/content/verses/families/{familyId}/fallback`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `PUT /api/v1/content/verses/families/{familyId}/fallback`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `VerseFallbackRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`VerseFallbackRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| value | string |  |  |

</details>

### `GET /api/v1/content/verses/current`

What the caller's family shows now (admin may preview another family).

- **Auth:** Bearer token
- **Parameters:** `familyId` (query, guid)
- **Responses:** `200` → `object`, `401`, `403`

### `GET /api/v1/content/verses/students/{studentId}/current`

- **Auth:** Bearer token
- **Parameters:** `studentId` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

---

## Dashboard

### `GET /api/v1/families/{familyId}/dashboard`

Summary numbers.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `DashboardDto`, `401`, `403`

<details><summary>Models</summary>

**`DashboardDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| students | integer (int32) |  |  |
| activeStudents | integer (int32) |  |  |
| servants | integer (int32) |  |  |
| groups | integer (int32) |  |  |
| sessions30d | integer (int32) |  |  |
| attendanceRate30d | number (double) |  |  |
| pointsAwarded30d | integer (int32) |  |  |
| pendingReviews | integer (int32) |  |  |
| pendingOrders | integer (int32) |  |  |
| upcomingEvents | integer (int32) |  |  |
| openReports | integer (int32) |  |  |
| pointsTotal | integer (int32) |  |  |
| recentSessions | DashboardSessionDto[] \\| null |  |  |
| upcomingSessions | DashboardSessionDto[] \\| null |  |  |
| studentsByStage | DashboardCountDto[] \\| null |  |  |
| topStudents | DashboardCountDto[] \\| null |  |  |
| recentStudents | DashboardPersonDto[] \\| null |  |  |

**`DashboardSessionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| title | string |  |  |
| groupName | string |  |  |
| scheduledAt | ISO-8601 UTC |  |  |
| status | string |  |  |
| present | integer (int32) |  |  |
| absent | integer (int32) |  |  |

**`DashboardCountDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| name | string |  |  |
| count | integer (int32) |  |  |

**`DashboardPersonDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| avatar | string \\| null |  |  |
| subtitle | string |  |  |

</details>

---

## Engagement

### `GET /api/v1/engagement/achievements`

Achievement definitions of the family with the caller's earned flag.

- **Auth:** Bearer token
- **Parameters:** `familyId` (query, guid)
- **Responses:** `200` → `LegacyAchievementDto[]`, `401`, `403`

<details><summary>Models</summary>

**`LegacyAchievementDto`** — Legacy engagement models the Flutter old engagement module still speaks (achievements, challenges, daily spin, offers, rewards, redemptions).

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| title | string |  |  |
| description | string |  |  |
| icon | string |  |  |
| stafro | integer (int32) |  |  |
| unlocked | boolean |  |  |

</details>

### `GET /api/v1/engagement/challenges`

Active challenges offered to the caller with joined/completed flags.

- **Auth:** Bearer token
- **Parameters:** `familyId` (query, guid)
- **Responses:** `200` → `LegacyChallengeDto[]`, `401`, `403`

<details><summary>Models</summary>

**`LegacyChallengeDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| title | string |  |  |
| description | string |  |  |
| rewardStafro | integer (int32) |  |  |
| endsAt | ISO-8601 UTC |  |  |
| joined | boolean |  |  |
| completed | boolean |  |  |

</details>

### `POST /api/v1/engagement/challenges/{id}/join`

Joins an active challenge (student; idempotent).

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/engagement/challenges/{id}/complete`

Completes a joined challenge once and credits its points (student).

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `LegacyCompleteDto`, `401`, `403`

<details><summary>Models</summary>

**`LegacyCompleteDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| points | integer (int32) |  |  |
| completed | boolean |  |  |

</details>

### `GET /api/v1/engagement/spin/status`

Daily spin state: wheel segments, whether the student may spin today and when the next spin opens.

- **Auth:** Bearer token
- **Parameters:** `familyId` (query, guid)
- **Responses:** `200` → `LegacySpinStatusDto`, `401`, `403`

<details><summary>Models</summary>

**`LegacySpinStatusDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| segments | integer (int32)[] |  |  |
| canSpin | boolean |  |  |
| nextAt | ISO-8601 UTC \\| null |  |  |

</details>

### `POST /api/v1/engagement/spin`

Performs today's spin once and credits the drawn points (student).

- **Auth:** Bearer token
- **Parameters:** `familyId` (query, guid)
- **Responses:** `200` → `LegacySpinResultDto`, `401`, `403`

<details><summary>Models</summary>

**`LegacySpinResultDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| segmentIndex | integer (int32) |  |  |
| points | integer (int32) |  |  |

</details>

### `GET /api/v1/engagement/offers`

Live shop offers mapped to the legacy offer shape (one product reward each).

- **Auth:** Bearer token
- **Parameters:** `familyId` (query, guid)
- **Responses:** `200` → `LegacyOfferDto[]`, `401`, `403`

<details><summary>Models</summary>

**`LegacyOfferDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| title | string |  |  |
| reward | ProductDto |  |  |
| discountPercent | integer (int32) |  |  |
| endsAt | ISO-8601 UTC |  |  |

**`ProductDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| categoryId | guid \\| null |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| description | string \\| null |  |  |
| image | string \\| null |  |  |
| price | integer (int32) |  |  |
| originalPrice | integer (int32) \\| null |  |  |
| stock | integer (int32) |  |  |
| status | string |  |  |
| rowVersion | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |

</details>

### `GET /api/v1/engagement/rewards/{id}`

One active reward (shop product) in the legacy reward shape.

- **Auth:** Bearer token
- **Parameters:** `familyId` (query, guid), `id` (path, guid, required)
- **Responses:** `200` → `ProductDto`, `401`, `403`

<details><summary>Models</summary>

**`ProductDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| categoryId | guid \\| null |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| description | string \\| null |  |  |
| image | string \\| null |  |  |
| price | integer (int32) |  |  |
| originalPrice | integer (int32) \\| null |  |  |
| stock | integer (int32) |  |  |
| status | string |  |  |
| rowVersion | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |

</details>

### `GET /api/v1/engagement/redemptions`

The caller's paid shop orders as legacy reward coupons (newest first).

- **Auth:** Bearer token
- **Parameters:** `familyId` (query, guid)
- **Responses:** `200` → `LegacyRedemptionDto[]`, `401`, `403`

<details><summary>Models</summary>

**`LegacyRedemptionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| reward | ProductDto |  |  |
| code | string |  |  |
| studentId | guid |  |  |

**`ProductDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| categoryId | guid \\| null |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| description | string \\| null |  |  |
| image | string \\| null |  |  |
| price | integer (int32) |  |  |
| originalPrice | integer (int32) \\| null |  |  |
| stock | integer (int32) |  |  |
| status | string |  |  |
| rowVersion | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |

</details>

### `GET /api/v1/engagement/redemptions/{id}`

One paid shop order as a legacy redemption coupon.

- **Auth:** Bearer token
- **Parameters:** `familyId` (query, guid), `id` (path, guid, required)
- **Responses:** `200` → `LegacyRedemptionDto`, `401`, `403`

<details><summary>Models</summary>

**`LegacyRedemptionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| reward | ProductDto |  |  |
| code | string |  |  |
| studentId | guid |  |  |

**`ProductDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| categoryId | guid \\| null |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| description | string \\| null |  |  |
| image | string \\| null |  |  |
| price | integer (int32) |  |  |
| originalPrice | integer (int32) \\| null |  |  |
| stock | integer (int32) |  |  |
| status | string |  |  |
| rowVersion | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |

</details>

---

## Events

### `GET /api/v1/families/{familyId}/events`

Events. Students/non-managers: published only. Filters: upcoming=true|false, published (managers). Sort startsAt (default asc for upcoming).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `upcoming` (query, boolean), `published` (query, boolean)
- **Responses:** `200` → `PagedResult<EventDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<EventDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | EventDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`EventDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| title | string |  |  |
| description | string \\| null |  |  |
| location | string \\| null |  |  |
| image | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC \\| null |  |  |
| capacity | integer (int32) \\| null |  |  |
| published | boolean |  |  |
| registered | integer (int32) |  |  |
| registeredByMe | boolean |  |  |
| archived | boolean |  |  |
| attended | integer (int32) |  |  |
| titleEn | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |
| locationEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/events`

Creates a draft event (events.create).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `EventWrite`
- **Responses:** `201` → `EventDto`, `401`, `403`

<details><summary>Models</summary>

**`EventWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| title | string |  |  |
| description | string \\| null |  |  |
| location | string \\| null |  |  |
| image | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC \\| null |  |  |
| capacity | integer (int32) \\| null |  |  |
| titleEn | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |
| locationEn | string \\| null |  |  |

**`EventDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| title | string |  |  |
| description | string \\| null |  |  |
| location | string \\| null |  |  |
| image | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC \\| null |  |  |
| capacity | integer (int32) \\| null |  |  |
| published | boolean |  |  |
| registered | integer (int32) |  |  |
| registeredByMe | boolean |  |  |
| archived | boolean |  |  |
| attended | integer (int32) |  |  |
| titleEn | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |
| locationEn | string \\| null |  |  |

</details>

### `PUT /api/v1/families/{familyId}/events/{id}`

Edits an event (events.edit).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `EventWrite`
- **Responses:** `200` → `EventDto`, `401`, `403`

<details><summary>Models</summary>

**`EventWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| title | string |  |  |
| description | string \\| null |  |  |
| location | string \\| null |  |  |
| image | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC \\| null |  |  |
| capacity | integer (int32) \\| null |  |  |
| titleEn | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |
| locationEn | string \\| null |  |  |

**`EventDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| title | string |  |  |
| description | string \\| null |  |  |
| location | string \\| null |  |  |
| image | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC \\| null |  |  |
| capacity | integer (int32) \\| null |  |  |
| published | boolean |  |  |
| registered | integer (int32) |  |  |
| registeredByMe | boolean |  |  |
| archived | boolean |  |  |
| attended | integer (int32) |  |  |
| titleEn | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |
| locationEn | string \\| null |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/events/{id}`

Deletes an event (events.delete).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/families/{familyId}/events/{id}/{op}`

Publishes (events.publish) or unpublishes an event. Publishing notifies the family's students.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required), `op` (path, string, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/families/{familyId}/events/{id}/register`

Registers the caller (students) for a published, not-yet-finished event. 409 when full or already registered.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200` → `EventDto`, `401`, `403`

<details><summary>Models</summary>

**`EventDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| title | string |  |  |
| description | string \\| null |  |  |
| location | string \\| null |  |  |
| image | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC \\| null |  |  |
| capacity | integer (int32) \\| null |  |  |
| published | boolean |  |  |
| registered | integer (int32) |  |  |
| registeredByMe | boolean |  |  |
| archived | boolean |  |  |
| attended | integer (int32) |  |  |
| titleEn | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |
| locationEn | string \\| null |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/events/{id}/register`

Cancels the caller's registration (idempotent).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/families/{familyId}/events/{id}/registrations`

Attendees (events.manage_registrations); staff see only those in their scope.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean)
- **Responses:** `200` → `PagedResult<AttendeeDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<AttendeeDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | AttendeeDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`AttendeeDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| userId | guid |  |  |
| name | string |  |  |
| registeredAt | ISO-8601 UTC |  |  |
| attended | boolean |  |  |

</details>

### `POST /api/v1/families/{familyId}/events/{id}/registrations`

Registers a student on their behalf (events.manage_registrations). Capacity and duplicates are enforced; the student is notified.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `AddRegistrationWrite`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`AddRegistrationWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| userId | guid |  |  |

</details>

### `POST /api/v1/families/{familyId}/events/{id}/archive`

Archives (hides from students, closes registration) or restores an event (events.edit).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/families/{familyId}/events/{id}/restore`

Restores an archived event (events.edit).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/families/{familyId}/events/{id}/candidates`

Students in the caller's scope who are not registered yet (events.manage_registrations).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200` → `EventCandidateDto[]`, `401`, `403`

<details><summary>Models</summary>

**`EventCandidateDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| userId | guid |  |  |
| name | string |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/events/{id}/registrations/{userId}`

Removes a student's registration (events.manage_registrations).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required), `userId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `PUT /api/v1/families/{familyId}/events/{id}/registrations/{userId}/attended`

Marks whether a registered student attended (events.track_attendance).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required), `userId` (path, guid, required)
- **Request body** (`application/json`): `AttendedWrite`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`AttendedWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| attended | boolean |  |  |

</details>

### `POST /api/v1/families/{familyId}/events/{id}/announce`

Sends a message to the event's registered students in the caller's scope (events.announce). Returns the number reached.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `EventAnnounceWrite`
- **Responses:** `200` → `AnnounceResult`, `401`, `403`

<details><summary>Models</summary>

**`EventAnnounceWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| message | string |  |  |

**`AnnounceResult`**

| Field | Type | Required | Notes |
|---|---|---|---|
| reached | integer (int32) |  |  |

</details>

### `GET /api/v1/families/{familyId}/events/{id}/history`

The event's change log (events.edit), newest first.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200` → `EventLogDto[]`, `401`, `403`

<details><summary>Models</summary>

**`EventLogDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| at | ISO-8601 UTC |  |  |
| actorName | string |  |  |
| action | string |  |  |
| detail | string |  |  |

</details>

---

## Gamification

### `GET /api/v1/families/{familyId}/gamification/categories`

Challenge categories of the family.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `CategoryDto[]`, `401`, `403`

<details><summary>Models</summary>

**`CategoryDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| icon | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/gamification/categories`

Creates a category (gamification.settings_manage).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `CategoryWrite`
- **Responses:** `201` → `CategoryDto`, `401`, `403`

<details><summary>Models</summary>

**`CategoryWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| nameAr | string |  |  |
| nameEn | string |  |  |
| icon | string \\| null |  |  |

**`CategoryDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| icon | string \\| null |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/gamification/categories/{id}`

Deletes a category (soft). Challenges keep their reference.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/families/{familyId}/gamification/competitions`

Competitions. Students see active ones of their family or their group; staff see those in their scope. Filters: status, groupId. Sort: startsAt|title|createdAt.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `status` (query, string), `groupId` (query, guid)
- **Responses:** `200` → `PagedResult<CompetitionDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<CompetitionDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | CompetitionDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`CompetitionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| groupId | guid \\| null |  |  |
| scope | string |  |  |
| title | string |  |  |
| description | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| status | string |  |  |
| effectiveStatus | string |  |  |
| winnerPoints | integer (int32) |  |  |
| groupIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |
| resultsPublishedAt | ISO-8601 UTC \\| null |  |  |
| joined | boolean \\| null |  |  |
| familyIds | guid[] \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/gamification/competitions`

Creates a draft competition. Scope `family` needs gamification.competitions_manage_scope (secretary/admin); scope `group` needs a group the caller serves; scope `crossFamily` needs gamification.cross_family_manage (admin) and at least two familyIds.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `CompetitionWrite`
- **Responses:** `201` → `CompetitionDto`, `401`, `403`

<details><summary>Models</summary>

**`CompetitionWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| title | string |  |  |
| description | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| scope | string |  |  |
| groupId | guid \\| null |  |  |
| winnerPoints | integer (int32) |  |  |
| familyIds | guid[] \\| null |  |  |
| groupIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |

**`CompetitionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| groupId | guid \\| null |  |  |
| scope | string |  |  |
| title | string |  |  |
| description | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| status | string |  |  |
| effectiveStatus | string |  |  |
| winnerPoints | integer (int32) |  |  |
| groupIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |
| resultsPublishedAt | ISO-8601 UTC \\| null |  |  |
| joined | boolean \\| null |  |  |
| familyIds | guid[] \\| null |  |  |

</details>

### `PUT /api/v1/families/{familyId}/gamification/competitions/{id}`

Edits a competition (gamification.competitions_edit).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `CompetitionWrite`
- **Responses:** `200` → `CompetitionDto`, `401`, `403`

<details><summary>Models</summary>

**`CompetitionWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| title | string |  |  |
| description | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| scope | string |  |  |
| groupId | guid \\| null |  |  |
| winnerPoints | integer (int32) |  |  |
| familyIds | guid[] \\| null |  |  |
| groupIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |

**`CompetitionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| groupId | guid \\| null |  |  |
| scope | string |  |  |
| title | string |  |  |
| description | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| status | string |  |  |
| effectiveStatus | string |  |  |
| winnerPoints | integer (int32) |  |  |
| groupIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |
| resultsPublishedAt | ISO-8601 UTC \\| null |  |  |
| joined | boolean \\| null |  |  |
| familyIds | guid[] \\| null |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/gamification/competitions/{id}`

Soft-deletes a competition (gamification.competitions_delete).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/families/{familyId}/gamification/competitions/{id}/{op}`

Publishes (draft → active) or ends/cancels a competition. op = publish | end | cancel.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required), `op` (path, string, required)
- **Responses:** `200` → `CompetitionDto`, `401`, `403`

<details><summary>Models</summary>

**`CompetitionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| groupId | guid \\| null |  |  |
| scope | string |  |  |
| title | string |  |  |
| description | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| status | string |  |  |
| effectiveStatus | string |  |  |
| winnerPoints | integer (int32) |  |  |
| groupIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |
| resultsPublishedAt | ISO-8601 UTC \\| null |  |  |
| joined | boolean \\| null |  |  |
| familyIds | guid[] \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/gamification/challenges`

Challenges. Students: active ones for their group/family with their own submission status. Staff: by scope. Filters: status, groupId, competitionId.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `status` (query, string), `groupId` (query, guid), `competitionId` (query, guid)
- **Responses:** `200` → `PagedResult<ChallengeDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<ChallengeDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | ChallengeDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`ChallengeDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| groupId | guid \\| null |  |  |
| categoryId | guid \\| null |  |  |
| competitionId | guid \\| null |  |  |
| title | string |  |  |
| description | string \\| null |  |  |
| points | integer (int32) |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| requiresReview | boolean |  |  |
| status | string |  |  |
| effectiveStatus | string |  |  |
| mySubmissionStatus | string \\| null |  |  |
| groupIds | guid[] \\| null |  |  |
| studentIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/gamification/challenges`

Creates a draft challenge (gamification.challenges_create). A group challenge needs a group in the caller's scope.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `ChallengeWrite`
- **Responses:** `201` → `ChallengeDto`, `401`, `403`

<details><summary>Models</summary>

**`ChallengeWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| title | string |  |  |
| description | string \\| null |  |  |
| points | integer (int32) |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| requiresReview | boolean |  |  |
| groupId | guid \\| null |  |  |
| categoryId | guid \\| null |  |  |
| competitionId | guid \\| null |  |  |
| groupIds | guid[] \\| null |  |  |
| studentIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |

**`ChallengeDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| groupId | guid \\| null |  |  |
| categoryId | guid \\| null |  |  |
| competitionId | guid \\| null |  |  |
| title | string |  |  |
| description | string \\| null |  |  |
| points | integer (int32) |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| requiresReview | boolean |  |  |
| status | string |  |  |
| effectiveStatus | string |  |  |
| mySubmissionStatus | string \\| null |  |  |
| groupIds | guid[] \\| null |  |  |
| studentIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |

</details>

### `PUT /api/v1/families/{familyId}/gamification/challenges/{id}`

Edits a challenge (gamification.challenges_edit).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `ChallengeWrite`
- **Responses:** `200` → `ChallengeDto`, `401`, `403`

<details><summary>Models</summary>

**`ChallengeWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| title | string |  |  |
| description | string \\| null |  |  |
| points | integer (int32) |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| requiresReview | boolean |  |  |
| groupId | guid \\| null |  |  |
| categoryId | guid \\| null |  |  |
| competitionId | guid \\| null |  |  |
| groupIds | guid[] \\| null |  |  |
| studentIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |

**`ChallengeDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| groupId | guid \\| null |  |  |
| categoryId | guid \\| null |  |  |
| competitionId | guid \\| null |  |  |
| title | string |  |  |
| description | string \\| null |  |  |
| points | integer (int32) |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| requiresReview | boolean |  |  |
| status | string |  |  |
| effectiveStatus | string |  |  |
| mySubmissionStatus | string \\| null |  |  |
| groupIds | guid[] \\| null |  |  |
| studentIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/gamification/challenges/{id}`

Soft-deletes a challenge (gamification.challenges_delete).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/families/{familyId}/gamification/challenges/{id}/{op}`

Publishes (draft → active) or cancels a challenge.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required), `op` (path, string, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/families/{familyId}/gamification/challenges/{id}/submissions`

A student submits evidence for an active challenge of their family/group (self.submit_evidence). One live submission per student; auto-approved (points awarded) when the challenge needs no review.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `SubmitRequest`
- **Responses:** `201` → `SubmissionDto`, `401`, `403`

<details><summary>Models</summary>

**`SubmitRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| text | string \\| null |  |  |
| mediaUrl | string \\| null |  |  |
| textEn | string \\| null |  |  |

**`SubmissionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| challengeId | guid |  |  |
| challengeTitle | string |  |  |
| studentId | guid |  |  |
| studentName | string |  |  |
| text | string \\| null |  |  |
| mediaUrl | string \\| null |  |  |
| status | string |  |  |
| reviewNote | string \\| null |  |  |
| createdAt | ISO-8601 UTC |  |  |
| reviewedAt | ISO-8601 UTC \\| null |  |  |
| points | integer (int32) |  |  |
| challengeTitleEn | string \\| null |  |  |
| textEn | string \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/gamification/submissions`

Submissions to review: staff see those of students in their scope (secretary: whole family; servant/assistant: assigned students); students see their own. Filters: status, challengeId.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `status` (query, string), `challengeId` (query, guid)
- **Responses:** `200` → `PagedResult<SubmissionDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<SubmissionDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | SubmissionDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`SubmissionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| challengeId | guid |  |  |
| challengeTitle | string |  |  |
| studentId | guid |  |  |
| studentName | string |  |  |
| text | string \\| null |  |  |
| mediaUrl | string \\| null |  |  |
| status | string |  |  |
| reviewNote | string \\| null |  |  |
| createdAt | ISO-8601 UTC |  |  |
| reviewedAt | ISO-8601 UTC \\| null |  |  |
| points | integer (int32) |  |  |
| challengeTitleEn | string \\| null |  |  |
| textEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/gamification/submissions/{submissionId}/review`

Approves or rejects a pending submission. Approval awards the challenge points exactly once. The reviewer must be allowed to act on that student (scope).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `submissionId` (path, guid, required)
- **Request body** (`application/json`): `ReviewRequest`
- **Responses:** `200` → `SubmissionDto`, `401`, `403`

<details><summary>Models</summary>

**`ReviewRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| approve | boolean |  |  |
| note | string \\| null |  |  |

**`SubmissionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| challengeId | guid |  |  |
| challengeTitle | string |  |  |
| studentId | guid |  |  |
| studentName | string |  |  |
| text | string \\| null |  |  |
| mediaUrl | string \\| null |  |  |
| status | string |  |  |
| reviewNote | string \\| null |  |  |
| createdAt | ISO-8601 UTC |  |  |
| reviewedAt | ISO-8601 UTC \\| null |  |  |
| points | integer (int32) |  |  |
| challengeTitleEn | string \\| null |  |  |
| textEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/gamification/points`

Awards (positive, gamification.points_distribute) or adjusts (negative, gamification.points_adjust) points for a student in the caller's scope.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `AwardRequest`
- **Responses:** `201` → `LedgerDto`, `401`, `403`

<details><summary>Models</summary>

**`AwardRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| studentId | guid |  |  |
| amount | integer (int32) |  |  |
| reason | string |  |  |
| reasonEn | string \\| null |  |  |

**`LedgerDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| studentId | guid |  |  |
| amount | integer (int32) |  |  |
| reason | string |  |  |
| sourceType | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| reasonEn | string \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/gamification/points`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `studentId` (query, guid)
- **Responses:** `200` → `PagedResult<LedgerDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<LedgerDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | LedgerDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`LedgerDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| studentId | guid |  |  |
| amount | integer (int32) |  |  |
| reason | string |  |  |
| sourceType | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| reasonEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/gamification/points/{txId}/reverse`

Points ledger. Students: their own; staff: students in scope (optional studentId filter; permission points_view). Newest first.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `txId` (path, guid, required)
- **Request body** (`application/json`): `ReverseRequest`
- **Responses:** `200` → `LedgerDto`, `401`, `403`

<details><summary>Models</summary>

**`ReverseRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| reason | string |  |  |
| reasonEn | string \\| null |  |  |

**`LedgerDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| studentId | guid |  |  |
| amount | integer (int32) |  |  |
| reason | string |  |  |
| sourceType | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| reasonEn | string \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/gamification/leaderboard`

Leaderboard (top N, default 20, max 100) for a period (week|month|all). With groupId it ranks that group's students, otherwise the whole family. Ties share the same rank. Students may view family/group boards of their own family/group.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `period` (query, string), `groupId` (query, guid), `limit` (query, integer (int32))
- **Responses:** `200` → `BoardDto`, `401`, `403`

<details><summary>Models</summary>

**`BoardDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| period | string |  |  |
| from | ISO-8601 UTC \\| null |  |  |
| to | ISO-8601 UTC \\| null |  |  |
| rows | BoardRow[] |  |  |
| me | BoardRow |  |  |

**`BoardRow`**

| Field | Type | Required | Notes |
|---|---|---|---|
| rank | integer (int32) |  |  |
| studentId | guid |  |  |
| name | string |  |  |
| avatar | string \\| null |  |  |
| points | integer (int32) |  |  |

</details>

### `GET /api/v1/families/{familyId}/gamification/achievements`

Achievements of the family; for students `earned` reflects their own.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `AchievementDto[]`, `401`, `403`

<details><summary>Models</summary>

**`AchievementDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| titleAr | string |  |  |
| titleEn | string |  |  |
| icon | string \\| null |  |  |
| pointsThreshold | integer (int32) |  |  |
| earned | boolean |  |  |

</details>

### `POST /api/v1/families/{familyId}/gamification/achievements`

Creates an achievement definition (gamification.achievements_manage). It is granted automatically when a student's total earned points reach the threshold.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `AchievementWrite`
- **Responses:** `201` → `AchievementDto`, `401`, `403`

<details><summary>Models</summary>

**`AchievementWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| titleAr | string |  |  |
| titleEn | string |  |  |
| icon | string \\| null |  |  |
| pointsThreshold | integer (int32) |  |  |

**`AchievementDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| titleAr | string |  |  |
| titleEn | string |  |  |
| icon | string \\| null |  |  |
| pointsThreshold | integer (int32) |  |  |
| earned | boolean |  |  |

</details>

### `PUT /api/v1/families/{familyId}/gamification/achievements/{id}`

Edits an achievement definition (gamification.achievements_manage).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `AchievementEdit`
- **Responses:** `200` → `AchievementDto`, `401`, `403`

<details><summary>Models</summary>

**`AchievementEdit`**

| Field | Type | Required | Notes |
|---|---|---|---|
| titleAr | string |  |  |
| titleEn | string |  |  |
| icon | string \\| null |  |  |
| pointsThreshold | integer (int32) \\| null |  |  |

**`AchievementDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| titleAr | string |  |  |
| titleEn | string |  |  |
| icon | string \\| null |  |  |
| pointsThreshold | integer (int32) |  |  |
| earned | boolean |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/gamification/achievements/{id}`

Deletes an achievement definition (soft).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/families/{familyId}/gamification/achievements/{id}/grant/{studentId}`

Grants an achievement to a student by hand (once per student).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required), `studentId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/families/{familyId}/gamification/achievements/counts`

How many students in the caller's scope earned each achievement.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `GET /api/v1/families/{familyId}/gamification/me/overview`

Student dashboard data: week/month/total points, family and group rank, recent achievements, number of open challenges.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `OverviewDto`, `401`, `403`

<details><summary>Models</summary>

**`OverviewDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| weekPoints | integer (int32) |  |  |
| monthPoints | integer (int32) |  |  |
| totalPoints | integer (int32) |  |  |
| familyRank | integer (int32) \\| null |  |  |
| groupRank | integer (int32) \\| null |  |  |
| recentAchievements | AchievementDto[] |  |  |
| activeChallenges | integer (int32) |  |  |

**`AchievementDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| titleAr | string |  |  |
| titleEn | string |  |  |
| icon | string \\| null |  |  |
| pointsThreshold | integer (int32) |  |  |
| earned | boolean |  |  |

</details>

### `GET /api/v1/families/{familyId}/gamification/stats`

Gamification statistics for the caller's scope (formulas: see docs). Permission gamification.analytics_view.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `GamiStatsDto`, `401`, `403`

<details><summary>Models</summary>

**`GamiStatsDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| competitions | integer (int32) |  |  |
| activeCompetitions | integer (int32) |  |  |
| challenges | integer (int32) |  |  |
| activeChallenges | integer (int32) |  |  |
| participants | integer (int32) |  |  |
| students | integer (int32) |  |  |
| pendingReviews | integer (int32) |  |  |
| approved | integer (int32) |  |  |
| rejected | integer (int32) |  |  |
| pointsAwarded | integer (int32) |  |  |
| achievementsGranted | integer (int32) |  |  |
| byCategory | object |  |  |
| topStudents | BoardRow[] |  |  |

**`BoardRow`**

| Field | Type | Required | Notes |
|---|---|---|---|
| rank | integer (int32) |  |  |
| studentId | guid |  |  |
| name | string |  |  |
| avatar | string \\| null |  |  |
| points | integer (int32) |  |  |

</details>

### `POST /api/v1/families/{familyId}/gamification/competitions/{id}/join`

A student joins an open competition of their group/family.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/families/{familyId}/gamification/competitions/{id}/board`

Competition board: approved points of the challenges linked to the competition.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required), `limit` (query, integer (int32))
- **Responses:** `200` → `BoardDto`, `401`, `403`

<details><summary>Models</summary>

**`BoardDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| period | string |  |  |
| from | ISO-8601 UTC \\| null |  |  |
| to | ISO-8601 UTC \\| null |  |  |
| rows | BoardRow[] |  |  |
| me | BoardRow |  |  |

**`BoardRow`**

| Field | Type | Required | Notes |
|---|---|---|---|
| rank | integer (int32) |  |  |
| studentId | guid |  |  |
| name | string |  |  |
| avatar | string \\| null |  |  |
| points | integer (int32) |  |  |

</details>

### `POST /api/v1/families/{familyId}/gamification/competitions/{id}/publish-results`

Awards the prize points of an ended competition to its top students, once.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200` → `PublishResultsDto`, `401`, `403`

<details><summary>Models</summary>

**`PublishResultsDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| awarded | integer (int32) |  |  |

</details>

### `POST /api/v1/families/{familyId}/gamification/submissions/{submissionId}/cancel`

A student cancels their own pending submission.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `submissionId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/families/{familyId}/gamification/config`

Family gamification settings.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `GamiConfigDto`, `401`, `403`

<details><summary>Models</summary>

**`GamiConfigDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| enabled | boolean |  |  |
| weekStartDay | integer (int32) |  |  |
| allowResubmit | boolean |  |  |
| servantMaxPoints | integer (int32) |  |  |
| shopMapping | boolean |  |  |
| shopRatio | integer (int32) |  |  |
| reminderHours | integer (int32) |  |  |

</details>

### `PUT /api/v1/families/{familyId}/gamification/config`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `GamiConfigDto`
- **Responses:** `200` → `GamiConfigDto`, `401`, `403`

<details><summary>Models</summary>

**`GamiConfigDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| enabled | boolean |  |  |
| weekStartDay | integer (int32) |  |  |
| allowResubmit | boolean |  |  |
| servantMaxPoints | integer (int32) |  |  |
| shopMapping | boolean |  |  |
| shopRatio | integer (int32) |  |  |
| reminderHours | integer (int32) |  |  |

</details>

### `GET /api/v1/families/{familyId}/gamification/students/{studentId}/achievements`

Achievements a student earned (staff in scope, or the student themself).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `studentId` (path, guid, required)
- **Responses:** `200` → `EarnedAchievementDto[]`, `401`, `403`

<details><summary>Models</summary>

**`EarnedAchievementDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| titleAr | string |  |  |
| titleEn | string |  |  |
| icon | string \\| null |  |  |
| earnedAt | ISO-8601 UTC |  |  |

</details>

### `GET /api/v1/families/{familyId}/gamification/audit`

Gamification audit trail of the family (newest first).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean)
- **Responses:** `200` → `PagedResult<GamiAuditDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<GamiAuditDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | GamiAuditDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`GamiAuditDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| at | ISO-8601 UTC |  |  |
| actorId | guid |  |  |
| action | string |  |  |
| target | string |  |  |
| detail | string |  |  |

</details>

---

## GamificationGlobal

### `GET /api/v1/gamification/leaderboard`

- **Auth:** Bearer token
- **Parameters:** `period` (query, string), `limit` (query, integer (int32))
- **Responses:** `200` → `BoardDto`, `401`, `403`

<details><summary>Models</summary>

**`BoardDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| period | string |  |  |
| from | ISO-8601 UTC \\| null |  |  |
| to | ISO-8601 UTC \\| null |  |  |
| rows | BoardRow[] |  |  |
| me | BoardRow |  |  |

**`BoardRow`**

| Field | Type | Required | Notes |
|---|---|---|---|
| rank | integer (int32) |  |  |
| studentId | guid |  |  |
| name | string |  |  |
| avatar | string \\| null |  |  |
| points | integer (int32) |  |  |

</details>

### `GET /api/v1/gamification/cross-family-competitions`

Cross-family competitions involving any family (gamification.cross_family_manage).

- **Auth:** Bearer token
- **Parameters:** `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `status` (query, string)
- **Responses:** `200` → `PagedResult<CompetitionDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<CompetitionDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | CompetitionDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`CompetitionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| groupId | guid \\| null |  |  |
| scope | string |  |  |
| title | string |  |  |
| description | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| status | string |  |  |
| effectiveStatus | string |  |  |
| winnerPoints | integer (int32) |  |  |
| groupIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |
| resultsPublishedAt | ISO-8601 UTC \\| null |  |  |
| joined | boolean \\| null |  |  |
| familyIds | guid[] \\| null |  |  |

</details>

### `POST /api/v1/gamification/cross-family-competitions`

Creates a cross-family competition from at least two participating families (gamification.cross_family_manage).

- **Auth:** Bearer token
- **Request body** (`application/json`): `CompetitionWrite`
- **Responses:** `201` → `CompetitionDto`, `401`, `403`

<details><summary>Models</summary>

**`CompetitionWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| title | string |  |  |
| description | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| scope | string |  |  |
| groupId | guid \\| null |  |  |
| winnerPoints | integer (int32) |  |  |
| familyIds | guid[] \\| null |  |  |
| groupIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |

**`CompetitionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| groupId | guid \\| null |  |  |
| scope | string |  |  |
| title | string |  |  |
| description | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| status | string |  |  |
| effectiveStatus | string |  |  |
| winnerPoints | integer (int32) |  |  |
| groupIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |
| resultsPublishedAt | ISO-8601 UTC \\| null |  |  |
| joined | boolean \\| null |  |  |
| familyIds | guid[] \\| null |  |  |

</details>

### `PUT /api/v1/gamification/cross-family-competitions/{id}`

Edits a cross-family competition (scope must stay crossFamily).

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `CompetitionWrite`
- **Responses:** `200` → `CompetitionDto`, `401`, `403`

<details><summary>Models</summary>

**`CompetitionWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| title | string |  |  |
| description | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| scope | string |  |  |
| groupId | guid \\| null |  |  |
| winnerPoints | integer (int32) |  |  |
| familyIds | guid[] \\| null |  |  |
| groupIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |

**`CompetitionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| groupId | guid \\| null |  |  |
| scope | string |  |  |
| title | string |  |  |
| description | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| status | string |  |  |
| effectiveStatus | string |  |  |
| winnerPoints | integer (int32) |  |  |
| groupIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |
| resultsPublishedAt | ISO-8601 UTC \\| null |  |  |
| joined | boolean \\| null |  |  |
| familyIds | guid[] \\| null |  |  |

</details>

### `DELETE /api/v1/gamification/cross-family-competitions/{id}`

Soft-deletes a cross-family competition.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/gamification/cross-family-competitions/{id}/{op}`

Publishes (draft → active) or ends/cancels/pauses/archives a cross-family competition.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required), `op` (path, string, required)
- **Responses:** `200` → `CompetitionDto`, `401`, `403`

<details><summary>Models</summary>

**`CompetitionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| groupId | guid \\| null |  |  |
| scope | string |  |  |
| title | string |  |  |
| description | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| status | string |  |  |
| effectiveStatus | string |  |  |
| winnerPoints | integer (int32) |  |  |
| groupIds | guid[] \\| null |  |  |
| extra | any \\| null |  |  |
| resultsPublishedAt | ISO-8601 UTC \\| null |  |  |
| joined | boolean \\| null |  |  |
| familyIds | guid[] \\| null |  |  |

</details>

### `POST /api/v1/gamification/cross-family-competitions/{id}/join`

A student of a participating family joins an open cross-family competition.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/gamification/cross-family-competitions/{id}/board`

Cross-family competition board: approved linked-challenge points, names and ranks only.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required), `limit` (query, integer (int32))
- **Responses:** `200` → `BoardDto`, `401`, `403`

<details><summary>Models</summary>

**`BoardDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| period | string |  |  |
| from | ISO-8601 UTC \\| null |  |  |
| to | ISO-8601 UTC \\| null |  |  |
| rows | BoardRow[] |  |  |
| me | BoardRow |  |  |

**`BoardRow`**

| Field | Type | Required | Notes |
|---|---|---|---|
| rank | integer (int32) |  |  |
| studentId | guid |  |  |
| name | string |  |  |
| avatar | string \\| null |  |  |
| points | integer (int32) |  |  |

</details>

### `POST /api/v1/gamification/cross-family-competitions/{id}/publish-results`

Awards prizes to a cross-family competition's top students once (each in their own family ledger).

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `PublishResultsDto`, `401`, `403`

<details><summary>Models</summary>

**`PublishResultsDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| awarded | integer (int32) |  |  |

</details>

---

## Home

### `GET /api/v1/families/{familyId}/home/me`

The published home as the student sees it, plus live numbers (balance, points, open challenges/competitions, unread notifications, next 3 events). Students only.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `StudentHomeDto`, `401`, `403`

<details><summary>Models</summary>

**`StudentHomeDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| sections | any |  |  |
| balance | integer (int32) |  |  |
| pointsTotal | integer (int32) |  |  |
| activeChallenges | integer (int32) |  |  |
| activeCompetitions | integer (int32) |  |  |
| unreadNotifications | integer (int32) |  |  |
| upcomingEvents | EventDto[] |  |  |
| nextSessionAt | ISO-8601 UTC \\| null |  |  |
| nextSessionTitle | string \\| null |  |  |
| nextSessionTitleEn | string \\| null |  |  |

**`EventDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| title | string |  |  |
| description | string \\| null |  |  |
| location | string \\| null |  |  |
| image | string \\| null |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC \\| null |  |  |
| capacity | integer (int32) \\| null |  |  |
| published | boolean |  |  |
| registered | integer (int32) |  |  |
| registeredByMe | boolean |  |  |
| archived | boolean |  |  |
| attended | integer (int32) |  |  |
| titleEn | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |
| locationEn | string \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/home/draft`

The editable draft (home_page.view). Created from the published version on first access.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `HomeConfigDto`, `401`, `403`

<details><summary>Models</summary>

**`HomeConfigDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| familyId | guid |  |  |
| status | string |  |  |
| sections | any |  |  |
| publishedAt | ISO-8601 UTC \\| null |  |  |
| updatedAt | ISO-8601 UTC |  |  |

</details>

### `PUT /api/v1/families/{familyId}/home/draft`

Saves the draft (home_page.edit). Not visible to students until published.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `HomeWrite`
- **Responses:** `200` → `HomeConfigDto`, `401`, `403`

<details><summary>Models</summary>

**`HomeWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| sections | any |  |  |

**`HomeConfigDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| familyId | guid |  |  |
| status | string |  |  |
| sections | any |  |  |
| publishedAt | ISO-8601 UTC \\| null |  |  |
| updatedAt | ISO-8601 UTC |  |  |

</details>

### `POST /api/v1/families/{familyId}/home/publish`

Publishes the draft (home_page.publish): replaces the live version and stores a history entry.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `HomeConfigDto`, `401`, `403`

<details><summary>Models</summary>

**`HomeConfigDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| familyId | guid |  |  |
| status | string |  |  |
| sections | any |  |  |
| publishedAt | ISO-8601 UTC \\| null |  |  |
| updatedAt | ISO-8601 UTC |  |  |

</details>

### `GET /api/v1/families/{familyId}/home/history`

Publication history, newest first (home_page.view_audit).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean)
- **Responses:** `200` → `PagedResult<HomeHistoryDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<HomeHistoryDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | HomeHistoryDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`HomeHistoryDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| publishedAt | ISO-8601 UTC |  |  |
| publishedBy | guid |  |  |
| sections | any \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/home/history/{id}/restore`

Restores a history entry into the draft (home_page.edit); publish afterwards to make it live.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200` → `HomeConfigDto`, `401`, `403`

<details><summary>Models</summary>

**`HomeConfigDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| familyId | guid |  |  |
| status | string |  |  |
| sections | any |  |  |
| publishedAt | ISO-8601 UTC \\| null |  |  |
| updatedAt | ISO-8601 UTC |  |  |

</details>

### `GET /api/v1/families/{familyId}/home/history/{id}`

One history entry with its layout (home_page.view_audit) for previewing.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200` → `HomeHistoryDto`, `401`, `403`

<details><summary>Models</summary>

**`HomeHistoryDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| publishedAt | ISO-8601 UTC |  |  |
| publishedBy | guid |  |  |
| sections | any \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/home/workflow`

Approval-workflow state of the draft: status, step, who submitted, review notes, scheduled time.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `HomeWorkflowDto`, `401`, `403`

<details><summary>Models</summary>

**`HomeWorkflowDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| status | string |  |  |
| step | integer (int32) |  |  |
| submittedBy | string \\| null |  |  |
| notes | HomeNoteDto[] |  |  |
| scheduledAt | ISO-8601 UTC \\| null |  |  |

**`HomeNoteDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| byId | string |  |  |
| at | ISO-8601 UTC |  |  |
| decision | string |  |  |
| text | string |  |  |

</details>

### `POST /api/v1/families/{familyId}/home/submit`

Submits the draft for review (home_page.submit).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `HomeWorkflowDto`, `401`, `403`

<details><summary>Models</summary>

**`HomeWorkflowDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| status | string |  |  |
| step | integer (int32) |  |  |
| submittedBy | string \\| null |  |  |
| notes | HomeNoteDto[] |  |  |
| scheduledAt | ISO-8601 UTC \\| null |  |  |

**`HomeNoteDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| byId | string |  |  |
| at | ISO-8601 UTC |  |  |
| decision | string |  |  |
| text | string |  |  |

</details>

### `POST /api/v1/families/{familyId}/home/review`

Review step: approve | reject | requestChanges (home_page.review; not your own submission).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `HomeReviewWrite`
- **Responses:** `200` → `HomeWorkflowDto`, `401`, `403`

<details><summary>Models</summary>

**`HomeReviewWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| decision | string |  |  |
| comment | string \\| null |  |  |

**`HomeWorkflowDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| status | string |  |  |
| step | integer (int32) |  |  |
| submittedBy | string \\| null |  |  |
| notes | HomeNoteDto[] |  |  |
| scheduledAt | ISO-8601 UTC \\| null |  |  |

**`HomeNoteDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| byId | string |  |  |
| at | ISO-8601 UTC |  |  |
| decision | string |  |  |
| text | string |  |  |

</details>

### `POST /api/v1/families/{familyId}/home/schedule`

Publishes the draft now, or at a future instant (home_page.publish / schedule).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `HomePublishWrite`
- **Responses:** `200` → `HomeWorkflowDto`, `401`, `403`

<details><summary>Models</summary>

**`HomePublishWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| at | ISO-8601 UTC \\| null |  |  |

**`HomeWorkflowDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| status | string |  |  |
| step | integer (int32) |  |  |
| submittedBy | string \\| null |  |  |
| notes | HomeNoteDto[] |  |  |
| scheduledAt | ISO-8601 UTC \\| null |  |  |

**`HomeNoteDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| byId | string |  |  |
| at | ISO-8601 UTC |  |  |
| decision | string |  |  |
| text | string |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/home/schedule`

Cancels a waiting scheduled publish.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `HomeWorkflowDto`, `401`, `403`

<details><summary>Models</summary>

**`HomeWorkflowDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| status | string |  |  |
| step | integer (int32) |  |  |
| submittedBy | string \\| null |  |  |
| notes | HomeNoteDto[] |  |  |
| scheduledAt | ISO-8601 UTC \\| null |  |  |

**`HomeNoteDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| byId | string |  |  |
| at | ISO-8601 UTC |  |  |
| decision | string |  |  |
| text | string |  |  |

</details>

### `POST /api/v1/families/{familyId}/home/unpublish`

Takes the live layout down (home_page.publish); the draft stays.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `HomeWorkflowDto`, `401`, `403`

<details><summary>Models</summary>

**`HomeWorkflowDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| status | string |  |  |
| step | integer (int32) |  |  |
| submittedBy | string \\| null |  |  |
| notes | HomeNoteDto[] |  |  |
| scheduledAt | ISO-8601 UTC \\| null |  |  |

**`HomeNoteDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| byId | string |  |  |
| at | ISO-8601 UTC |  |  |
| decision | string |  |  |
| text | string |  |  |

</details>

### `POST /api/v1/families/{familyId}/home/reset`

Replaces the draft with the family's shipped default layout (edit + manage_layout).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `HomeConfigDto`, `401`, `403`

<details><summary>Models</summary>

**`HomeConfigDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| familyId | guid |  |  |
| status | string |  |  |
| sections | any |  |  |
| publishedAt | ISO-8601 UTC \\| null |  |  |
| updatedAt | ISO-8601 UTC |  |  |

</details>

### `POST /api/v1/families/{familyId}/home/copy-from/{fromFamilyId}`

Admin: copies another family's live layout into this family's draft (nothing goes live).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `fromFamilyId` (path, guid, required)
- **Responses:** `200` → `HomeConfigDto`, `401`, `403`

<details><summary>Models</summary>

**`HomeConfigDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| familyId | guid |  |  |
| status | string |  |  |
| sections | any |  |  |
| publishedAt | ISO-8601 UTC \\| null |  |  |
| updatedAt | ISO-8601 UTC |  |  |

</details>

---

## HomeResolve

### `GET /api/v1/home/options`

Items that can be featured: source = posts | events | users | families (the caller's family; the administrator sees all).

- **Auth:** Bearer token
- **Parameters:** `source` (query, string)
- **Responses:** `200` → `HomeRefOptionDto[]`, `401`, `403`

<details><summary>Models</summary>

**`HomeRefOptionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | string |  |  |
| label | string |  |  |
| subtitle | string |  |  |

</details>

### `GET /api/v1/home/resolve`

- **Auth:** Bearer token
- **Parameters:** `source` (query, string), `refId` (query, string)
- **Responses:** `200` → `HomeResolvedDto`, `401`, `403`

<details><summary>Models</summary>

**`HomeResolvedDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| title | string |  |  |
| subtitle | string |  |  |
| image | string \\| null |  |  |
| route | string \\| null |  |  |

</details>

---

## HotCampaign

### `GET /api/v1/hot-campaigns/floating`

What the Home Screen floats for the caller right now (+ teaser, linger and the next change instant).

- **Auth:** Bearer token
- **Responses:** `200` → `object`, `401`, `403`

### `GET /api/v1/hot-campaigns/{id}/view`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `POST /api/v1/hot-campaigns/{id}/track`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `HotTrackRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`HotTrackRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| event | string |  |  |

</details>

### `GET /api/v1/hot-campaigns`

- **Auth:** Bearer token
- **Parameters:** `familyId` (query, guid)
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

### `GET /api/v1/hot-campaigns/families/{familyId}/base-wheels`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

### `PUT /api/v1/hot-campaigns/{id}`

Creates or updates (the client supplies the id of a new campaign).

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `object`
- **Responses:** `200` → `object`, `401`, `403`

### `DELETE /api/v1/hot-campaigns/{id}`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `PUT /api/v1/hot-campaigns/{id}/lifecycle`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `HotLifecycleRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`HotLifecycleRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| lifecycle | string |  |  |

</details>

### `PUT /api/v1/hot-campaigns/{id}/enabled`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `HotEnabledRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`HotEnabledRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| enabled | boolean |  |  |

</details>

### `GET /api/v1/hot-campaigns/{id}/analytics`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

---

## Interaction

### `GET /api/v1/families/{familyId}/community/interaction/settings`

The family's interaction switches and reaction catalogue (defaults when never saved).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `PUT /api/v1/families/{familyId}/community/interaction/settings`

Saves them (community.manage_settings; changing grantRoles is admin only).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `object`
- **Responses:** `200` → `object`, `401`, `403`

### `GET /api/v1/families/{familyId}/community/publish-state`

Per student: effective community / reels / profile publishing and whether they have their own record (staff management view).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `PublishStateDto[]`, `401`, `403`

<details><summary>Models</summary>

**`PublishStateDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| studentId | guid |  |  |
| name | string |  |  |
| community | boolean |  |  |
| reels | boolean |  |  |
| profileContent | boolean |  |  |
| explicit | boolean |  |  |

</details>

### `GET /api/v1/families/{familyId}/community/publish-self`

The signed-in student's own effective Community/Reels publishing switches, for hiding unavailable create controls.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `OwnPublishingDto`, `401`, `403`

<details><summary>Models</summary>

**`OwnPublishingDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| community | boolean |  |  |
| reels | boolean |  |  |

</details>

### `PUT /api/v1/families/{familyId}/community/publish-state/{studentId}`

Sets any of community / reels / profileContent for one student.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `studentId` (path, guid, required)
- **Request body** (`application/json`): `PublishSet`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`PublishSet`**

| Field | Type | Required | Notes |
|---|---|---|---|
| community | boolean \\| null |  |  |
| reels | boolean \\| null |  |  |
| profileContent | boolean \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/community/publish-default`

The family-wide default (applies to students without their own record).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `PUT /api/v1/families/{familyId}/community/publish-default`

Sets the family default (admin or secretary).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `PublishSet`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`PublishSet`**

| Field | Type | Required | Notes |
|---|---|---|---|
| community | boolean \\| null |  |  |
| reels | boolean \\| null |  |  |
| profileContent | boolean \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/community/publish-audit`

Who changed which publishing switch, newest first.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `PublishAuditDto[]`, `401`, `403`

<details><summary>Models</summary>

**`PublishAuditDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| studentId | string |  |  |
| familyId | guid |  |  |
| permission | string |  |  |
| previous | boolean |  |  |
| next | boolean |  |  |
| byId | guid |  |  |
| scope | string |  |  |
| at | ISO-8601 UTC |  |  |

</details>

### `PUT /api/v1/families/{familyId}/community/interaction/{kind}/{contentId}/reaction`

Sets (or clears with null) the caller's reaction on a post.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `kind` (path, string, required), `contentId` (path, guid, required)
- **Request body** (`application/json`): `ReactionWrite`
- **Responses:** `200` → `ReactionState`, `401`, `403`

<details><summary>Models</summary>

**`ReactionWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| reaction | string \\| null |  |  |

**`ReactionState`**

| Field | Type | Required | Notes |
|---|---|---|---|
| likes | integer (int32) |  |  |
| likedByMe | boolean |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/community/interaction/{kind}/{contentId}/reaction`

Removes the caller's reaction.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `kind` (path, string, required), `contentId` (path, guid, required)
- **Responses:** `200` → `ReactionState`, `401`, `403`

<details><summary>Models</summary>

**`ReactionState`**

| Field | Type | Required | Notes |
|---|---|---|---|
| likes | integer (int32) |  |  |
| likedByMe | boolean |  |  |

</details>

### `POST /api/v1/families/{familyId}/community/interaction/{kind}/{contentId}/save`

Saves or un-saves the item for the caller; returns the new state.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `kind` (path, string, required), `contentId` (path, guid, required)
- **Responses:** `200` → `SaveState`, `401`, `403`

<details><summary>Models</summary>

**`SaveState`**

| Field | Type | Required | Notes |
|---|---|---|---|
| saved | boolean |  |  |

</details>

### `POST /api/v1/families/{familyId}/community/interaction/{kind}/{contentId}/share`

Counts one share of a post/reel (kind community|reel) and returns the new total.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `kind` (path, string, required), `contentId` (path, guid, required)
- **Responses:** `200` → `ShareState`, `401`, `403`

<details><summary>Models</summary>

**`ShareState`**

| Field | Type | Required | Notes |
|---|---|---|---|
| shares | integer (int32) |  |  |

</details>

### `GET /api/v1/families/{familyId}/community/interaction/saved`

The caller's saved items (own only), newest first.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `kind` (query, string)
- **Responses:** `200` → `SavedDto[]`, `401`, `403`

<details><summary>Models</summary>

**`SavedDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| kind | string |  |  |
| contentId | guid |  |  |
| savedAt | ISO-8601 UTC |  |  |

</details>

### `GET /api/v1/families/{familyId}/community/interaction/{kind}/{contentId}/comment-choices`

The predefined comments offered on this item (active categories of its scope with at least one active comment).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `kind` (path, string, required), `contentId` (path, guid, required)
- **Responses:** `200` → `ChoicesDto[]`, `401`, `403`

<details><summary>Models</summary>

**`ChoicesDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| category | CommentCategoryDto |  |  |
| comments | CommentTemplateDto[] |  |  |

**`CommentCategoryDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| emoji | string |  |  |
| displayOrder | integer (int32) |  |  |
| isActive | boolean |  |  |
| availabilityScope | string |  |  |

**`CommentTemplateDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| categoryId | guid |  |  |
| textAr | string |  |  |
| textEn | string |  |  |
| emoji | string |  |  |
| displayOrder | integer (int32) |  |  |
| isActive | boolean |  |  |

</details>

### `POST /api/v1/families/{familyId}/community/interaction/{kind}/{contentId}/comments/predefined`

Posts a predefined comment and may mention one accepted friend.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `kind` (path, string, required), `contentId` (path, guid, required)
- **Request body** (`application/json`): `PredefinedWrite`
- **Responses:** `201` → `CommentDto`, `401`, `403`

<details><summary>Models</summary>

**`PredefinedWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| templateId | guid |  |  |
| mentionUserId | guid \\| null |  |  |

**`CommentDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| postId | guid |  |  |
| authorId | guid |  |  |
| authorName | string |  |  |
| parentId | guid \\| null |  |  |
| text | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| canDelete | boolean |  |  |
| textAr | string \\| null |  |  |
| textEn | string \\| null |  |  |
| predefinedId | guid \\| null |  |  |
| likes | integer (int32) |  |  |
| likedByMe | boolean |  |  |
| authorRole | string \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/community/comment-categories`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `CommentCategoryDto[]`, `401`, `403`

<details><summary>Models</summary>

**`CommentCategoryDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| emoji | string |  |  |
| displayOrder | integer (int32) |  |  |
| isActive | boolean |  |  |
| availabilityScope | string |  |  |

</details>

### `POST /api/v1/families/{familyId}/community/comment-categories`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `CommentCategoryWrite`
- **Responses:** `200` → `CommentCategoryDto`, `401`, `403`

<details><summary>Models</summary>

**`CommentCategoryWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| nameAr | string \\| null |  |  |
| nameEn | string \\| null |  |  |
| emoji | string \\| null |  |  |
| isActive | boolean |  |  |
| availabilityScope | string |  |  |

**`CommentCategoryDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| emoji | string |  |  |
| displayOrder | integer (int32) |  |  |
| isActive | boolean |  |  |
| availabilityScope | string |  |  |

</details>

### `PUT /api/v1/families/{familyId}/community/comment-categories/{id}`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `CommentCategoryWrite`
- **Responses:** `200` → `CommentCategoryDto`, `401`, `403`

<details><summary>Models</summary>

**`CommentCategoryWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| nameAr | string \\| null |  |  |
| nameEn | string \\| null |  |  |
| emoji | string \\| null |  |  |
| isActive | boolean |  |  |
| availabilityScope | string |  |  |

**`CommentCategoryDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| emoji | string |  |  |
| displayOrder | integer (int32) |  |  |
| isActive | boolean |  |  |
| availabilityScope | string |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/community/comment-categories/{id}`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `PUT /api/v1/families/{familyId}/community/comment-categories/order`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `guid[]`
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/families/{familyId}/community/comment-templates`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `CommentTemplateDto[]`, `401`, `403`

<details><summary>Models</summary>

**`CommentTemplateDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| categoryId | guid |  |  |
| textAr | string |  |  |
| textEn | string |  |  |
| emoji | string |  |  |
| displayOrder | integer (int32) |  |  |
| isActive | boolean |  |  |

</details>

### `POST /api/v1/families/{familyId}/community/comment-templates`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `CommentTemplateWrite`
- **Responses:** `200` → `CommentTemplateDto`, `401`, `403`

<details><summary>Models</summary>

**`CommentTemplateWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| categoryId | guid |  |  |
| textAr | string \\| null |  |  |
| textEn | string \\| null |  |  |
| emoji | string \\| null |  |  |
| isActive | boolean |  |  |

**`CommentTemplateDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| categoryId | guid |  |  |
| textAr | string |  |  |
| textEn | string |  |  |
| emoji | string |  |  |
| displayOrder | integer (int32) |  |  |
| isActive | boolean |  |  |

</details>

### `PUT /api/v1/families/{familyId}/community/comment-templates/{id}`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `CommentTemplateWrite`
- **Responses:** `200` → `CommentTemplateDto`, `401`, `403`

<details><summary>Models</summary>

**`CommentTemplateWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| categoryId | guid |  |  |
| textAr | string \\| null |  |  |
| textEn | string \\| null |  |  |
| emoji | string \\| null |  |  |
| isActive | boolean |  |  |

**`CommentTemplateDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| categoryId | guid |  |  |
| textAr | string |  |  |
| textEn | string |  |  |
| emoji | string |  |  |
| displayOrder | integer (int32) |  |  |
| isActive | boolean |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/community/comment-templates/{id}`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `PUT /api/v1/families/{familyId}/community/comment-categories/{categoryId}/templates/order`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `categoryId` (path, guid, required)
- **Request body** (`application/json`): `guid[]`
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/families/{familyId}/community/comment-preview`

What a student would see for this kind right now.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `kind` (query, string)
- **Responses:** `200` → `ChoicesDto[]`, `401`, `403`

<details><summary>Models</summary>

**`ChoicesDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| category | CommentCategoryDto |  |  |
| comments | CommentTemplateDto[] |  |  |

**`CommentCategoryDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| emoji | string |  |  |
| displayOrder | integer (int32) |  |  |
| isActive | boolean |  |  |
| availabilityScope | string |  |  |

**`CommentTemplateDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| categoryId | guid |  |  |
| textAr | string |  |  |
| textEn | string |  |  |
| emoji | string |  |  |
| displayOrder | integer (int32) |  |  |
| isActive | boolean |  |  |

</details>

---

## LegalConsent

### `GET /api/v1/legal/consents/me`

- **Auth:** Bearer token
- **Responses:** `200` → `LegalConsentStatusDto`, `401`, `403`

<details><summary>Models</summary>

**`LegalConsentStatusDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| currentVersion | string |  |  |
| consents | LegalConsentItemDto[] |  |  |
| isCurrent | boolean |  |  |

**`LegalConsentItemDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| documentKey | string |  |  |
| version | string |  |  |
| acceptedAt | ISO-8601 UTC |  |  |
| source | string |  |  |
| isCurrent | boolean |  |  |

</details>

### `DELETE /api/v1/legal/consents/me`

- **Auth:** Bearer token
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/legal/consents`

- **Auth:** Bearer token
- **Request body** (`application/json`): `LegalConsentWrite`
- **Responses:** `200` → `LegalConsentStatusDto`, `401`, `403`

<details><summary>Models</summary>

**`LegalConsentWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| version | string | yes |  |
| guardianName | string \\| null |  |  |
| guardianPhone | string \\| null |  |  |

**`LegalConsentStatusDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| currentVersion | string |  |  |
| consents | LegalConsentItemDto[] |  |  |
| isCurrent | boolean |  |  |

**`LegalConsentItemDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| documentKey | string |  |  |
| version | string |  |  |
| acceptedAt | ISO-8601 UTC |  |  |
| source | string |  |  |
| isCurrent | boolean |  |  |

</details>

---

## Media

### `POST /api/v1/media`

Uploads one file (form field `file`; optional `familyId`). Limits: images 5 MB, videos 50 MB (configurable under Storage). Students may upload images/videos only into their own family. Rate limited (policy "write").

- **Auth:** Bearer token
- **Request body** (`multipart/form-data`): `object`
- **Responses:** `201` → `MediaDto`, `401`, `403`

<details><summary>Models</summary>

**`MediaDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| url | string |  |  |
| fileName | string |  |  |
| contentType | string |  |  |
| size | integer (int64) |  |  |
| kind | string |  |  |

</details>

### `GET /api/v1/media`

The caller's uploads (admins: all; filter familyId).

- **Auth:** Bearer token
- **Parameters:** `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `familyId` (query, guid)
- **Responses:** `200` → `PagedResult<MediaDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<MediaDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | MediaDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`MediaDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| url | string |  |  |
| fileName | string |  |  |
| contentType | string |  |  |
| size | integer (int64) |  |  |
| kind | string |  |  |

</details>

### `DELETE /api/v1/media/{id}`

Deletes an upload: the owner, or media.delete in its family. Removes the file.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

---

## Notifications

### `GET /api/v1/notifications`

The caller's notifications, newest first. Filter: unread=true.

- **Auth:** Bearer token
- **Parameters:** `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `unread` (query, boolean)
- **Responses:** `200` → `PagedResult<NotificationDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<NotificationDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | NotificationDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`NotificationDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| title | string |  |  |
| body | string |  |  |
| type | string |  |  |
| link | string \\| null |  |  |
| read | boolean |  |  |
| createdAt | ISO-8601 UTC |  |  |
| titleEn | string \\| null |  |  |
| bodyEn | string \\| null |  |  |

</details>

### `GET /api/v1/notifications/unread-count`

Unread count (badge).

- **Auth:** Bearer token
- **Responses:** `200` → `UnreadDto`, `401`, `403`

<details><summary>Models</summary>

**`UnreadDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| unread | integer (int32) |  |  |

</details>

### `POST /api/v1/notifications/{id}/read`

Marks one notification as read (only the caller's own; others → 404).

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/notifications/read-all`

Marks all as read.

- **Auth:** Bearer token
- **Responses:** `200`, `401`, `403`

### `DELETE /api/v1/notifications/{id}`

Deletes (soft) one of the caller's notifications.

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `PUT /api/v1/notifications/device-token`

Registers/refreshes the device push token of the caller (upsert by token; a token moves to the current user).

- **Auth:** Bearer token
- **Request body** (`application/json`): `DeviceTokenWrite`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`DeviceTokenWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| token | string |  |  |
| platform | string |  |  |

</details>

### `DELETE /api/v1/notifications/device-token`

Legacy query-string removal endpoint; prefer POST device-token/remove to avoid putting tokens in URLs.

- **Auth:** Bearer token
- **Parameters:** `token` (query, string, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/notifications/device-token/remove`

Unregisters a push token using a JSON body so tokens do not appear in URLs or access logs.

- **Auth:** Bearer token
- **Request body** (`application/json`): `DeviceTokenDeleteWrite`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`DeviceTokenDeleteWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| token | string |  |  |

</details>

---

## Onboarding

### `GET /api/v1/onboarding`

The published config, or 204 when none was published (the app then uses its built-in pages).

- **Auth:** Public
- **Responses:** `200`

### `GET /api/v1/onboarding/draft`

The draft (or the published copy when there is no draft) and whether the draft differs from the published one. 204 when nothing exists.

- **Auth:** Bearer token
- **Responses:** `200`, `401`, `403`

### `PUT /api/v1/onboarding/draft`

- **Auth:** Bearer token
- **Request body** (`application/json`): `any`
- **Responses:** `200` → `OnboardingDraftDto`, `401`, `403`

<details><summary>Models</summary>

**`OnboardingDraftDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| config | any |  |  |
| hasChanges | boolean |  |  |

</details>

### `DELETE /api/v1/onboarding/draft`

- **Auth:** Bearer token
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/onboarding/publish`

- **Auth:** Bearer token
- **Responses:** `200` → `any`, `401`, `403`

### `POST /api/v1/onboarding/reset`

- **Auth:** Bearer token
- **Responses:** `200`, `401`, `403`

---

## Org

### `GET /api/v1/families`

Families visible to the caller (admin: all; others: the families they belong to). Paginated, searchable by name, sortable by name|createdAt.

- **Auth:** Bearer token
- **Parameters:** `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean)
- **Responses:** `200` → `PagedResult<FamilyDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<FamilyDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | FamilyDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`FamilyDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| description | string |  |  |
| tagline | string |  |  |
| logo | string \\| null |  |  |
| enabled | boolean |  |  |
| stats | FamilyStatsDto |  |  |
| nameEn | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |
| taglineEn | string \\| null |  |  |

**`FamilyStatsDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| secretaries | integer (int32) |  |  |
| assistants | integer (int32) |  |  |
| servants | integer (int32) |  |  |
| students | integer (int32) |  |  |
| classes | integer (int32) |  |  |
| points | integer (int32) |  |  |
| attendanceRate | number (double) \\| null |  |  |

</details>

### `POST /api/v1/families`

Creates a family (permission families.create).

- **Auth:** Bearer token
- **Request body** (`application/json`): `FamilyWrite`
- **Responses:** `201` → `FamilyDto`, `401`, `403`

<details><summary>Models</summary>

**`FamilyWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| name | string |  |  |
| description | string \\| null |  |  |
| tagline | string \\| null |  |  |
| logo | string \\| null |  |  |
| enabled | boolean |  |  |
| nameEn | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |
| taglineEn | string \\| null |  |  |

**`FamilyDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| description | string |  |  |
| tagline | string |  |  |
| logo | string \\| null |  |  |
| enabled | boolean |  |  |
| stats | FamilyStatsDto |  |  |
| nameEn | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |
| taglineEn | string \\| null |  |  |

**`FamilyStatsDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| secretaries | integer (int32) |  |  |
| assistants | integer (int32) |  |  |
| servants | integer (int32) |  |  |
| students | integer (int32) |  |  |
| classes | integer (int32) |  |  |
| points | integer (int32) |  |  |
| attendanceRate | number (double) \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}`

One family with live statistics (members by role, groups, points, attendance rate).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `FamilyDto`, `401`, `403`

<details><summary>Models</summary>

**`FamilyDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| description | string |  |  |
| tagline | string |  |  |
| logo | string \\| null |  |  |
| enabled | boolean |  |  |
| stats | FamilyStatsDto |  |  |
| nameEn | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |
| taglineEn | string \\| null |  |  |

**`FamilyStatsDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| secretaries | integer (int32) |  |  |
| assistants | integer (int32) |  |  |
| servants | integer (int32) |  |  |
| students | integer (int32) |  |  |
| classes | integer (int32) |  |  |
| points | integer (int32) |  |  |
| attendanceRate | number (double) \\| null |  |  |

</details>

### `PUT /api/v1/families/{familyId}`

Updates a family (permission families.edit, inside the caller's families).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `FamilyWrite`
- **Responses:** `200` → `FamilyDto`, `401`, `403`

<details><summary>Models</summary>

**`FamilyWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| name | string |  |  |
| description | string \\| null |  |  |
| tagline | string \\| null |  |  |
| logo | string \\| null |  |  |
| enabled | boolean |  |  |
| nameEn | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |
| taglineEn | string \\| null |  |  |

**`FamilyDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| description | string |  |  |
| tagline | string |  |  |
| logo | string \\| null |  |  |
| enabled | boolean |  |  |
| stats | FamilyStatsDto |  |  |
| nameEn | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |
| taglineEn | string \\| null |  |  |

**`FamilyStatsDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| secretaries | integer (int32) |  |  |
| assistants | integer (int32) |  |  |
| servants | integer (int32) |  |  |
| students | integer (int32) |  |  |
| classes | integer (int32) |  |  |
| points | integer (int32) |  |  |
| attendanceRate | number (double) \\| null |  |  |

</details>

### `DELETE /api/v1/families/{familyId}`

Soft-deletes a family. Rejected with 409 while it still has stages or members.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/families/{familyId}/members`

Adds an existing user to a family with a family role (permission families.manage_members).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `FamilyMemberRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`FamilyMemberRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| userId | guid |  |  |
| role | string |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/members/{userId}`

Removes a user from a family and ends their group assignments in it (permission families.manage_members).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `userId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/families/{familyId}/members/{userId}/move`

Moves a user to another family (both need families.manage_members); their group assignments in the old family end.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `userId` (path, guid, required)
- **Request body** (`application/json`): `MoveMemberRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`MoveMemberRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| toFamilyId | guid |  |  |

</details>

### `GET /api/v1/families/{familyId}/stages`

Stages of a family ordered by `order`.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `StageDto[]`, `401`, `403`

<details><summary>Models</summary>

**`StageDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| name | string |  |  |
| order | integer (int32) |  |  |
| status | string |  |  |
| nameEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/stages`

Creates a stage (permission org.manage_stages).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `StageWrite`
- **Responses:** `201` → `StageDto`, `401`, `403`

<details><summary>Models</summary>

**`StageWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| name | string |  |  |
| order | integer (int32) |  |  |
| nameEn | string \\| null |  |  |

**`StageDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| name | string |  |  |
| order | integer (int32) |  |  |
| status | string |  |  |
| nameEn | string \\| null |  |  |

</details>

### `PUT /api/v1/families/{familyId}/stages/{stageId}`

Renames/reorders a stage.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `stageId` (path, guid, required)
- **Request body** (`application/json`): `StageWrite`
- **Responses:** `200` → `StageDto`, `401`, `403`

<details><summary>Models</summary>

**`StageWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| name | string |  |  |
| order | integer (int32) |  |  |
| nameEn | string \\| null |  |  |

**`StageDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| name | string |  |  |
| order | integer (int32) |  |  |
| status | string |  |  |
| nameEn | string \\| null |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/stages/{stageId}`

Soft-deletes a stage; 409 if it still has groups.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `stageId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/families/{familyId}/groups`

Groups of a family the caller may see (servants/assistants: their own groups; secretary/admin: all). Optional stageId filter, paginated.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `stageId` (query, guid)
- **Responses:** `200` → `PagedResult<GroupDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<GroupDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | GroupDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`GroupDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| stageId | guid |  |  |
| name | string |  |  |
| order | integer (int32) |  |  |
| studentCount | integer (int32) |  |  |
| status | string |  |  |
| nameEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/groups`

Creates a group inside a stage (permission org.manage_groups).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `GroupWrite`
- **Responses:** `201` → `GroupDto`, `401`, `403`

<details><summary>Models</summary>

**`GroupWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| stageId | guid |  |  |
| name | string |  |  |
| order | integer (int32) |  |  |
| nameEn | string \\| null |  |  |

**`GroupDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| stageId | guid |  |  |
| name | string |  |  |
| order | integer (int32) |  |  |
| studentCount | integer (int32) |  |  |
| status | string |  |  |
| nameEn | string \\| null |  |  |

</details>

### `PUT /api/v1/families/{familyId}/groups/{groupId}`

Updates a group (name/order/stage).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `groupId` (path, guid, required)
- **Request body** (`application/json`): `GroupWrite`
- **Responses:** `200` → `GroupDto`, `401`, `403`

<details><summary>Models</summary>

**`GroupWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| stageId | guid |  |  |
| name | string |  |  |
| order | integer (int32) |  |  |
| nameEn | string \\| null |  |  |

**`GroupDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| stageId | guid |  |  |
| name | string |  |  |
| order | integer (int32) |  |  |
| studentCount | integer (int32) |  |  |
| status | string |  |  |
| nameEn | string \\| null |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/groups/{groupId}`

Soft-deletes a group; 409 while it has active students.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `groupId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/families/{familyId}/groups/{groupId}/members`

Members (students, servants, assistants) of a group in the caller's scope. Paginated.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `groupId` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `role` (query, string)
- **Responses:** `200` → `PagedResult<MemberDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<MemberDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | MemberDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`MemberDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| userId | guid |  |  |
| name | string |  |  |
| role | string |  |  |
| avatar | string \\| null |  |  |
| isLeader | boolean |  |  |
| servantId | guid \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/groups/{groupId}/members`

Places a user in a group. A student can be in one group at a time (the previous placement is closed). Permission org.assign_students / assign_servants / assign_assistants.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `groupId` (path, guid, required)
- **Request body** (`application/json`): `AssignRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`AssignRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| userId | guid |  |  |
| role | string |  |  |
| isLeader | boolean |  |  |
| servantId | guid \\| null |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/groups/{groupId}/members/{userId}`

Ends a user's placement in a group.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `groupId` (path, guid, required), `userId` (path, guid, required), `moveStudentsTo` (query, guid)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/families/{familyId}/stages/{stageId}/assistants/{assistantId}`

Assigns an assistant secretary to an academic year. Multiple assistants may cover the same year.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `stageId` (path, guid, required), `assistantId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `DELETE /api/v1/families/{familyId}/stages/{stageId}/assistants/{assistantId}`

Ends an assistant secretary's academic-year assignment.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `stageId` (path, guid, required), `assistantId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/families/{familyId}/org/tree`

Whole organisation tree of a family (stages → groups with counts) for the dashboard.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `OrgTreeStage[]`, `401`, `403`

<details><summary>Models</summary>

**`OrgTreeStage`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| groups | OrgTreeGroup[] |  |  |
| nameEn | string \\| null |  |  |

**`OrgTreeGroup`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| students | integer (int32) |  |  |
| servants | integer (int32) |  |  |
| nameEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/stages/{stageId}/status`

Sets a stage active, inactive or archived (org.manage_stages). New groups need an active stage.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `stageId` (path, guid, required)
- **Request body** (`application/json`): `OrgStatusWrite`
- **Responses:** `200` → `StageDto`, `401`, `403`

<details><summary>Models</summary>

**`OrgStatusWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| status | string |  |  |

**`StageDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| name | string |  |  |
| order | integer (int32) |  |  |
| status | string |  |  |
| nameEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/groups/{groupId}/status`

Sets a group active, inactive or archived (org.manage_groups). Nobody can be placed in a group that is not active.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `groupId` (path, guid, required)
- **Request body** (`application/json`): `OrgStatusWrite`
- **Responses:** `200` → `GroupDto`, `401`, `403`

<details><summary>Models</summary>

**`OrgStatusWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| status | string |  |  |

**`GroupDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| stageId | guid |  |  |
| name | string |  |  |
| order | integer (int32) |  |  |
| studentCount | integer (int32) |  |  |
| status | string |  |  |
| nameEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/groups/{groupId}/members/{userId}/move`

Moves a servant to another group, optionally with the students linked to him.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `groupId` (path, guid, required), `userId` (path, guid, required)
- **Request body** (`application/json`): `MoveServantRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`MoveServantRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| toGroupId | guid |  |  |
| withStudents | boolean |  |  |

</details>

### `POST /api/v1/org/announce`

Announcement to an audience: all | family:{id} | stage:{id} | group:{id}. Returns how many people were notified.

- **Auth:** Bearer token
- **Request body** (`application/json`): `AnnounceRequest`
- **Responses:** `200` → `AnnounceResult`, `401`, `403`

<details><summary>Models</summary>

**`AnnounceRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| audience | string |  |  |
| title | string |  |  |
| body | string |  |  |
| titleEn | string \\| null |  |  |
| bodyEn | string \\| null |  |  |

**`AnnounceResult`**

| Field | Type | Required | Notes |
|---|---|---|---|
| reached | integer (int32) |  |  |

</details>

### `GET /api/v1/org/audit`

Organisation audit trail (org.view_audit); without familyId it is the whole system and admin only.

- **Auth:** Bearer token
- **Parameters:** `familyId` (query, guid)
- **Responses:** `200` → `OrgAuditDto[]`, `401`, `403`

<details><summary>Models</summary>

**`OrgAuditDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| at | ISO-8601 UTC |  |  |
| actorId | guid \\| null |  |  |
| action | string |  |  |
| familyId | guid \\| null |  |  |
| targetId | string \\| null |  |  |
| detail | string |  |  |

</details>

### `GET /api/v1/org/me/placement`

The caller's own place in the hierarchy (family, stage, group, servant, assistants); 204 when not placed.

- **Auth:** Bearer token
- **Responses:** `200` → `PlacementDto`, `401`, `403`

<details><summary>Models</summary>

**`PlacementDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| family | string |  |  |
| stage | string |  |  |
| group | string |  |  |
| secretary | string \\| null |  |  |
| servant | string \\| null |  |  |
| assistants | string[] |  |  |
| familyEn | string \\| null |  |  |
| stageEn | string \\| null |  |  |
| groupEn | string \\| null |  |  |

</details>

### `PUT /api/v1/families/{familyId}/secretary`

Replaces the family secretary, or clears it with a null userId (org.change_secretary).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `SecretaryWrite`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`SecretaryWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| userId | guid \\| null |  |  |

</details>

---

## PasswordReset

### `POST /api/v1/password-resets`

Files a request. Always 202, whether or not the account exists or matches the form (no account enumeration).

- **Auth:** Public
- **Request body** (`application/json`): `ResetSubmit`
- **Responses:** `200`

<details><summary>Models</summary>

**`ResetSubmit`**

| Field | Type | Required | Notes |
|---|---|---|---|
| identifier | string |  |  |
| studentMode | boolean |  |  |

</details>

### `GET /api/v1/password-resets`

- **Auth:** Bearer token
- **Parameters:** `status` (query, string), `q` (query, string)
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

### `GET /api/v1/password-resets/pending-count`

- **Auth:** Bearer token
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/password-resets/{id}`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `GET /api/v1/password-resets/{id}/history`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

### `POST /api/v1/password-resets/{id}/review`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/password-resets/{id}/approve`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/password-resets/{id}/reject`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `ResetReject`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`ResetReject`**

| Field | Type | Required | Notes |
|---|---|---|---|
| note | string \\| null |  |  |

</details>

### `POST /api/v1/password-resets/{id}/cancel`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/password-resets/{id}/notes`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `ResetNoteRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`ResetNoteRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| text | string |  |  |

</details>

### `POST /api/v1/password-resets/{id}/set-password`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `ResetSetPassword`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`ResetSetPassword`**

| Field | Type | Required | Notes |
|---|---|---|---|
| password | string |  |  |

</details>

### `POST /api/v1/password-resets/{id}/temporary`

Generates a temporary password and returns it ONCE (it is never stored in clear text).

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

---

## Permissions

### `GET /api/v1/permissions/catalog`

The complete catalogue.

- **Auth:** Bearer token
- **Responses:** `200` → `PermissionDto[]`, `401`, `403`

<details><summary>Models</summary>

**`PermissionDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| key | string |  |  |
| module | string |  |  |
| action | string |  |  |
| sensitive | boolean |  |  |
| delegatable | boolean |  |  |
| requiresApproval | boolean |  |  |
| applicableRoles | string[] |  |  |
| scopes | string[] |  |  |
| category | string |  |  |
| active | boolean |  |  |

</details>

### `GET /api/v1/permissions/me`

Permission keys the caller currently holds (optionally for one family). The UI may use it to hide controls; the server enforces regardless.

- **Auth:** Bearer token
- **Parameters:** `familyId` (query, guid)
- **Responses:** `200` → `string[]`, `401`, `403`

### `GET /api/v1/permissions/users/{userId}`

Grants/denies currently set for a user (permissions.view; the target must be below the caller and in scope).

- **Auth:** Bearer token
- **Parameters:** `userId` (path, guid, required)
- **Responses:** `200` → `GrantDto[]`, `401`, `403`

<details><summary>Models</summary>

**`GrantDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| key | string |  |  |
| effect | string |  |  |
| familyId | guid \\| null |  |  |
| expiresAt | ISO-8601 UTC \\| null |  |  |
| grantedBy | guid |  |  |

</details>

### `PUT /api/v1/permissions/users/{userId}`

Replaces the grants of a user for a family. Effect: allow | deny | inherit (removes the grant). Rules: a manager can only delegate permissions that are `delegatable`, that they hold themselves, that apply to the target's role, to people below their own role; `requiresApproval` keys are Admin-only; students never receive staff permissions.

- **Auth:** Bearer token
- **Parameters:** `userId` (path, guid, required)
- **Request body** (`application/json`): `SetGrantsRequest`
- **Responses:** `200` → `GrantDto[]`, `401`, `403`

<details><summary>Models</summary>

**`SetGrantsRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| familyId | guid \\| null |  |  |
| grants | GrantItem[] | yes |  |

**`GrantItem`** — One requested change on the legacy delegation endpoint. Accepts either `effect` (+ optional expiry) or the older `allow` boolean.

| Field | Type | Required | Notes |
|---|---|---|---|
| key | string | yes |  |
| effect | string \\| null |  |  |
| expiresAt | ISO-8601 UTC \\| null |  |  |
| allow | boolean \\| null |  |  |

**`GrantDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| key | string |  |  |
| effect | string |  |  |
| familyId | guid \\| null |  |  |
| expiresAt | ISO-8601 UTC \\| null |  |  |
| grantedBy | guid |  |  |

</details>

### `GET /api/v1/permissions/workspace`

The complete permission workspace (role grants, user grants, audit log, family policies and delegation templates). Any signed-in caller may read it; the server enforces it.

- **Auth:** Bearer token
- **Responses:** `200` → `WorkspaceGrants`, `401`, `403`

<details><summary>Models</summary>

**`WorkspaceGrants`**

| Field | Type | Required | Notes |
|---|---|---|---|
| version | integer (int32) |  |  |
| roles | object |  |  |
| users | object |  |  |
| audit | WorkspaceAuditEntry[] |  |  |
| policies | object \\| null |  |  |
| templates | WorkspaceTemplate[] \\| null |  |  |
| templatesSeeded | boolean \\| null |  |  |

**`WorkspaceAuditEntry`**

| Field | Type | Required | Notes |
|---|---|---|---|
| at | ISO-8601 UTC |  |  |
| actorId | string |  |  |
| target | string |  |  |
| module | string |  |  |
| summary | string |  |  |
| action | string \\| null |  |  |
| key | string \\| null |  |  |
| prev | string \\| null |  |  |
| next | string \\| null |  |  |
| fam | string \\| null |  |  |
| scope | string \\| null |  |  |
| reason | string \\| null |  |  |

**`WorkspaceTemplate`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | string |  |  |
| name | string |  |  |
| role | string |  |  |
| familyId | string \\| null |  |  |
| permissions | object |  |  |
| description | string \\| null |  |  |
| createdBy | string |  |  |
| updatedAt | ISO-8601 UTC |  |  |

</details>

### `PUT /api/v1/permissions/workspace`

Saves the permission workspace. Admins may change everything. Managers holding `permissions.manage` may only add/change user grants for people below them inside their scope and family templates for lower roles; role grants and policies are Admin-only.

- **Auth:** Bearer token
- **Request body** (`application/json`): `WorkspaceGrants`
- **Responses:** `200` → `WorkspaceGrants`, `401`, `403`

<details><summary>Models</summary>

**`WorkspaceGrants`**

| Field | Type | Required | Notes |
|---|---|---|---|
| version | integer (int32) |  |  |
| roles | object |  |  |
| users | object |  |  |
| audit | WorkspaceAuditEntry[] |  |  |
| policies | object \\| null |  |  |
| templates | WorkspaceTemplate[] \\| null |  |  |
| templatesSeeded | boolean \\| null |  |  |

**`WorkspaceAuditEntry`**

| Field | Type | Required | Notes |
|---|---|---|---|
| at | ISO-8601 UTC |  |  |
| actorId | string |  |  |
| target | string |  |  |
| module | string |  |  |
| summary | string |  |  |
| action | string \\| null |  |  |
| key | string \\| null |  |  |
| prev | string \\| null |  |  |
| next | string \\| null |  |  |
| fam | string \\| null |  |  |
| scope | string \\| null |  |  |
| reason | string \\| null |  |  |

**`WorkspaceTemplate`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | string |  |  |
| name | string |  |  |
| role | string |  |  |
| familyId | string \\| null |  |  |
| permissions | object |  |  |
| description | string \\| null |  |  |
| createdBy | string |  |  |
| updatedAt | ISO-8601 UTC |  |  |

</details>

### `POST /api/v1/permissions/workspace/reset`

Admin only: clears all grants, policies and templates and records a reset audit entry. Default templates are seeded again on the next read.

- **Auth:** Bearer token
- **Responses:** `200` → `WorkspaceGrants`, `401`, `403`

<details><summary>Models</summary>

**`WorkspaceGrants`**

| Field | Type | Required | Notes |
|---|---|---|---|
| version | integer (int32) |  |  |
| roles | object |  |  |
| users | object |  |  |
| audit | WorkspaceAuditEntry[] |  |  |
| policies | object \\| null |  |  |
| templates | WorkspaceTemplate[] \\| null |  |  |
| templatesSeeded | boolean \\| null |  |  |

**`WorkspaceAuditEntry`**

| Field | Type | Required | Notes |
|---|---|---|---|
| at | ISO-8601 UTC |  |  |
| actorId | string |  |  |
| target | string |  |  |
| module | string |  |  |
| summary | string |  |  |
| action | string \\| null |  |  |
| key | string \\| null |  |  |
| prev | string \\| null |  |  |
| next | string \\| null |  |  |
| fam | string \\| null |  |  |
| scope | string \\| null |  |  |
| reason | string \\| null |  |  |

**`WorkspaceTemplate`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | string |  |  |
| name | string |  |  |
| role | string |  |  |
| familyId | string \\| null |  |  |
| permissions | object |  |  |
| description | string \\| null |  |  |
| createdBy | string |  |  |
| updatedAt | ISO-8601 UTC |  |  |

</details>

### `GET /api/v1/permissions/custom-roles`

Custom staff roles and the account-to-role assignments.

- **Auth:** Bearer token
- **Responses:** `200` → `CustomRoleSet`, `401`, `403`

<details><summary>Models</summary>

**`CustomRoleSet`**

| Field | Type | Required | Notes |
|---|---|---|---|
| roles | CustomRoleDto[] |  |  |
| assignments | object |  |  |

**`CustomRoleDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | string |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| baseRole | string |  |  |
| scopes | object |  |  |

</details>

### `PUT /api/v1/permissions/custom-roles`

Admin only: replaces the custom role definitions and assignments.

- **Auth:** Bearer token
- **Request body** (`application/json`): `CustomRoleSet`
- **Responses:** `200` → `CustomRoleSet`, `401`, `403`

<details><summary>Models</summary>

**`CustomRoleSet`**

| Field | Type | Required | Notes |
|---|---|---|---|
| roles | CustomRoleDto[] |  |  |
| assignments | object |  |  |

**`CustomRoleDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | string |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| baseRole | string |  |  |
| scopes | object |  |  |

</details>

### `PUT /api/v1/permissions/users/{userId}/custom-role`

Admin only: gives a staff account a custom role. Send `customRoleId: null` to return the account to its built-in role.

- **Auth:** Bearer token
- **Parameters:** `userId` (path, guid, required)
- **Request body** (`application/json`): `AssignCustomRoleRequest`
- **Responses:** `200` → `CustomRoleSet`, `401`, `403`

<details><summary>Models</summary>

**`AssignCustomRoleRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| customRoleId | string \\| null |  |  |

**`CustomRoleSet`**

| Field | Type | Required | Notes |
|---|---|---|---|
| roles | CustomRoleDto[] |  |  |
| assignments | object |  |  |

**`CustomRoleDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | string |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| baseRole | string |  |  |
| scopes | object |  |  |

</details>

---

## Profile

### `GET /api/v1/me/profile`

My profile (name, bio, confession, talents, family/stage/group, friend count).

- **Auth:** Bearer token
- **Responses:** `200` → `MyProfileDto`, `401`, `403`

<details><summary>Models</summary>

**`MyProfileDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| role | string |  |  |
| fullName | string |  |  |
| displayName | string |  |  |
| phone | string \\| null |  |  |
| avatar | string \\| null |  |  |
| bio | string |  |  |
| birthDate | ISO-8601 UTC \\| null |  |  |
| confessionFather | string |  |  |
| confessionChurch | string |  |  |
| talents | string[] |  |  |
| familyId | guid \\| null |  |  |
| familyName | string |  |  |
| stageName | string |  |  |
| groupName | string |  |  |
| friendCount | integer (int32) |  |  |
| bioEn | string \\| null |  |  |
| confessionFatherEn | string \\| null |  |  |
| confessionChurchEn | string \\| null |  |  |
| familyNameEn | string \\| null |  |  |
| stageNameEn | string \\| null |  |  |
| groupNameEn | string \\| null |  |  |
| pendingAvatar | string \\| null |  |  |

</details>

### `PUT /api/v1/me/profile`

Staff edit account fields here. Students edit only their own bio and hobbies through the dedicated bio route.

- **Auth:** Bearer token
- **Request body** (`application/json`): `MyProfileWrite`
- **Responses:** `200` → `MyProfileDto`, `401`, `403`

<details><summary>Models</summary>

**`MyProfileWrite`** — Null = leave unchanged. Empty string clears. Fields the family's layout does not allow students to edit are rejected.

| Field | Type | Required | Notes |
|---|---|---|---|
| fullName | string \\| null |  |  |
| displayName | string \\| null |  |  |
| bio | string \\| null |  |  |
| birthDate | ISO-8601 UTC \\| null |  |  |
| confessionFather | string \\| null |  |  |
| confessionChurch | string \\| null |  |  |
| talents | string[] \\| null |  |  |
| avatar | string \\| null |  |  |
| bioEn | string \\| null |  |  |
| confessionFatherEn | string \\| null |  |  |
| confessionChurchEn | string \\| null |  |  |

**`MyProfileDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| role | string |  |  |
| fullName | string |  |  |
| displayName | string |  |  |
| phone | string \\| null |  |  |
| avatar | string \\| null |  |  |
| bio | string |  |  |
| birthDate | ISO-8601 UTC \\| null |  |  |
| confessionFather | string |  |  |
| confessionChurch | string |  |  |
| talents | string[] |  |  |
| familyId | guid \\| null |  |  |
| familyName | string |  |  |
| stageName | string |  |  |
| groupName | string |  |  |
| friendCount | integer (int32) |  |  |
| bioEn | string \\| null |  |  |
| confessionFatherEn | string \\| null |  |  |
| confessionChurchEn | string \\| null |  |  |
| familyNameEn | string \\| null |  |  |
| stageNameEn | string \\| null |  |  |
| groupNameEn | string \\| null |  |  |
| pendingAvatar | string \\| null |  |  |

</details>

### `PUT /api/v1/me/profile/bio`

Updates a student's own selected bio statements and hobbies immediately; other account fields remain protected.

- **Auth:** Bearer token
- **Request body** (`application/json`): `StudentBioWrite`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`StudentBioWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| phraseIds | string[] |  |  |
| isArabic | boolean |  |  |
| talents | string[] |  |  |

</details>

### `POST /api/v1/me/profile/avatar-request`

A student submits a new profile picture for assigned-servant approval.

- **Auth:** Bearer token
- **Request body** (`application/json`): `AvatarRequestWrite`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`AvatarRequestWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| avatar | string |  |  |

</details>

### `POST /api/v1/me/account-deletion`

Self-service account deletion. Requires the current password; revokes every session and de-identifies personal data. Returns 204.

- **Auth:** Bearer token
- **Request body** (`application/json`): `DeleteAccountRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`DeleteAccountRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| password | string | yes |  |
| confirm | boolean |  |  |

</details>

### `GET /api/v1/profile/avatar-requests`

Profile pictures awaiting review for students in the caller's assigned scope.

- **Auth:** Bearer token
- **Responses:** `200` → `PendingAvatarReviewDto[]`, `401`, `403`

<details><summary>Models</summary>

**`PendingAvatarReviewDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| studentId | guid |  |  |
| studentName | string |  |  |
| currentAvatar | string \\| null |  |  |
| pendingAvatar | string |  |  |

</details>

### `POST /api/v1/profile/avatar-requests/{studentId}/review`

Approves or rejects a student's pending profile picture.

- **Auth:** Bearer token
- **Parameters:** `studentId` (path, guid, required)
- **Request body** (`application/json`): `AvatarReviewRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`AvatarReviewRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| approve | boolean |  |  |

</details>

### `GET /api/v1/users/{id}/profile`

Someone's public profile (same family only; admin: anyone).

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `PublicProfileDto`, `401`, `403`

<details><summary>Models</summary>

**`PublicProfileDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| role | string |  |  |
| name | string |  |  |
| avatar | string \\| null |  |  |
| bio | string |  |  |
| familyId | guid \\| null |  |  |
| friendCount | integer (int32) |  |  |
| postCount | integer (int32) |  |  |
| relation | string |  |  |
| mutualCount | integer (int32) |  |  |
| canChat | boolean |  |  |
| bioEn | string \\| null |  |  |
| pendingAvatar | string \\| null |  |  |
| talents | string[] \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/profile-layout`

The published My-Account layout of a family (any member).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `ProfileLayoutDto`, `401`, `403`

<details><summary>Models</summary>

**`ProfileLayoutDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| familyId | guid |  |  |
| status | string |  |  |
| layout | any |  |  |
| publishedAt | ISO-8601 UTC \\| null |  |  |
| updatedAt | ISO-8601 UTC |  |  |

</details>

### `GET /api/v1/families/{familyId}/profile-layout/draft`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `ProfileLayoutDto`, `401`, `403`

<details><summary>Models</summary>

**`ProfileLayoutDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| familyId | guid |  |  |
| status | string |  |  |
| layout | any |  |  |
| publishedAt | ISO-8601 UTC \\| null |  |  |
| updatedAt | ISO-8601 UTC |  |  |

</details>

### `PUT /api/v1/families/{familyId}/profile-layout/draft`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `ProfileLayoutWrite`
- **Responses:** `200` → `ProfileLayoutDto`, `401`, `403`

<details><summary>Models</summary>

**`ProfileLayoutWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| layout | any |  |  |

**`ProfileLayoutDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| familyId | guid |  |  |
| status | string |  |  |
| layout | any |  |  |
| publishedAt | ISO-8601 UTC \\| null |  |  |
| updatedAt | ISO-8601 UTC |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/profile-layout/draft`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/families/{familyId}/profile-layout/publish`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `ProfileLayoutDto`, `401`, `403`

<details><summary>Models</summary>

**`ProfileLayoutDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| familyId | guid |  |  |
| status | string |  |  |
| layout | any |  |  |
| publishedAt | ISO-8601 UTC \\| null |  |  |
| updatedAt | ISO-8601 UTC |  |  |

</details>

---

## PublicCompliance

### `GET /privacy`

- **Auth:** Public
- **Responses:** `200`

### `GET /terms`

- **Auth:** Public
- **Responses:** `200`

### `GET /community-standards`

- **Auth:** Public
- **Responses:** `200`

### `GET /account-deletion`

- **Auth:** Public
- **Responses:** `200`

### `GET /legal/{key}`

- **Auth:** Public
- **Parameters:** `key` (path, string, required)
- **Responses:** `200`

### `GET /api/v1/legal/documents`

- **Auth:** Public
- **Responses:** `200` → `any[]`

### `POST /api/v1/public/account-deletion-requests`

- **Auth:** Public
- **Request body** (`application/json`): `PublicAccountDeletionRequest`
- **Responses:** `200`

<details><summary>Models</summary>

**`PublicAccountDeletionRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| nationalId | string |  |  |
| fullName | string |  |  |
| contact | string |  |  |
| reason | string \\| null |  |  |

</details>

### `POST /api/v1/public/account-deletion-requests/form`

- **Auth:** Public
- **Request body** (`application/x-www-form-urlencoded`): `object`
- **Responses:** `200`

---

## Seasons

### `GET /api/v1/seasons`

`{ seasons, themes, content, settings }`: the built-in catalog with the administrator's edits applied.

- **Auth:** Public
- **Responses:** `200` → `object`

### `PUT /api/v1/seasons/settings`

- **Auth:** Bearer token
- **Request body** (`application/json`): `object`
- **Responses:** `200`, `401`, `403`

### `PUT /api/v1/seasons/seasons/{id}`

- **Auth:** Bearer token
- **Parameters:** `id` (path, string, required)
- **Request body** (`application/json`): `object`
- **Responses:** `200`, `401`, `403`

### `DELETE /api/v1/seasons/seasons/{id}`

- **Auth:** Bearer token
- **Parameters:** `id` (path, string, required)
- **Responses:** `200`, `401`, `403`

### `PUT /api/v1/seasons/themes/{id}`

- **Auth:** Bearer token
- **Parameters:** `id` (path, string, required)
- **Request body** (`application/json`): `object`
- **Responses:** `200`, `401`, `403`

### `DELETE /api/v1/seasons/themes/{id}`

- **Auth:** Bearer token
- **Parameters:** `id` (path, string, required)
- **Responses:** `200`, `401`, `403`

### `PUT /api/v1/seasons/content/{seasonId}`

- **Auth:** Bearer token
- **Parameters:** `seasonId` (path, string, required)
- **Request body** (`application/json`): `object`
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/seasons/reset`

- **Auth:** Bearer token
- **Responses:** `200`, `401`, `403`

---

## Shop

### `GET /api/v1/families/{familyId}/shop/categories`

Product categories.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `ShopCategoryDto[]`, `401`, `403`

<details><summary>Models</summary>

**`ShopCategoryDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| order | integer (int32) |  |  |

</details>

### `POST /api/v1/families/{familyId}/shop/categories`

Creates a category (shop.categories_manage).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `ShopCategoryWrite`
- **Responses:** `201` → `ShopCategoryDto`, `401`, `403`

<details><summary>Models</summary>

**`ShopCategoryWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| nameAr | string |  |  |
| nameEn | string |  |  |
| order | integer (int32) |  |  |

**`ShopCategoryDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| order | integer (int32) |  |  |

</details>

### `PUT /api/v1/families/{familyId}/shop/categories/{id}`

Edits a category (shop.categories_manage).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `ShopCategoryWrite`
- **Responses:** `200` → `ShopCategoryDto`, `401`, `403`

<details><summary>Models</summary>

**`ShopCategoryWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| nameAr | string |  |  |
| nameEn | string |  |  |
| order | integer (int32) |  |  |

**`ShopCategoryDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| order | integer (int32) |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/shop/categories/{id}`

Deletes a category; 409 while products use it.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/families/{familyId}/shop/products`

Products. Students see active products only; staff (shop.products_view) also hidden/archived with the `status` filter. Filters: categoryId, minPrice, maxPrice, inStock. Search by name. Sort: name | price | createdAt. `price` is the effective price after active offers; `originalPrice` is set when discounted.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `categoryId` (query, guid), `minPrice` (query, integer (int32)), `maxPrice` (query, integer (int32)), `inStock` (query, boolean), `status` (query, string)
- **Responses:** `200` → `PagedResult<ProductDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<ProductDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | ProductDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`ProductDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| categoryId | guid \\| null |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| description | string \\| null |  |  |
| image | string \\| null |  |  |
| price | integer (int32) |  |  |
| originalPrice | integer (int32) \\| null |  |  |
| stock | integer (int32) |  |  |
| status | string |  |  |
| rowVersion | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/shop/products`

Creates a product (shop.products_create).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `ProductWrite`
- **Responses:** `201` → `ProductDto`, `401`, `403`

<details><summary>Models</summary>

**`ProductWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| nameAr | string |  |  |
| nameEn | string |  |  |
| description | string \\| null |  |  |
| image | string \\| null |  |  |
| price | integer (int32) |  |  |
| stock | integer (int32) |  |  |
| categoryId | guid \\| null |  |  |
| status | string |  |  |
| rowVersion | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |

**`ProductDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| categoryId | guid \\| null |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| description | string \\| null |  |  |
| image | string \\| null |  |  |
| price | integer (int32) |  |  |
| originalPrice | integer (int32) \\| null |  |  |
| stock | integer (int32) |  |  |
| status | string |  |  |
| rowVersion | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/shop/config`

The family's shop settings (title, accent, currency). Any member of the family; defaults when never saved.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `PUT /api/v1/families/{familyId}/shop/config`

Saves the settings: shop.manage, plus shop.currency_manage_settings when the currency definition changes.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `object`
- **Responses:** `200` → `object`, `401`, `403`

### `GET /api/v1/families/{familyId}/shop/banners`

All banners of the family (shop.banners_view), by priority.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

### `POST /api/v1/families/{familyId}/shop/banners`

Creates a banner (shop.banners_create; publishing, schedule, product picks need their own keys).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `object`
- **Responses:** `200` → `object`, `401`, `403`

### `GET /api/v1/families/{familyId}/shop/banners/live`

Banners a student sees now: published and inside their window.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

### `PUT /api/v1/families/{familyId}/shop/banners/{id}`

Edits a banner (shop.banners_edit + the finer keys for what changed).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `object`
- **Responses:** `200` → `object`, `401`, `403`

### `DELETE /api/v1/families/{familyId}/shop/banners/{id}`

Deletes a banner (shop.banners_delete).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/families/{familyId}/shop/banners/{id}/status`

Draft / published / disabled (shop.banners_publish).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `OfferStateRequest`
- **Responses:** `200` → `object`, `401`, `403`

<details><summary>Models</summary>

**`OfferStateRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| status | string |  |  |

</details>

### `PUT /api/v1/families/{familyId}/shop/banners/order`

Sets the display order from the given banner ids (shop.banners_reorder).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `guid[]`
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/families/{familyId}/shop/audit`

The shop audit trail (offers, categories, banners, settings, order statuses), newest first (shop.manage or currency_view_transactions).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

### `PUT /api/v1/families/{familyId}/shop/products/{id}`

Edits a product (shop.products_edit). Stock is set absolutely.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `ProductWrite`
- **Responses:** `200` → `ProductDto`, `401`, `403`

<details><summary>Models</summary>

**`ProductWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| nameAr | string |  |  |
| nameEn | string |  |  |
| description | string \\| null |  |  |
| image | string \\| null |  |  |
| price | integer (int32) |  |  |
| stock | integer (int32) |  |  |
| categoryId | guid \\| null |  |  |
| status | string |  |  |
| rowVersion | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |

**`ProductDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| familyId | guid |  |  |
| categoryId | guid \\| null |  |  |
| nameAr | string |  |  |
| nameEn | string |  |  |
| description | string \\| null |  |  |
| image | string \\| null |  |  |
| price | integer (int32) |  |  |
| originalPrice | integer (int32) \\| null |  |  |
| stock | integer (int32) |  |  |
| status | string |  |  |
| rowVersion | string \\| null |  |  |
| descriptionEn | string \\| null |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/shop/products/{id}`

Archives a product (soft delete; existing orders keep it).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/families/{familyId}/shop/offers`

Offers. Staff (shop.offers_view): all; students: published and currently active only.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean)
- **Responses:** `200` → `PagedResult<OfferDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<OfferDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | OfferDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`OfferDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| productId | guid \\| null |  |  |
| discountPercent | integer (int32) |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| published | boolean |  |  |
| active | boolean |  |  |
| categoryId | guid \\| null |  |  |
| discountedPrice | integer (int32) \\| null |  |  |
| status | string |  |  |
| titleAr | string |  |  |
| titleEn | string |  |  |
| descAr | string \\| null |  |  |
| descEn | string \\| null |  |  |
| image | string \\| null |  |  |
| gradeIds | string[] \\| null |  |  |
| maxPerUser | integer (int32) \\| null |  |  |
| limit | integer (int32) \\| null |  |  |
| sold | integer (int32) |  |  |
| showOnDashboard | boolean |  |  |

</details>

### `POST /api/v1/families/{familyId}/shop/offers`

Creates an offer (shop.offers_create). Publishing needs shop.offers_publish.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `OfferWrite`
- **Responses:** `201` → `OfferDto`, `401`, `403`

<details><summary>Models</summary>

**`OfferWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| productId | guid \\| null |  |  |
| discountPercent | integer (int32) |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| published | boolean |  |  |
| categoryId | guid \\| null |  |  |
| discountedPrice | integer (int32) \\| null |  |  |
| status | string \\| null |  |  |
| titleAr | string \\| null |  |  |
| titleEn | string \\| null |  |  |
| descAr | string \\| null |  |  |
| descEn | string \\| null |  |  |
| image | string \\| null |  |  |
| gradeIds | string[] \\| null |  |  |
| maxPerUser | integer (int32) \\| null |  |  |
| limit | integer (int32) \\| null |  |  |
| showOnDashboard | boolean |  |  |

**`OfferDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| productId | guid \\| null |  |  |
| discountPercent | integer (int32) |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| published | boolean |  |  |
| active | boolean |  |  |
| categoryId | guid \\| null |  |  |
| discountedPrice | integer (int32) \\| null |  |  |
| status | string |  |  |
| titleAr | string |  |  |
| titleEn | string |  |  |
| descAr | string \\| null |  |  |
| descEn | string \\| null |  |  |
| image | string \\| null |  |  |
| gradeIds | string[] \\| null |  |  |
| maxPerUser | integer (int32) \\| null |  |  |
| limit | integer (int32) \\| null |  |  |
| sold | integer (int32) |  |  |
| showOnDashboard | boolean |  |  |

</details>

### `PUT /api/v1/families/{familyId}/shop/offers/{id}`

Edits an offer (shop.offers_edit; going live needs shop.offers_publish).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `OfferWrite`
- **Responses:** `200` → `OfferDto`, `401`, `403`

<details><summary>Models</summary>

**`OfferWrite`**

| Field | Type | Required | Notes |
|---|---|---|---|
| productId | guid \\| null |  |  |
| discountPercent | integer (int32) |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| published | boolean |  |  |
| categoryId | guid \\| null |  |  |
| discountedPrice | integer (int32) \\| null |  |  |
| status | string \\| null |  |  |
| titleAr | string \\| null |  |  |
| titleEn | string \\| null |  |  |
| descAr | string \\| null |  |  |
| descEn | string \\| null |  |  |
| image | string \\| null |  |  |
| gradeIds | string[] \\| null |  |  |
| maxPerUser | integer (int32) \\| null |  |  |
| limit | integer (int32) \\| null |  |  |
| showOnDashboard | boolean |  |  |

**`OfferDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| productId | guid \\| null |  |  |
| discountPercent | integer (int32) |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| published | boolean |  |  |
| active | boolean |  |  |
| categoryId | guid \\| null |  |  |
| discountedPrice | integer (int32) \\| null |  |  |
| status | string |  |  |
| titleAr | string |  |  |
| titleEn | string |  |  |
| descAr | string \\| null |  |  |
| descEn | string \\| null |  |  |
| image | string \\| null |  |  |
| gradeIds | string[] \\| null |  |  |
| maxPerUser | integer (int32) \\| null |  |  |
| limit | integer (int32) \\| null |  |  |
| sold | integer (int32) |  |  |
| showOnDashboard | boolean |  |  |

</details>

### `DELETE /api/v1/families/{familyId}/shop/offers/{id}`

Deletes an offer (shop.offers_delete).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/families/{familyId}/shop/offers/{id}/state`

Sets the stored state: draft | active | disabled | archived.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `id` (path, guid, required)
- **Request body** (`application/json`): `OfferStateRequest`
- **Responses:** `200` → `OfferDto`, `401`, `403`

<details><summary>Models</summary>

**`OfferStateRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| status | string |  |  |

**`OfferDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| productId | guid \\| null |  |  |
| discountPercent | integer (int32) |  |  |
| startsAt | ISO-8601 UTC |  |  |
| endsAt | ISO-8601 UTC |  |  |
| published | boolean |  |  |
| active | boolean |  |  |
| categoryId | guid \\| null |  |  |
| discountedPrice | integer (int32) \\| null |  |  |
| status | string |  |  |
| titleAr | string |  |  |
| titleEn | string |  |  |
| descAr | string \\| null |  |  |
| descEn | string \\| null |  |  |
| image | string \\| null |  |  |
| gradeIds | string[] \\| null |  |  |
| maxPerUser | integer (int32) \\| null |  |  |
| limit | integer (int32) \\| null |  |  |
| sold | integer (int32) |  |  |
| showOnDashboard | boolean |  |  |

</details>

### `GET /api/v1/families/{familyId}/shop/me/wallet`

The student's wallet: balance = SUM(ledger), earned = SUM(positive), spent = SUM(purchases − refunds).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `WalletDto`, `401`, `403`

<details><summary>Models</summary>

**`WalletDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| balance | integer (int32) |  |  |
| earned | integer (int32) |  |  |
| spent | integer (int32) |  |  |

</details>

### `GET /api/v1/families/{familyId}/shop/me/wallet/transactions`

The student's wallet transactions, newest first.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean)
- **Responses:** `200` → `PagedResult<WalletTxDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<WalletTxDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | WalletTxDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`WalletTxDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| amount | integer (int32) |  |  |
| type | string |  |  |
| note | string \\| null |  |  |
| createdAt | ISO-8601 UTC |  |  |
| noteEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/shop/currency/distribute`

Distributes currency to a student in the caller's scope (shop.currency_distribute).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `DistributeRequest`
- **Responses:** `201` → `WalletTxDto`, `401`, `403`

<details><summary>Models</summary>

**`DistributeRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| studentId | guid |  |  |
| amount | integer (int32) |  |  |
| note | string \\| null |  |  |
| noteEn | string \\| null |  |  |

**`WalletTxDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| amount | integer (int32) |  |  |
| type | string |  |  |
| note | string \\| null |  |  |
| createdAt | ISO-8601 UTC |  |  |
| noteEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/shop/me/orders`

Buys a product with the wallet. REQUIRES header `Idempotency-Key` (≤64 chars): repeating the call with the same key and body returns the original receipt and never charges twice. Atomic: stock is decremented with a conditional update, the balance is checked and the order + ledger rows are written in one serializable transaction. Errors: 409 out_of_stock | insufficient_balance | idempotency_mismatch, 404 product, 400 validation.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `Idempotency-Key` (header, string)
- **Request body** (`application/json`): `PurchaseRequest`
- **Responses:** `201` → `ReceiptDto`, `401`, `403`

<details><summary>Models</summary>

**`PurchaseRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| productId | guid |  |  |
| qty | integer (int32) |  |  |

**`ReceiptDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| order | OrderDto |  |  |
| newBalance | integer (int32) |  |  |

**`OrderDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| productId | guid |  |  |
| productName | string |  |  |
| studentId | guid |  |  |
| studentName | string |  |  |
| qty | integer (int32) |  |  |
| unitPrice | integer (int32) |  |  |
| total | integer (int32) |  |  |
| status | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| note | string \\| null |  |  |
| noteEn | string \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/shop/orders`

Orders. Students: their own. Staff (shop.orders_view): orders of students in their scope. Filters: status. Newest first.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `status` (query, string)
- **Responses:** `200` → `PagedResult<OrderDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<OrderDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | OrderDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`OrderDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| productId | guid |  |  |
| productName | string |  |  |
| studentId | guid |  |  |
| studentName | string |  |  |
| qty | integer (int32) |  |  |
| unitPrice | integer (int32) |  |  |
| total | integer (int32) |  |  |
| status | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| note | string \\| null |  |  |
| noteEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/shop/orders/{orderId}/status`

Changes an order's status (shop.orders_manage). Allowed: pending→completed, pending→cancelled, completed→refunded. Cancel/refund return the currency and the stock.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `orderId` (path, guid, required)
- **Request body** (`application/json`): `OrderStatusRequest`
- **Responses:** `200` → `OrderDto`, `401`, `403`

<details><summary>Models</summary>

**`OrderStatusRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| status | string |  |  |
| note | string \\| null |  |  |
| noteEn | string \\| null |  |  |

**`OrderDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| productId | guid |  |  |
| productName | string |  |  |
| studentId | guid |  |  |
| studentName | string |  |  |
| qty | integer (int32) |  |  |
| unitPrice | integer (int32) |  |  |
| total | integer (int32) |  |  |
| status | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| note | string \\| null |  |  |
| noteEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/shop/me/orders/{orderId}/cancel`

A student cancels their own pending order (currency and stock come back).

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `orderId` (path, guid, required)
- **Responses:** `200` → `OrderDto`, `401`, `403`

<details><summary>Models</summary>

**`OrderDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| productId | guid |  |  |
| productName | string |  |  |
| studentId | guid |  |  |
| studentName | string |  |  |
| qty | integer (int32) |  |  |
| unitPrice | integer (int32) |  |  |
| total | integer (int32) |  |  |
| status | string |  |  |
| createdAt | ISO-8601 UTC |  |  |
| note | string \\| null |  |  |
| noteEn | string \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/shop/currency/ledger`

The currency ledger of students in scope (shop.currency_view_transactions). Filters: studentId, issuerId, type, from, to.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `studentId` (query, guid), `issuerId` (query, guid), `type` (query, string), `from` (query, ISO-8601 UTC), `to` (query, ISO-8601 UTC)
- **Responses:** `200` → `LedgerTxDto[]`, `401`, `403`

<details><summary>Models</summary>

**`LedgerTxDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| studentId | guid |  |  |
| studentName | string |  |  |
| amount | integer (int32) |  |  |
| type | string |  |  |
| note | string \\| null |  |  |
| refId | guid \\| null |  |  |
| issuerId | guid \\| null |  |  |
| issuerRole | string \\| null |  |  |
| createdAt | ISO-8601 UTC |  |  |
| noteEn | string \\| null |  |  |

</details>

### `POST /api/v1/families/{familyId}/shop/currency/transactions/{txId}/reverse`

Reverses a distribution/adjustment with a new opposite ledger line (shop.currency_distribute). Once only.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required), `txId` (path, guid, required)
- **Request body** (`application/json`): `ReverseRequest`
- **Responses:** `200` → `LedgerTxDto`, `401`, `403`

<details><summary>Models</summary>

**`ReverseRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| reason | string |  |  |
| reasonEn | string \\| null |  |  |

**`LedgerTxDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| studentId | guid |  |  |
| studentName | string |  |  |
| amount | integer (int32) |  |  |
| type | string |  |  |
| note | string \\| null |  |  |
| refId | guid \\| null |  |  |
| issuerId | guid \\| null |  |  |
| issuerRole | string \\| null |  |  |
| createdAt | ISO-8601 UTC |  |  |
| noteEn | string \\| null |  |  |

</details>

### `GET /api/v1/families/{familyId}/shop/stats`

Shop statistics (shop.analytics_view): product/offer/order counts, currency distributed and spent (non-refunded orders), participants, top 5 products/categories by quantity.

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `ShopStatsDto`, `401`, `403`

<details><summary>Models</summary>

**`ShopStatsDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| totalProducts | integer (int32) |  |  |
| activeProducts | integer (int32) |  |  |
| outOfStock | integer (int32) |  |  |
| activeOffers | integer (int32) |  |  |
| totalOrders | integer (int32) |  |  |
| pendingOrders | integer (int32) |  |  |
| completedOrders | integer (int32) |  |  |
| distributed | integer (int32) |  |  |
| spent | integer (int32) |  |  |
| participants | integer (int32) |  |  |
| topProducts | NameCount[] |  |  |
| topCategories | NameCount[] |  |  |

**`NameCount`**

| Field | Type | Required | Notes |
|---|---|---|---|
| name | string |  |  |
| count | integer (int32) |  |  |

</details>

---

## Social

### `GET /api/v1/social/overview`

- **Auth:** Bearer token
- **Responses:** `200` → `FriendsOverviewDto`, `401`, `403`

<details><summary>Models</summary>

**`FriendsOverviewDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| friends | PersonDto[] |  |  |
| incoming | FriendRequestDto[] |  |  |
| sent | PersonDto[] |  |  |

**`PersonDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| avatar | string \\| null |  |  |
| role | string |  |  |

**`FriendRequestDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| from | PersonDto |  |  |
| createdAt | ISO-8601 UTC |  |  |

</details>

### `GET /api/v1/social/search`

- **Auth:** Bearer token
- **Parameters:** `q` (query, string)
- **Responses:** `200` → `PersonDto[]`, `401`, `403`

<details><summary>Models</summary>

**`PersonDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| avatar | string \\| null |  |  |
| role | string |  |  |

</details>

### `GET /api/v1/social/mutual/{userId}`

- **Auth:** Bearer token
- **Parameters:** `userId` (path, guid, required)
- **Responses:** `200` → `PersonDto[]`, `401`, `403`

<details><summary>Models</summary>

**`PersonDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| avatar | string \\| null |  |  |
| role | string |  |  |

</details>

### `POST /api/v1/social/requests/{userId}`

- **Auth:** Bearer token
- **Parameters:** `userId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `DELETE /api/v1/social/requests/{userId}`

- **Auth:** Bearer token
- **Parameters:** `userId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/social/requests/{userId}/accept`

- **Auth:** Bearer token
- **Parameters:** `userId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/social/requests/{userId}/decline`

- **Auth:** Bearer token
- **Parameters:** `userId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `DELETE /api/v1/social/friends/{userId}`

- **Auth:** Bearer token
- **Parameters:** `userId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

---

## Students

### `GET /api/v1/students`

Students in the caller's scope. Filters: familyId, groupId. Search by name. Sort: name | joinedAt. Students themselves get 403.

- **Auth:** Bearer token
- **Parameters:** `Page` (query, integer (int32)), `PageSize` (query, integer (int32)), `Q` (query, string) — Free-text search keyword., `Sort` (query, string) — Sort field name (whitelisted per endpoint)., `Dir` (query, string) — asc | desc, `Desc` (query, boolean), `familyId` (query, guid), `groupId` (query, guid)
- **Responses:** `200` → `PagedResult<StudentRowDto, Api>`, `401`, `403`

<details><summary>Models</summary>

**`PagedResult<StudentRowDto, Api>`** — Paginated response used by every list endpoint.

| Field | Type | Required | Notes |
|---|---|---|---|
| items | StudentRowDto[] |  |  |
| page | integer (int32) |  |  |
| pageSize | integer (int32) |  |  |
| totalCount | integer (int32) |  |  |
| totalPages | integer (int32) |  |  |
| hasNext | boolean |  |  |
| hasPrevious | boolean |  |  |

**`StudentRowDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| gradeName | string |  |  |
| className | string |  |  |
| balance | integer (int32) |  |  |
| avatar | string \\| null |  |  |
| stageNameEn | string \\| null |  |  |
| groupNameEn | string \\| null |  |  |

</details>

### `GET /api/v1/students/{id}`

Student detail with attendance counts (present includes late).

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200` → `StudentDetailDto`, `401`, `403`

<details><summary>Models</summary>

**`StudentDetailDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| row | StudentRowDto |  |  |
| familyName | string |  |  |
| birthDate | ISO-8601 UTC \\| null |  |  |
| present | integer (int32) |  |  |
| absent | integer (int32) |  |  |
| canAwardPoints | boolean |  |  |
| familyNameEn | string \\| null |  |  |

**`StudentRowDto`**

| Field | Type | Required | Notes |
|---|---|---|---|
| id | guid |  |  |
| name | string |  |  |
| gradeName | string |  |  |
| className | string |  |  |
| balance | integer (int32) |  |  |
| avatar | string \\| null |  |  |
| stageNameEn | string \\| null |  |  |
| groupNameEn | string \\| null |  |  |

</details>

---

## Tour

### `GET /api/v1/content/tours/published`

- **Auth:** Bearer token
- **Parameters:** `familyId` (query, guid)
- **Responses:** `200` → `object`, `401`, `403`

### `GET /api/v1/content/tours/pending`

- **Auth:** Bearer token
- **Parameters:** `route` (query, string), `seasonId` (query, string), `exclude` (query, string)
- **Responses:** `200` → `object`, `401`, `403`

### `POST /api/v1/content/tours/campaigns/{campaignId}/{what}`

- **Auth:** Bearer token
- **Parameters:** `campaignId` (path, string, required), `what` (path, string, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/content/tours/replayable`

- **Auth:** Bearer token
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

### `GET /api/v1/content/tours/plan/{campaignId}`

- **Auth:** Bearer token
- **Parameters:** `campaignId` (path, string, required), `seasonId` (query, string), `familyId` (query, guid)
- **Responses:** `200` → `object`, `401`, `403`

### `GET /api/v1/content/tours/families/{familyId}/draft`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `PUT /api/v1/content/tours/families/{familyId}/draft`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `object`
- **Responses:** `200`, `401`, `403`

### `DELETE /api/v1/content/tours/families/{familyId}/draft`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/content/tours/families/{familyId}/reset`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/content/tours/families/{familyId}/workflow`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `POST /api/v1/content/tours/families/{familyId}/submit`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/content/tours/families/{familyId}/review`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `TourReviewRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`TourReviewRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| decision | string |  |  |
| comment | string \\| null |  |  |

</details>

### `POST /api/v1/content/tours/families/{familyId}/publish`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `TourPublishRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`TourPublishRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| at | ISO-8601 UTC \\| null |  |  |
| reshow | string[] \\| null |  |  |

</details>

### `POST /api/v1/content/tours/families/{familyId}/unpublish`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/content/tours/families/{familyId}/schedule`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `DELETE /api/v1/content/tours/families/{familyId}/schedule`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/content/tours/families/{to}/copy-from/{from}`

- **Auth:** Bearer token
- **Parameters:** `to` (path, guid, required), `from` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/content/tours/families/{familyId}/stats`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `GET /api/v1/content/tours/families/{familyId}/summary`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `GET /api/v1/content/tours/families/{familyId}/groups`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

---

## Wheel

### `GET /api/v1/wheel/settings`

- **Auth:** Bearer token
- **Responses:** `200` → `object`, `401`, `403`

### `PUT /api/v1/wheel/settings`

- **Auth:** Bearer token
- **Request body** (`application/json`): `object`
- **Responses:** `200` → `object`, `401`, `403`

### `GET /api/v1/wheel/wheels`

Every wheel the caller may manage (drafts and archived included).

- **Auth:** Bearer token
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

### `GET /api/v1/wheel/families/{familyId}/wheels`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

### `GET /api/v1/wheel/live`

Published, enabled wheels for the student screen.

- **Auth:** Bearer token
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

### `GET /api/v1/wheel/wheels/{id}/status`

- **Auth:** Bearer token
- **Parameters:** `id` (path, string, required)
- **Responses:** `200` → `object`, `401`, `403`

### `POST /api/v1/wheel/wheels/{id}/spin`

Spins once. Idempotent per `key`: a retry returns the first outcome.

- **Auth:** Bearer token
- **Parameters:** `id` (path, string, required)
- **Request body** (`application/json`): `SpinRequest`
- **Responses:** `200` → `object`, `401`, `403`

<details><summary>Models</summary>

**`SpinRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| key | string |  |  |

</details>

### `POST /api/v1/wheel/wheels/{id}/extra-spins`

Buys one extra spin with points (atomic, idempotent per key).

- **Auth:** Bearer token
- **Parameters:** `id` (path, string, required)
- **Request body** (`application/json`): `SpinRequest`
- **Responses:** `200` → `object`, `401`, `403`

<details><summary>Models</summary>

**`SpinRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| key | string |  |  |

</details>

### `POST /api/v1/wheel/spins/{id}/collect`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `PUT /api/v1/wheel/wheels/{id}`

Creates or updates a wheel (the client supplies the id of a new one).

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `object`
- **Responses:** `200` → `object`, `401`, `403`

### `DELETE /api/v1/wheel/wheels/{id}`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Responses:** `200`, `401`, `403`

### `POST /api/v1/wheel/wheels/{id}/archive`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `ArchiveRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`ArchiveRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| archived | boolean |  |  |

</details>

### `GET /api/v1/wheel/history`

- **Auth:** Bearer token
- **Parameters:** `From` (query, ISO-8601 UTC), `To` (query, ISO-8601 UTC), `PrizeId` (query, string), `UserId` (query, guid), `GradeId` (query, guid), `FamilyId` (query, guid), `WheelId` (query, guid)
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

### `GET /api/v1/wheel/me/history`

- **Auth:** Bearer token
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

### `GET /api/v1/wheel/families/{familyId}/config`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `PUT /api/v1/wheel/families/{familyId}/config`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Request body** (`application/json`): `object`
- **Responses:** `200`, `401`, `403`

### `GET /api/v1/wheel/families/{familyId}/redemptions`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

### `PUT /api/v1/wheel/redemptions/{id}/status`

- **Auth:** Bearer token
- **Parameters:** `id` (path, guid, required)
- **Request body** (`application/json`): `RedemptionStatusRequest`
- **Responses:** `200`, `401`, `403`

<details><summary>Models</summary>

**`RedemptionStatusRequest`**

| Field | Type | Required | Notes |
|---|---|---|---|
| status | string |  |  |
| note | string \\| null |  |  |

</details>

### `GET /api/v1/wheel/families/{familyId}/stats`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `object`, `401`, `403`

### `GET /api/v1/wheel/families/{familyId}/audit`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

### `GET /api/v1/wheel/families/{familyId}/points-transactions`

- **Auth:** Bearer token
- **Parameters:** `familyId` (path, guid, required)
- **Responses:** `200` → `JsonNode[]`, `401`, `403`

<details><summary>Models</summary>

**`JsonNode`**

| Field | Type | Required | Notes |
|---|---|---|---|
| options | JsonNodeOptions |  |  |
| parent | JsonNode |  |  |
| root | JsonNode |  |  |

**`JsonNodeOptions`**

| Field | Type | Required | Notes |
|---|---|---|---|
| propertyNameCaseInsensitive | boolean |  |  |

</details>

---
