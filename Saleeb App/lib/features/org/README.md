# Organisation hierarchy · الهيكل التنظيمي

> **Status (2026-12-24): remote API backed.** `RemoteOrgRepository` (`data/remote_org_repository.dart`) calls the authenticated API for the hierarchy tree, relation rows, stage/group structure and audiences; the server owns relation tables and enforces scope. Sections below mentioning `core/mock`, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

```
Admin → Family → Secretary → Educational Stages → Groups → Assistant Secretaries → Servants → Students
```

The hierarchy is **data**, not a list of roles. Every relation is an explicit row that points to other rows by **id** (never by display name). Nothing is deleted when people move: assignments are *ended* and stages/groups are *archived*, so attendance, reports and points keep their history.

## 1. Overview

| Level | Owns | Scope (default) |
|---|---|---|
| Admin | creates families, assigns/changes the secretary, everything | all families |
| Secretary (أمين الأسرة) | stages, groups, assistants, servants, students of **their family** | own family (plus families the admin explicitly adds) |
| Assistant secretary | assigns servants/students inside **the groups they assist** | assigned groups |
| Servant | takes attendance, follows up **their assigned students** | assigned students |
| Student | own path, own points, own attendance | self |

Stages are per family (never a global list); the same stage name can exist in two families. A group belongs to exactly one stage. A group has **many assistants** and an assistant can assist **many groups** (many-to-many); removing the assistant from one group keeps the others. A student has **one primary servant** inside one group and can be transferred.

## 2. User flows

* **Admin** → `Organisation` (web `/dash/org`, mobile `/staff/org`) → families (search, stats) → family detail: set/change the secretary, add stages/groups, assign anybody, announce to a family, history.
* **Secretary** → opens straight into their family: stage/group CRUD and archive, assistants, servants, students, announcements to family / stage / group, history.
* **Assistant / Servant** → `My groups` (`/staff/my-groups`): only the groups they belong to; a servant sees only the students assigned to them.
* **Student** → `My groups`: Family › Stage › Group › Servant (and assistants/secretary names).

Every button is shown only when the user holds the matching `org.*` action, and the repository checks it again.

## 3. Architecture

```
core/mock/org_tables.dart      relation tables (source of truth) + lookups
core/mock/org_projection.dart  rebuilds the legacy flat fields (grades, classes, classIds, classId, servantId…)
core/mock/org_audience.dart    notification/event audience tokens
features/org/domain/
  org_models.dart              Stage, OrgGroup, nodes, stats, audit entry
  org_rules.dart               pure business rules (what a backend must re-implement)
  org_access.dart              OrgAccess (structural scope), OrgPolicy (role defaults), studentInScope()
  org_tree.dart                builds the family tree for a given viewer
  org_repository.dart          the replaceable interface
features/org/data/mock_org_repository.dart   authorization + rules + persistence (mock)
features/org/presentation/     OrgManagementPage, MyGroupsPage
```

`OrgRepository` is registered in `injection_container.dart`; a remote implementation replaces `MockOrgRepository` without touching the UI.

## 4. Data models (relations)

`Family 1─* Stage 1─* Group`, `Group *─* Assistant (GroupAssistantSecretary)`, `Group *─* Servant (GroupServant)`, `Student *─1 Group` through `StudentServantAssignment(student, servant, group)`.

## 5. JSON examples (real seed data, `assets/mock/church/`)

`families.json`
```json
{ "id": "FAM-001", "churchId": "CH-001", "name": "أسرتي", "secretaryUserId": "SRV-0003", "enabled": true }
```
`org_stages.json`
```json
{ "id": "GRD-PREP1", "familyId": "FAM-001", "name": "المرحلة الأولى الإعدادي", "order": 1, "status": "active" }
```
`org_groups.json`
```json
{ "id": "CLS-PREP1-A", "familyId": "FAM-001", "stageId": "GRD-PREP1", "name": "المجموعة الأولى", "status": "active", "meetingWeekday": 5, "meetingTime": "18:00" }
```
`org_group_assistants.json`
```json
{ "id": "GA-001", "groupId": "CLS-PREP1-A", "userId": "SRV-0004", "assignedAt": "2026-09-18T10:00:00", "status": "active" }
```
`org_group_servants.json`
```json
{ "id": "GS-001", "groupId": "CLS-PREP1-A", "userId": "SRV-0002", "assignedAt": "2026-09-18T10:00:00", "status": "active" }
```
`org_student_assignments.json` (ended rows keep `endedAt` and `endReason`)
```json
{ "id": "SA-001", "studentId": "STU-0001", "servantId": "SRV-0002", "groupId": "CLS-PREP1-A", "isPrimary": true, "status": "active" }
```
`org_audit.json`
```json
{ "id": "AUD-1", "at": "2026-12-12T10:00:00", "actorId": "SRV-0005", "action": "student.transfer", "familyId": "FAM-001", "targetId": "STU-0001", "detail": "CLS-PREP1-A>CLS-PREP1-B @ SRV-0014" }
```

The seed reproduces the reference example: family Osrety, secretary أحمد سمير, three stages (PREP1/2/3), groups with several assistants (SRV-0013 and SRV-0015 assist two groups each), servants, 11 students, plus a second family (FAM-002) with its own secretary and a third without one.

