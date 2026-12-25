# Unified management — Events, Store, Moderation

> **Status (2026-12-24): remote API backed, no repository of its own.** Management pages compose feature repositories such as `RemoteFeedRepository`, `RemoteInteractionRepository`, `RemoteShopRepository`, `RemoteEventsRepository` and `RemoteGamiRepository`; the server enforces permissions, scope and moderation state. Sections below mentioning mock seed files, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Single implementation of event, store and report management used by **both** the web dashboard (`/dash/events`, `/dash/shop`, `/dash/moderation`, embedded) and the mobile staff tools (`/staff/events`, `/staff/shop`, `/staff/moderation`). Same repositories, same granular permission checks (`events.*`, `store.*`, `reports.*`), same history logs.

**Implemented:** Events: create (as draft), edit, delete, publish/unpublish, archive, image, capacity (cannot drop below registered count), registrations (add/remove with family-scope check), attendance, announcements (creates notifications), history.
Store: products, categories, stock ±, enable/disable, archive, orders approve/reject (reject refunds points and restocks), transaction history.
Moderation: filter by status/type, review posts/comments/profiles/media, approve/dismiss, remove content, warn owner, notes, history.  
**Planned / not implemented:** persisting orders and reports (in-memory in the mock), email/push for announcements, bulk actions (🧭).

## 2. User flow

1. Staff opens Tools (mobile) or the sidebar (web). Entries appear only if the user has at least `view` on the module.
2. Buttons inside each page are shown per action (`Authz.can`). The repository re-checks and returns a failure when denied.
3. Every state change appends to the module's history.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/management/
  data/event_store.dart
  data/mock_event_admin_repository.dart
  data/mock_store_admin_repository.dart
  domain/management_domain.dart
  presentation/events_management_page.dart
  presentation/management_frame.dart
  presentation/moderation_management_page.dart
