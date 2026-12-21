# Notifications

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

In-app notification inbox for students and servants with read state. Event announcements, moderation warnings and shop decisions create notifications.

**Implemented:** list, mark read, mark all read, detail page, unread badge via `NotificationsBloc`.  
**Planned / not implemented:** push delivery (FCM/APNs; `core/push` is a no-op seam), preferences (🧭).

## 2. User flow

Bell icon → list → tap opens detail and marks read; 'mark all' clears the badge.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/notifications/
  data/mock_notifications_repository.dart
  domain/entities/app_notification.dart
  domain/repositories/notifications_repository.dart
  domain/usecases/notifications_usecases.dart
  presentation/bloc/notifications_bloc.dart
  presentation/notification_presentation.dart
  presentation/pages/notifications_page.dart
  presentation/widgets/notification_tile.dart
```

## 4. Data models

`AppNotification` (`domain/entities/app_notification.dart`).

## 5. JSON examples

Real seed record from `assets/mock/notifications/notifications.json`:

```json
[
  {
    "id": "N-001",
    "audience": "role:student",
    "category": "verse",
    "title": "آية الصبح",
    "body": "افرحوا في الرب كل حين. فيلبي ٤:٤",
    "minutesAgo": 125,
    "defaultRead": false,
    "link": "/shared/bible"
  }
]
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/notifications` | inbox of the caller | signed-in |
| POST | `/notifications/{id}/read` | mark one read | owner |
| POST | `/notifications/read-all` | mark all read | owner |
| POST | `/devices` | register push token | signed-in |

## 7. Backend implementation guide

Create notifications from domain events (announcement, warning, order decision) in the same transaction; push is a side effect of the row.

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class NotificationsRepository {
  Future<Result<List<AppNotification>>> getNotifications({
    required String userId,
    required bool isStudent,
  });
  Future<Result<void>> markRead({required String userId, required String id});
  Future<Result<void>> markAllRead({
    required String userId,
    required bool isStudent,
  });
}
```

`MockNotificationsRepository`; management actions append to `MockDatabase.notifications`.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).
4. Implement `PushService` with `firebase_messaging` and send the token to `/devices`.

## 10. Testing

`test/features/notifications_bloc_test.dart`.