## 6. Rules (all in `org_rules.dart`)

* Names 2–60 chars; unique per family (stages) and per stage (groups); archived names can be reused.
* A stage/group with active students cannot be deactivated/archived; stage status cascades to its groups and re-activating restores them.
* Staff must have the right role, be active and belong to the group's family; duplicates are rejected.
* A servant with students leaves a group only by handing the students to another servant of that group; moving a servant moves their students.
* Placing a student ends the previous assignment row and creates a new one (transfer between servant, group, stage). Another family is **admin only**.
* Changing the secretary: the old secretary becomes an assistant secretary of the family; the new one is promoted, their group duties end; blocked for students, secretaries of another family, servants with students.
* Every operation writes an audit row. Failures are translation keys `org.err.*`.

## 7. Permissions

Two layers must both pass:

1. **Granular action** `org.<view|manage_stages|manage_groups|assign_assistants|assign_servants|assign_students|change_secretary|view_audit>` through `AuthorizationService` (admin grant/deny/override per role or user). Role defaults: secretary = all but `change_secretary`; assistant = `view`, `assign_servants`, `assign_students`; servant/student = none. An explicit **deny always wins**.
2. **Structural scope** `OrgAccess` from `Rbac.scopeFor(...)`: `all/church` every family, `family` own family, `classes` assistant = assisted groups, servant = own assigned students.

Enforced at route (`RouteGuard` prefixes `/staff/org`, `/dash/org` need `manageOrg`), service (`MockOrgRepository`) and repository (every list is filtered). `studentInScope()` is the single student-level rule used by staff lists, the dashboard, user admin, points and attendance. A production backend must repeat all of it.

## 8. Consumers

| Feature | Behaviour |
|---|---|
| Attendance | sessions per group; a servant records/sees only assigned students; history of ended groups stays readable |
| Dashboard / reports | scoped by `studentInScope` (secretary = family) |
| Notifications | audience tokens `all`, `role:*`, `family:<id>`, `stage:<id>`, `group:<id>`, `<userId>` (`org_audience.dart`); `OrgRepository.notify` checks announce rights per audience |
| Events | optional `audiences` list on the event; `announce` sends to registrants plus the audiences the actor may target |
| Community | group posts visible to members and staff whose scope covers the group's family |
| Competitions | `OrgStats` (points, attendance) per family / stage / group feed group, stage and family rankings |

## 9. Current mock implementation and migration

* The tables load from the six `org_*` assets and are saved as `org_state_v1` + `org_families_v2` after every change (`persistOrg`). `OrgProjection` rebuilds the legacy flat fields (`grades`, `classes`, `classIds`, `classId`, `gradeId`, `servantId`) after every change, so the ~54 older files keep working.
* **Migration:** `OrgProjection.adoptLegacy` creates assignment rows for students that only have a legacy `classId`. `church/grades.json` and `church/classes.json` were replaced by `org_stages.json` and `org_groups.json` (ids kept, so existing references resolve).
* **Production migration:** create the tables below, import grades→stages and classes→groups keeping ids, import `servantIds/classIds` as assignment rows (`status active`), then switch reads to the tables and drop the flat columns once consumers use joins.

## 10. Backend API contract (**PROPOSED, none of this exists yet**)

| Method | Path | Notes |
|---|---|---|
| GET | `/families/{id}/org` | tree filtered by the caller's scope |
| POST/PATCH | `/families/{id}/stages`, `/stages/{id}` | create / rename |
| POST | `/stages/{id}/status` `{status}` | active, inactive, archived |
| POST/PATCH | `/stages/{id}/groups`, `/groups/{id}` | create / rename |
| POST | `/groups/{id}/status` | 409 `HAS_STUDENTS` |
| PUT/DELETE | `/groups/{id}/assistants/{userId}` | many-to-many |
| PUT/DELETE | `/groups/{id}/servants/{userId}?moveStudentsTo=` | 409 `SERVANT_HAS_STUDENTS` |
| POST | `/servants/{id}/move` `{from,to,withStudents}` | |
| PUT | `/students/{id}/placement` `{groupId,servantId}` | transfer; ends previous row |
| DELETE | `/students/{id}/placement` | |
| PUT | `/families/{id}/secretary` `{userId}` | admin only |
| POST | `/org/notify` `{audience,title,body}` | audience token |
| GET | `/org/audit?familyId=` | |
| GET | `/me/placement`, `/me/groups` | |

Relational schema: `stages(id, family_id, name, status…)`, `groups(id, family_id, stage_id, …)`, `group_assistants(group_id, user_id, status, assigned_at, ended_at)`, `group_servants(…same…)`, `student_assignments(student_id, servant_id, group_id, is_primary, status, ended_at, end_reason)` with a partial unique index on `(student_id) WHERE status='active' AND is_primary`. Every endpoint re-checks the permission **and** the scope (never trust the client).

## 11. Testing

`test/org/org_rules_test.dart` (16 pure tests: names, archive rules, many-to-many assistants, transfers, secretary change, defaults, student scope). Updated for the new scopes: `test/core/rbac_test.dart`, `test/families/family_rules_test.dart`, `test/dashboard/rbac_dashboard_test.dart`, `test/features/attendance_repository_test.dart` (demo servant is now SRV-0002; a servant cannot take attendance of a group-mate assigned to another servant).
