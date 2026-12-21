# Church Management module

Merged from **Saleeb Backend 2** into the Saleeb monolith. The module covers the church's student registry: grades, classes, guardians, servants, students, parent links, sensitive private information and time-bounded assignments (family, responsible servant, class enrollment, class servant).

| Layer | Files |
|---|---|
| Domain | `src/Saleeb.Domain/ChurchManagement.cs` — `Grade`, `ChurchClass`, `ClassServant`, `StudentClassEnrollment`, `Guardian`, `StudentGuardian`, `Servant`, `Student`, `StudentPrivateInformation`, `StudentFamilyAssignment`, `StudentServantAssignment` |
| Application | `src/Saleeb.Application/Features/ChurchManagement/` — `ChurchManagementDtos.cs`, `ChurchManagementSupport.cs`, `ChurchClassService.cs`, `StudentRegistryService.cs` |
| Api | `src/Saleeb.Api/Features/ChurchManagementController.cs` |
| Tests | `tests/Saleeb.IntegrationTests/ChurchManagementTests.cs` |
| Migration | `20261217230051_ScriptureAndChurchManagement` |

## What changed compared to Backend 2

* **One church per deployment.** Backend 2 scoped every registry row by an integer `ChurchId` and mounted routes under `/{churchId}/...`. The merged backend serves one church per deployment, so the church key and route segment are dropped.
* **GUID identifiers.** Every id is a GUID (`BaseEntity.Id`, GUID v7); references point at the merged backend's existing `Family` and `User` tables (`FamilyId`, `UserId`).
* **Route prefix.** Everything lives under `/api/v1/church-management`. The module's `grades` and `classes` are its own registry resources; they are unrelated to the Flutter stage/group naming bridge (`gradeId` = Stage id, `classId` = Group id) used by the older family-scoped endpoints.
* **Permissions.** Backend 2 restricted the module to church administrators. Here it is driven by three catalogue keys (`church_management.view`, `church_management.manage`, `church_management.view_private`) that are admin-only by default (`RoleDefaults = "10000"`), delegatable to `secretary`, `assistant_secretary` and `servant`, and use the `global` scope (pass `null` as the family scope in `RequirePermissionAsync`).
* **Soft delete + conflict guards.** Rows are soft-deleted (`IsDeleted = true`), matching the monolith. A delete returns **409** while non-deleted dependent rows still reference the record.
* **Same business semantics and contracts as Backend 2** where they are not affected by the items above: date-range assignments, overlap checks, family-covering-enrollment rule, immutable identifiers on update, three-part student name, one Father/one Mother link replaced through `PUT`, private information behind a sensitive permission, `200 { "id": "…" }` when adding an assignment and `204` when ending one.

## Permissions

| Key | Default | Sensitive | Grants access to |
|---|---|---|---|
| `church_management.view` | admin only | no | All `GET` endpoints of grades, classes, guardians, servants and students. |
| `church_management.manage` | admin only | no | All create/update/delete endpoints and all assignment/parent-link operations. |
| `church_management.view_private` | admin only | **yes** | `GET`/`PUT students/{studentId}/private-information`. Only the Admin can grant this key (the catalogue marks it `requiresApproval`). |

All three are delegatable and have the `global` scope. They apply to roles `secretary`, `assistant_secretary`, `servant` (plus the admin default). Students never hold them.

Example grant (admin):

```http
PUT /api/v1/permissions/users/{userId}
{ "familyId": null, "grants": [ { "key": "church_management.view", "effect": "allow" }, { "key": "church_management.manage", "effect": "allow" } ] }
```

## Endpoints (`/api/v1/church-management`)

All endpoints require a Bearer token. `manage` is required for anything that writes; `view` for the registry reads; `view_private` for private information.

### Grades

| Method & path | Permission | Description | Success | Errors |
|---|---|---|---|---|
| `GET /grades?q=&page=&pageSize=` | view | Paged list, optional name search (`q`). | `200` `PagedResult<GradeDto>` | `400` (paging), `401`, `403` |
| `GET /grades/{id}` | view | One grade. | `200` `GradeDto` | `401`, `403`, `404` |
| `POST /grades` | manage | Creates a grade. Body `{ "name": "Grade 6" }` (name required, ≤ 100, case-insensitively unique). | `201` `GradeDto` + `Location` | `400`, `401`, `403`, `409` (`grade_exists`) |
| `PUT /grades/{id}` | manage | Renames a grade. | `204` | `400`, `401`, `403`, `404`, `409` (`grade_exists`) |
| `DELETE /grades/{id}` | manage | Soft-deletes a grade. | `204` | `401`, `403`, `404`, `409` (`grade_in_use` while classes use it) |

### Classes

