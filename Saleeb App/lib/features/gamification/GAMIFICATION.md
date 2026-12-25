# Competitions, Challenges, Achievements & Leaderboards

> **Status (2026-12-24): remote API backed.** `RemoteGamiRepository` (`data/remote_gami_repository.dart`) calls the authenticated API (competitions, challenges, submissions, points, leaderboards, achievements, config, audit, stats). Sections below mentioning local JSON mock data, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

One integrated gamification module (`lib/features/gamification`). It is family-first: every record carries a `familyId`, and nothing crosses a family boundary except an explicit, admin-created cross-family competition.

> **Status:** everything below under "Implemented" runs on local JSON mock data (`assets/mock/gamification/`, saved changes in local storage). Section "Proposed production API" is only a design for a future backend; none of it exists yet.

## Implemented (mock)

### Architecture
- `domain/gami_core.dart` — models, enums, `GamiPerm`.
- `domain/ranking.dart` — pure, clock-free leaderboard maths.
- `domain/gami_access.dart` — family/group scope rules on top of `AuthorizationService` + `OrgTables`.
- `domain/gami_repository.dart` — the interface the UI uses (swap the mock for an API client here).
- `data/gami_store.dart`, `data/mock_gami_repository.dart` — mock persistence and every rule.
- `presentation/` — student pages, admin hub/workspace/sections/editors, shared widgets.

### Reused systems (nothing duplicated)
- Org hierarchy (`OrgTables`: groups, stages, servants, assistants, students).
- `AuthorizationService` / `ManagementCatalog` / `Rbac` for permissions (module `gamification`, configurable per family by the admin in the Permissions screen).
- `FamilyContext` + `FamilyRepository` for the selected-family workspace and switcher.
- Notifications (`MockDatabase.notifications`) for approvals, rejections, new challenges, deadline reminders, results.
- `TrustedClock` and `CairoTime` for all time logic.
- Shop wallet (`MockDatabase.addPoints`) only through the optional mapping below.

### Family isolation
Every query filters by `familyId` in the data layer, not in the UI. A manager of family A gets `UnauthorizedFailure` for family B; a student's challenge, board and achievements only come from their own family. Cross-family competitions use `familyId = ''`, list participating `familyIds`, and their boards expose names and ranks only (no group or family info).

### Scopes
`group` (servant: only own groups), `groups` (selected groups/stages, secretary/assistant), `family`, `crossFamily` (admin only). Servants cannot target groups they do not serve; students can never create or approve.

### Challenge workflow
Not joined → Joined → In progress → Submitted → Under review → Approved / Rejected → Completed (or Expired / Cancelled). Evidence kind per challenge (none, text, image, both). Rejection requires a reason; resubmission follows the family setting and the challenge flag. A reviewer cannot be the submitter. Points are granted once (idempotency key `sub:<id>:award`).

### Points
Competition points are a separate append-only ledger (`PointsTx`): id, family, student, amount, reason, challenge/competition, issuer, timestamp, balance before/after. Corrections are reversal lines (`rev:<txId>`, once). They are **not** Shop currency. Optional per-family mapping (off by default, ratio configurable) or an explicit `shopPoints` on a challenge credits the Shop wallet once.

### Leaderboards
Group, family and per-competition boards; week / month / all time in Africa/Cairo with a configurable week start day. Order: points ↓, then who reached the score earlier, then id; equal points and time share a position. Rank change versus the previous period. Medals/podium, responsive card list (mobile) or table (≥720 px), and an interactive journey map that complements the board.

### Achievements
Trophy, medal, badge, image, icon, label. Optional per challenge/competition, granted idempotently, shown on the student profile and in the Competition tab, family-isolated.

### Lifecycle
Draft, scheduled, active, paused, completed, expired, cancelled, archived. Scheduled→active→completed/expired happen automatically from the trusted clock; deadline reminders, competition results and weekly/monthly winners are produced once.

### Management dashboard
Dashboard → Competitions & Achievements → pick a family (always visible indicator + switcher for the admin) → Overview, Competitions, Challenges, Submissions & approvals, Leaderboards, Achievements, Points, History, Analytics, Settings. Admin-only: global analytics/leaderboard and cross-family competitions on the hub.

### Permissions
`GamiPerm.all`: view, competitions_{view,create,edit,delete,publish,manage_scope}, challenges_{view,create,edit,delete,review_submissions,approve,reject,override}, achievements_{view,manage}, leaderboards_view_{group,family,global}, points_{view,distribute,adjust}, analytics_view, settings_manage, cross_family_manage. Defaults per role in `GamiPerm.defaultAllows`; the admin overrides them per family.

### Tests
- `test/gamification/gami_pure_test.dart` — periods, week start, tie-breaks, shared ranks, rank change, permission defaults, lifecycle, JSON.
- `test/gamification/gami_flow_test.dart` — join/submit/approve once, rejection reason, no self-review, family isolation, reversals, cross-family visibility (run with `flutter test`).

## Proposed production API (not implemented)
`GET/POST /families/{f}/competitions`, `/challenges`, `/achievements`; `POST /challenges/{id}/join|submit`; `POST /submissions/{id}/review`; `GET /families/{f}/leaderboard?scope=&period=`; `POST /families/{f}/points`, `POST /points/{id}/reverse`; `GET /cross-family-competitions`. The server must repeat the family/group checks, apply the idempotency keys, and run lifecycle jobs itself.

## Known limitations
- Security is mock-level: rules are enforced in the repository, not by a server.
- A Shop credit is not clawed back when a ledger line is reversed.
- Seed times are relative to the session start, so weekly/monthly demo boards depend on the day.
- The previous `features/competition` leaderboard is no longer routed.
