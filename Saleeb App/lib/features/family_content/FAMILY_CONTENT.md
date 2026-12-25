# Family-based Home Page & In-App Introduction content

> **Status (2026-12-24): remote API backed.** `RemoteContentPolicyRepository` (`data/remote_content_policy_repository.dart`) and `RemoteDailyVerseRepository` (`data/remote_daily_verse_repository.dart`) call the authenticated API; home layout config is served by `RemoteHomeConfigRepository`. Sections below mentioning mock assets, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

Every family (أسرتي, أسرة العذراء, any future one) owns **its own** Home Page
layout, Daily Verses and In-App Introduction. Nothing is shared between
families unless an admin copies it explicitly (the copy is a new record owned by
the other family).

Status legend: **Mock** = works today on local storage + `assets/mock`.
**PROPOSED** = what a backend must do; no endpoint below exists yet.

## Where things live

| Part | Code |
| --- | --- |
| Shared core (statuses, Cairo time, windows, approval state machine, audit types) | `family_content/domain/content_core.dart` (pure Dart) |
| Family-scoped permission check + role defaults | `family_content/domain/content_access.dart` |
| Audit, approval policy, workflow state (per family) | `family_content/data/family_content_store.dart` |
| Daily Verse model, resolver, repository interface | `family_content/domain/daily_verse.dart` |
| Daily Verse mock repository | `family_content/data/mock_daily_verse_repository.dart` |
| Home layout (family-aware) | `home_config/` (existing feature, extended) |
| In-App Introduction (family-aware) | `internal_onboarding/` (existing feature, extended) |
| Admin screens | `family_content/presentation/` + `dashboard/.../dash_home_page.dart`, `dash_tours_page.dart` |

The first-install onboarding (`features/onboarding`) is a different system with
its own models, keys and completion tracking. It is untouched.

## How family selection works

`Admin Dashboard → Content Management → Select family → Manage content`

* `/dash/content` lists the family cards (logo, name, active Home items, active
  Introduction pages, verses live/scheduled, publication status) and an
  **All families** table. A secretary has one family and goes straight to it.
* `/dash/content/:familyId/:area/:section` is the workspace. Areas: Home Page
  (Layout & Sections, Daily Verse, Announcements, Featured Content, Preview,
  Publishing & Scheduling), In-App Introduction (Introduction Pages, Audience,
  Preview, Publishing & Scheduling), Content Permissions, Content Statistics.
* The header shows the family and a breadcrumb
  `Admin Dashboard / Content Management / <family> / <area> / <section>`.
  The family switcher keeps the **area and section** (Daily Verse of Osrety →
  Daily Verse of العذراء). Every body is keyed by family + section so no state
  survives a switch.
* The route's family id is **not trusted**: the workspace checks
  `FamilyContentAccess.can(view)` for it, and every repository call re-checks.
* `/dash/home` and `/dash/tours` still work: they forward into the workspace of
  the family the admin last used (or the manager's own family).

Members never choose a family. What they see is derived from their account.

## Home sections

Layout is a list of sections (`HomeSection`), each with type, title,
description, image/icon, items, audience (roles), `startsAt/endsAt`, enabled.
Types: verse, next meeting, announcements, shortcuts, banner, promo cards,
featured, and **custom** (title + text + linked cards: spiritual message,
articles, reading schedule, service activities, ...). Add, remove, enable,
reorder (drag and drop or arrows), edit via the Layout screen; Announcements and
Featured are filtered views of the same editor.

Storage (Mock), per family: `home_config_published_v2_<familyId>`,
`home_config_draft_v2_<familyId>`, `home_config_scheduled_v2_<familyId>`.
Seeds: `assets/mock/home/family_home_configs.json` (two different layouts); any
other family starts from `home_config.json`.

* **Preview** needs no publish: it renders the draft (or the live layout) for
  any audience with the family's own current verse.
* A layout change is checked by **what it does**, not by what the UI claims:
  `HomeDiff` maps added sections → `add`, removed → `delete`, reorder/enable →
  `manage_layout`, content changes → `edit`.
* `HomeConfigCubit.load(user)` loads only the user's family and is cleared on
  sign-out or account change.

## Daily Verse scheduling

* Fields: Arabic/English text, book/chapter/verse, optional reflection, image,
  attribution, start, optional end, status, family.
* All times are entered and shown in **Africa/Cairo**, stored as UTC instants.
  `CairoTime` implements Egypt's summer time rule (last Friday of April → last
  Thursday of October) without a device time zone.
* With no end, a verse is up **24 hours** from its start. Rotation is the
  resolver: `DailyVerseResolver.resolve(familyVerses, now)`, a pure function of
  the family's records and the clock. No screen timer, no in-memory state, so
  every device and user of a family gets the same verse and a restart or
  offline cache cannot keep an expired verse (the result carries `expiresAt`).