| Method & path | Permission | Description | Success | Errors |
|---|---|---|---|---|
| `GET /classes?familyId=&gradeId=&q=&page=&pageSize=` | view | Paged list, optional family and grade filters and name search (`q`). | `200` `PagedResult<ClassDto>` | `400`, `401`, `403` |
| `GET /classes/{id}` | view | One class. | `200` `ClassDto` | `401`, `403`, `404` |
| `POST /classes` | manage | Creates a class. Body `ClassInput` `{ familyId, gradeId, name }`. The family and grade must exist; `(familyId, gradeId, name)` is unique case-insensitively; name required ≤ 100. | `201` `ClassDto` + `Location` | `400` (missing family/grade or empty name), `401`, `403`, `409` (`class_exists`) |
| `PUT /classes/{id}` | manage | Renames a class. `familyId` and `gradeId` are immutable — sending different ones is a `400` ("The resource identifiers cannot be changed."). | `204` | `400`, `401`, `403`, `404`, `409` (`class_exists`) |
| `DELETE /classes/{id}` | manage | Soft-deletes a class. | `204` | `401`, `403`, `404`, `409` (`class_in_use` while class-servant rows or enrollments exist) |

`ClassDto` = `{ id, familyId, gradeId, name }`.

### Class servants (time-bounded)

| Method & path | Permission | Description | Success | Errors |
|---|---|---|---|---|
| `POST /classes/{classId}/servants` | manage | Assigns a servant to a class for `[fromDate, toDate)`. Body `AssignmentInput` `{ targetId: <servantId>, fromDate, toDate? }`. Returns the new row id in the body, like Backend 2. | `200` `{ "id": "…" }` | `400` (bad dates), `401`, `403`, `404` (class or servant), `409` (overlapping assignment for the pair) |
| `PUT /classes/{classId}/servants/{assignmentId}` | manage | Ends an open assignment. Body `EndAssignmentInput` `{ toDate }` (must be after `fromDate`). Only open rows can be ended. | `204` | `400`, `401`, `403`, `404` (assignment not in this class), `409` |

### Guardians

| Method & path | Permission | Description | Success | Errors |
|---|---|---|---|---|
| `GET /guardians?q=&page=&pageSize=` | view | Paged list, `q` matches full name or phone. | `200` `PagedResult<GuardianDto>` | `400`, `401`, `403` |
| `GET /guardians/{id}` | view | One guardian. | `200` `GuardianDto` | `401`, `403`, `404` |
| `POST /guardians` | manage | Creates a reusable guardian contact. Body `{ fullName, phoneNumber }` (name ≤ 200, phone ≤ 25, both required). | `201` `GuardianDto` + `Location` | `400`, `401`, `403` |
| `PUT /guardians/{id}` | manage | Updates name and phone. | `204` | `400`, `401`, `403`, `404` |
| `DELETE /guardians/{id}` | manage | Soft-deletes a guardian. | `204` | `401`, `403`, `404`, `409` (`guardian_in_use` while linked to a student) |

### Servants

A servant is an existing user account that can be assigned to classes and students. Registering a servant grants no permissions or scopes; those still follow the user's role and permission grants.

| Method & path | Permission | Description | Success | Errors |
|---|---|---|---|---|
| `GET /servants?page=&pageSize=` | view | Paged list. | `200` `PagedResult<ServantDto>` | `400`, `401`, `403` |
| `GET /servants/{id}` | view | One servant. | `200` `ServantDto` | `401`, `403`, `404` |
| `POST /servants` | manage | Registers a user as a servant. Body `{ "userId": "<guid>" }`. Each user can be registered once (among non-deleted rows). | `201` `ServantDto` + `Location` | `400` (unknown/empty user), `401`, `403`, `409` (`servant_exists`) |
| `DELETE /servants/{id}` | manage | Soft-deletes a servant. | `204` | `401`, `403`, `404`, `409` (`servant_in_use` while class or student assignments exist) |

`ServantDto` = `{ id, userId }`.

### Students

| Method & path | Permission | Description | Success | Errors |
|---|---|---|---|---|
| `GET /students?search=&familyId=&classId=&servantId=&q=&page=&pageSize=` | view | Paged list. `search` (or `q`) matches full name or student code. `familyId`, `classId` and `servantId` filter by **active** assignments (`toDate == null`). | `200` `PagedResult<StudentDto>` | `400`, `401`, `403` |
| `GET /students/{id}` | view | One student (never includes private information). | `200` `StudentDto` | `401`, `403`, `404` |
| `POST /students` | manage | Creates a registry record. Body `StudentInput` `{ studentCode, fullName, phoneNumber, userId? }`. `studentCode` ≤ 50 (unique case-insensitively), `fullName` ≤ 200 with **at least three space-separated parts**, `phoneNumber` ≤ 25. `userId` is optional; when supplied it must be an existing account with role `student` and not already linked to another student. | `201` `StudentDto` + `Location` | `400`, `401`, `403`, `409` (`student_code_exists`, `student_user_exists`) |
| `PUT /students/{id}` | manage | Updates `fullName`, `phoneNumber` and linked `userId`. The `studentCode` is immutable — sending a different code is a `400` ("The resource identifiers cannot be changed."). | `204` | `400`, `401`, `403`, `404`, `409` (`student_user_exists`) |
| `DELETE /students/{id}` | manage | Soft-deletes a student. | `204` | `401`, `403`, `404`, `409` (`student_in_use` while guardian links, private information or any assignment rows exist) |