```

## 4. Data models

`ManagedEvent`, `EventDraft`, `EventRegistration`, `EventLogEntry`; `ShopOrder` + `OrderStatus{pending,approved,rejected}`, `PointsTransaction`; `ModerationReport` + `ReportStatus{pending,actioned,dismissed}`, `ModerationNote`, `ModerationLogEntry` (`domain/management_domain.dart`).

## 5. JSON examples

Real seed record from `assets/mock/events/events.json`:

```json
[
  {
    "id": "EV-01",
    "type": "trip",
    "title": "رحلة الأسرة",
    "description": "رحلة يوم واحد للأسرة كلها. التفاصيل والمعاد قريباً.",
    "startsInDays": 14,
    "location": "كنيسة الأسرة",
    "capacity": 40,
    "attendeeIds": [],
    "allDay": false
  }
]
```

Real seed record from `assets/mock/shop/rewards.json`:

```json
[
  {
    "id": "RW-01",
    "title": "باور بانك",
    "price": 100,
    "oldPrice": 130,
    "category": "devices",
    "image": "assets/images/saleeb/prod_powerbank.jpg",
    "stock": 12,
    "featured": true,
    "subtitle": "10000 mAh"
  }
]
```

Real seed record from `assets/mock/community/feed_posts.json`:

```json
[
  {
    "id": "FP-01",
    "authorId": "SRV-0001",
    "text": "اجتماع الجمعة الجاية الساعة ٦ مساءً. متنسوش تجيبوا الإنجيل 🙏",
    "minutesAgo": 35,
    "media": [
      "assets/images/saleeb/card_weekly_lesson.jpg"
    ],
    "reactions": {
      "like": 12,
      "love": 8,
      "pray": 5,
      "clap": 3
    },
    "pinned": true,
    "classId": null
  }
]
```

Moderation report (shape produced by `MockFeedRepository._seedReports`):

```json
{ "id": "rep_1", "targetType": "post", "targetId": "post_3", "reason": "bullying",
  "reporterId": "STU-0002", "ownerId": "STU-0005", "status": "pending",
  "createdAt": "2026-12-01T10:00:00Z", "notes": [] }
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/admin/events` | list incl. drafts/archived | `events.view` |
| POST | `/admin/events`  ·  PUT `/admin/events/{id}` | create / edit | `events.create` / `events.edit` |
| POST | `/admin/events/{id}/publish`  `/archive` | state changes | `events.publish` / `events.delete` |
| DELETE | `/admin/events/{id}` | delete | `events.delete` |
| GET/POST/DELETE | `/admin/events/{id}/registrations[/{userId}]` | manage registrations | `events.manage_registrations` |
| PUT | `/admin/events/{id}/attendance/{userId}` | attendance | `events.track_attendance` |
| POST | `/admin/events/{id}/announce` | notify registrants | `events.announce` |
| GET | `/admin/events/{id}/history` | audit log | `events.view` |
| GET | `/admin/shop/orders?status=` | orders | `store.manage_orders` |
| POST | `/admin/shop/orders/{id}/decision` | approve/reject | `store.manage_orders` |
| POST | `/admin/shop/rewards/{id}/stock`  `/enabled`  `/archived` | inventory / state | `store.manage_inventory` / `edit` |
| GET | `/admin/shop/transactions` | points ledger | `store.view_transactions` |
| GET | `/admin/reports?status=` | reports | `reports.view` |
| POST | `/admin/reports/{id}/review` | approve/dismiss (+ remove, warn, note) | `reports.review` (+ `remove_content`, `warn_user`, `add_notes`) |
| POST | `/admin/reports/{id}/notes` | add note | `reports.add_notes` |
| GET | `/admin/reports/history` | audit | `reports.view_history` |

## 7. Backend implementation guide

* Wrap every state change and its audit row in one transaction (reject order = status + refund + restock together).
* Capacity checks and stock decrements must be atomic (`UPDATE … WHERE stock >= n`).
* Removing content = soft delete with the report id as reason; warning creates a notification for the owner.

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class EventAdminRepository {
  Future<Result<List<ManagedEvent>>> events(AppUser actor);
  Future<Result<ManagedEvent>> save(AppUser actor, EventDraft draft);
  Future<Result<void>> setPublished(AppUser actor, String id, bool published);
  Future<Result<void>> setArchived(AppUser actor, String id, bool archived);
  Future<Result<void>> delete(AppUser actor, String id);
  Future<Result<List<EventRegistration>>> registrations(AppUser actor, String id);
  Future<Result<List<EventRegistration>>> candidates(AppUser actor, String id);
  Future<Result<void>> addRegistration(AppUser actor, String id, String userId);
  Future<Result<void>> removeRegistration(AppUser actor, String id, String userId);
  Future<Result<void>> setAttended(AppUser actor, String id, String userId, bool attended);
  Future<Result<int>> announce(AppUser actor, String id, String message);
  Future<Result<List<EventLogEntry>>> history(AppUser actor, String id);
}

abstract interface class StoreAdminRepository {
  Future<Result<List<ShopOrder>>> orders(AppUser actor, {OrderStatus? status});
  Future<Result<void>> decide(AppUser actor, String orderId, {required bool approve, String note = ''});
  Future<Result<void>> setEnabled(AppUser actor, String rewardId, bool enabled);
  Future<Result<void>> setArchived(AppUser actor, String rewardId, bool archived);
  Future<Result<void>> adjustStock(AppUser actor, String rewardId, int delta);
  Future<Result<List<PointsTransaction>>> transactions(AppUser actor);
}

abstract interface class ModerationRepository {
  Future<Result<List<ModerationReport>>> moderationReports(AppUser actor, {ReportStatus? status});
  Future<Result<void>> review(
    AppUser actor,
    String reportId, {
    required bool approve,
    bool removeContent = false,
    bool warnOwner = false,
    String note = '',
  });
  Future<Result<void>> addNote(AppUser actor, String reportId, String text);
  Future<Result<List<ModerationLogEntry>>> history(AppUser actor);
}
```

`MockEventAdminRepository` (events persisted under `events_admin_v1` via `EventStore`), `MockStoreAdminRepository` (orders/transactions in memory), `MockFeedRepository` also implements `ModerationRepository` (reports in memory, seeded in the testing flavor).

Local-storage keys used: `events_admin_v1`.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).
4. Orders and reports must move to real tables before launch; the mock loses them on restart by design.

## 10. Testing

Permission scenarios are covered by `test/permissions/authorization_test.dart`; repository-level tests for these three modules are a recommended next step.