* Gap in the schedule: per family, **keep the last verse** (default) or **show
  nothing**.
* Status per verse: draft → submitted → under review → approved/rejected →
  scheduled/published → archived. The list groups Current, Scheduled, Pending,
  Drafts, Expired, Archived.
* Overlaps among published/scheduled verses of one family are refused on save
  and on publish. The editor proposes the next free Cairo midnight.
* Actions: add, edit, preview, submit, approve/reject/request changes, publish
  now or schedule, unpublish, archive/restore, delete, reorder upcoming (the
  slots are re-assigned, never overlapped), copy to another family (admin).

## In-App Introduction

One config per family (`internal_onboarding_published_v2_<familyId>` and
friends). Campaigns have slides (title, text, image/icon, animation, action),
priority, trigger (after login / new feature / feature open), frequency,
dates, enabled, replay, seasonal slides.

* **Audience** (inside the family): roles (students, servants, assistant
  secretaries, secretary only), groups of the family, or named users; empty =
  everyone in the family. Assistants/servants can only target their own groups.
* **Display rules**: first time (`once`), every N days, every login, new
  publish (`newFeature`), scheduled window, replay.
* **Completion** is stored per user as `familyId/campaignId`; counters per
  family. Finishing in one family never affects another.
* **Versioning rule**: a campaign has a `revision`. Editing text, images or
  order does **not** reset anybody. The manager chooses which campaigns are
  shown again when publishing ("Show again" list) and only those get
  `revision + 1`.

## Roles and permissions

Admin is global. Everyone else is limited to their own family (plus families the
admin explicitly granted). `FamilyContentAccess.can(user, module, action,
familyId)` is the single check: deny > explicit allow > role default. The
legacy `AuthorizationService.can` alone is **not** enough for content because a
secretary's scope is "church".

| Action (Home) | Secretary | Assistant | Servant | Student |
| --- | :-: | :-: | :-: | :-: |
| view, add | ✓ | ✓ | ✓ | – |
| edit, manage layout, delete | ✓ | edit only | – | – |
| manage/schedule/publish verse | ✓ | manage | manage (own) | – |
| submit | ✓ | ✓ | ✓ | – |
| review | ✓ | ✓ | – | – |
| publish | ✓ | – | – | – |
| analytics, audit | ✓ | – | – | – |

Introduction actions: view, create, edit, delete, upload assets, schedule,
target audience, manage appearance, seasonal content, submit, review, publish,
analytics, audit. Add, edit, review and publish are always separate.
Per-person grants/denies are made in the existing Permissions page; the
workspace's Permissions area shows the defaults and your own access.

## Approval workflow

Per family, configurable by the admin (Publishing & Scheduling → Approval
policy): off (default) or required with a chain (assistant → secretary). The
admin bypasses the chain. Statuses: Draft, Submitted, Under review, Approved,
Rejected, Scheduled, Published, Archived. Reviewers add a comment; the
submitter cannot review their own submission; a non-admin edit of approved or
live content sends it back to Draft when approval is required.

## Family isolation

1. Every record has an explicit `familyId` and keys are family-scoped.
2. Runtime resolution takes the family from the signed-in account (students: their
   record). Only the admin may pass a family (preview).
3. Management methods that take a content id read the family from the stored
   record, not from the caller.
4. `FamilyContentAccess` is enforced in repositories (the UI and router only
   reflect it). Direct route manipulation shows "unauthorized".
5. Copies between families are explicit admin actions and create new records.
6. Family-specific caches are cleared on sign-out (`HomeConfigCubit.clear`,
   `FamilyContext.clear`).

## Audit

`FamilyContentStore.log` records actor id, action, content id, family id,
timestamp, previous/new status (e.g. `verse_create`, `home_publish`,
`intro_schedule`, `policy_change`, `*_copy`). Ids only, no personal data. Newest
500 are kept (Mock).

## Mock data

`assets/mock/family_content/daily_verses.json` (verses of FAM-001 and FAM-002:
yesterday's, today's, upcoming scheduled, a draft, a submitted one; dates are
relative to today), `assets/mock/home/family_home_configs.json`,
`assets/mock/internal_onboarding/family_intro_configs.json`.

## PROPOSED backend (not implemented)

Tables/collections each with `familyId` and a foreign key to `families`:
`home_page_configs`, `home_sections`, `home_items`, `daily_verses`,
`intro_configs`, `intro_campaigns`, `intro_slides`, `intro_completions`
(`userId`, `familyId`, `campaignId`, `revision`), `content_approvals`,
`content_audit`. The server must repeat every rule above for each request:
derive the family from the token, never from the body; evaluate the active
verse server-side in Africa/Cairo; reject overlaps in a transaction; run the
scheduled publish as a job or on read. Endpoints are intentionally not
invented here.