`StudentDto` = `{ id, studentCode, fullName, phoneNumber, userId }`.

### Parent links and private information

| Method & path | Permission | Description | Success | Errors |
|---|---|---|---|---|
| `PUT /students/{studentId}/guardians` | manage | Sets the student's Father or Mother. Body `{ guardianId, relationship: "Father" \| "Mother" }`. Repeating the same link is a no-op; linking a different guardian replaces the previous one for that relationship. A guardian cannot be linked twice to the same student (e.g. as both Father and Mother). | `204` | `400` (bad relationship), `401`, `403`, `404` (student or guardian), `409` (conflict) |
| `GET /students/{studentId}/private-information` | **view_private** | Returns `{ address, birthDate, confessionFatherName }`. | `200` `PrivateStudentInput` | `401`, `403`, `404` (unknown student **or** nothing stored yet) |
| `PUT /students/{studentId}/private-information` | **view_private** | Creates or replaces the student's private information. `address` ≤ 350, `confessionFatherName` ≤ 200, `birthDate` optional. | `204` | `400`, `401`, `403`, `404` |

Private information lives in its own table (`StudentPrivateInformation`) and is never included in student list/detail responses; reading or writing it requires `church_management.view_private`.

### Family, responsible-servant and enrollment assignments

Assignment periods are half-open `[fromDate, toDate)`: `fromDate` is inclusive, `toDate` is exclusive and `null` while active. `toDate` must be `null` or strictly after `fromDate`.

| Method & path | Permission | Description | Success | Errors |
|---|---|---|---|---|
| `POST /students/{studentId}/families` | manage | Opens a family assignment. Body `AssignmentInput` `{ targetId: <familyId>, fromDate, toDate? }`. Periods of one student may not overlap (regardless of family). | `200` `{ "id": "…" }` | `400`, `401`, `403`, `404` (student/family), `409` (`assignment_overlap`) |
| `PUT /students/{studentId}/families/{assignmentId}` | manage | Ends an open family assignment. The family's class enrollments of the student must end no later than the new end date (`toDate == end` is allowed). | `204` | `400` (bad date, closed row, or affected enrollments still run later), `401`, `403`, `404` |
| `POST /students/{studentId}/servants` | manage | Assigns a responsible servant. Body `AssignmentInput` `{ targetId: <servantId>, fromDate, toDate? }`. Periods of one `(student, servant)` pair may not overlap. | `200` `{ "id": "…" }` | `400`, `401`, `403`, `404`, `409` (`assignment_overlap`) |
| `PUT /students/{studentId}/servants/{assignmentId}` | manage | Ends an open responsible-servant assignment. | `204` | `400`, `401`, `403`, `404` |
| `POST /students/{studentId}/enrollments` | manage | Enrolls a student in a class. Body `AssignmentInput` `{ targetId: <classId>, fromDate, toDate? }`. **A single active (non-deleted) family assignment of the class's family must cover the whole enrollment period** (`familyFrom ≤ from` and `familyTo == null || familyTo ≥ to`); otherwise `400`. Overlapping enrollments of the same `(student, class)` are `409`. | `200` `{ "id": "…" }` | `400` (bad dates / not covered by a family assignment), `401`, `403`, `404` (student/class), `409` (`assignment_overlap`) |
| `PUT /students/{studentId}/enrollments/{assignmentId}` | manage | Ends an open enrollment. | `204` | `400`, `401`, `403`, `404` |

`AssignmentInput` = `{ "targetId": "<guid>", "fromDate": "2026-01-01", "toDate": "2026-03-01" }` (`toDate` may be omitted or `null`).
`EndAssignmentInput` = `{ "toDate": "2026-03-01" }`.

## Error format

Errors are the API's standard RFC 7807 responses (`title`, `status`, `code`, `detail`, optional `errors`, `traceId`). Validation errors use `code: "validation"` with `errors` keyed by field (`name`, `fromDate`, `toDate`, `targetId`, `fullName`, `phoneNumber`, `studentCode`, `userId`, `relationship`, `address`, `confessionFatherName`, `guardianId`, `familyId`). Conflict codes:

| `code` | When |
|---|---|
| `grade_exists` / `class_exists` | Duplicate grade name / `(familyId, gradeId, name)` class name |
| `grade_in_use` / `class_in_use` / `guardian_in_use` / `servant_in_use` / `student_in_use` | Delete blocked by dependent rows |
| `servant_exists` | The user is already registered as a servant |
| `student_code_exists` / `student_user_exists` | Duplicate student code / user already linked to another student |
| `assignment_overlap` | New assignment overlaps an existing one for the same key |
| `conflict` | Generic conflict (e.g. unique-index violation caught on save) |

## Audit trail

Write operations append an audit row (`Entity = "church_management"`, `EntityId` = the main record id, `Action` one of `church_management.grade.create|update|delete`, `class.create|update|delete`, `class.servant.add|end`, `guardian.create|update|delete`, `servant.create|delete`, `student.create|update|delete`, `student.guardian.set`, `student.private.set`, `student.family.add|end`, `student.servant.add|end`, `student.enrollment.add|end`).

## Data model

All tables use `BaseEntity` (GUID v7 id, audit columns, `IsDeleted`, global soft-delete query filter). Foreign keys are `RESTRICT`.

| Table | Columns (besides base) | Indexes / constraints |
|---|---|---|
| `Grades` | `Name` (100) | unique filtered `Name` |
| `ChurchClasses` | `FamilyId` → `Families`, `GradeId` → `Grades`, `Name` (100), `Description` (1000), `Disabled` | unique filtered `(FamilyId, GradeId, Name)`; indexes on `FamilyId`, `GradeId` |
| `ClassServants` | `ClassId` → `ChurchClasses`, `ServantId` → `Servants`, `FromDate`, `ToDate?` | unique filtered `(ClassId, ServantId)` where `ToDate IS NULL`; unique filtered `(ClassId, ServantId, FromDate)`; check `ToDate IS NULL OR ToDate > FromDate` |
| `StudentClassEnrollments` | `ClassId` → `ChurchClasses`, `StudentId` → `Students`, `FromDate`, `ToDate?` | unique filtered `(StudentId, ClassId)` where `ToDate IS NULL`; unique filtered `(StudentId, ClassId, FromDate)`; check dates |
| `Guardians` | `FullName` (200), `PhoneNumber` (25) | — |
| `StudentGuardians` | `StudentId` → `Students`, `GuardianId` → `Guardians`, `Relationship` (10) | unique filtered `(StudentId, Relationship)`; unique filtered `(StudentId, GuardianId)`; check `Relationship IN ('Father','Mother')` |
| `Servants` | `UserId` → `Users` | unique filtered `UserId` |
| `Students` | `StudentCode` (50), `FullName` (200), `PhoneNumber` (25), `UserId?` → `Users` | unique filtered `StudentCode`; unique filtered `UserId` where `UserId IS NOT NULL`; index `FullName` |
| `StudentPrivateInformation` | `StudentId` → `Students`, `Address` (350), `BirthDate?`, `ConfessionFatherName` (200) | unique filtered `StudentId` |
| `StudentFamilyAssignments` | `StudentId` → `Students`, `FamilyId` → `Families`, `FromDate`, `ToDate?` | unique filtered `StudentId` where `ToDate IS NULL`; unique filtered `(StudentId, FromDate)`; check dates |
| `StudentServantAssignments` | `StudentId` → `Students`, `ServantId` → `Servants`, `FromDate`, `ToDate?` | unique filtered `(StudentId, ServantId)` where `ToDate IS NULL`; unique filtered `(StudentId, ServantId, FromDate)`; check dates |

The service layer validates overlaps and business rules inside the request; the filtered unique indexes and check constraints are the database-level backstop (for example the one-open-assignment-per-pair indexes and the single-Father/single-Mother index). A `DbUpdateException` is mapped to `409`.

## Example flow

```http
POST /api/v1/church-management/grades
{ "name": "Grade 6" }

POST /api/v1/church-management/classes
{ "familyId": "<FamA>", "gradeId": "<gradeId>", "name": "Class A" }

POST /api/v1/church-management/students
{ "studentCode": "ST-001", "fullName": "Mark Sameh Fawzy", "phoneNumber": "01234567890" }

POST /api/v1/church-management/students/{studentId}/families
{ "targetId": "<FamA>", "fromDate": "2026-01-01", "toDate": null }
→ 200 { "id": "<familyAssignmentId>" }

POST /api/v1/church-management/students/{studentId}/enrollments
{ "targetId": "<classId>", "fromDate": "2026-01-10", "toDate": "2026-03-01" }
→ 200 { "id": "<enrollmentId>" }

PUT /api/v1/church-management/students/{studentId}/families/{familyAssignmentId}
{ "toDate": "2026-06-01" }
→ 204 (the enrollment ends 2026-03-01, which is not later than the new family end date)

# Had the enrollment been open or ended after the requested date, this would be:
# 400 validation on toDate: "End the student's affected class enrollments first."
```
