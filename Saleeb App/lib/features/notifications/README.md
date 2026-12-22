# Notifications

> **Status:** the app inbox and backend notification/token APIs are implemented. FCM code is integrated for Android/iOS, but actual delivery requires the per-flavor Firebase app registrations, APNs setup, and backend credentials documented in [`docs/FCM_SETUP.md`](../../../docs/FCM_SETUP.md). Web push is not enabled.

## 1. Overview

In-app notification inbox for students and servants with read state. Event announcements, moderation warnings and shop decisions create notifications.

**Implemented:** remote inbox list, mark read/all read, notification details, unread badge, authenticated device-token lifecycle, foreground in-app alerts, background OS notifications, and safe warm/cold tap routing. Notification preference switches remain local UI preferences and are not yet enforced by the backend.

## 2. User flow

Bell icon → list → tap opens detail and marks read; 'mark all' clears the badge.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (authenticated remote API) → `presentation/` (BLoC/pages). FCM is isolated behind `core/push/PushService`; dependencies are wired in `lib/app/injection_container.dart`.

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

## 6. Backend API contract

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`. The API uses the standard Saleeb problem response format.

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/notifications` | inbox of the caller | signed-in |
| POST | `/notifications/{id}/read` | mark one read | owner |
| POST | `/notifications/read-all` | mark all read | owner |
| PUT | `/notifications/device-token` | register/refresh an installation token (`token`, `platform`) | signed-in |
| POST | `/notifications/device-token/remove` | remove the caller's device token on sign-out (token in JSON body) | signed-in |
| DELETE | `/notifications/device-token?token=...` | legacy removal route; avoid for new clients because tokens can enter URL logs | signed-in |

## 7. Backend implementation guide

The backend persists an inbox notification before attempting push delivery. FCM is best-effort (no durable retry outbox yet), so the inbox remains the source of truth if a provider call fails.

## 8. Notification repository contract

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

The production app uses `RemoteNotificationsRepository`; notification content is fetched from the authenticated backend API.

## 9. Production configuration

1. Configure Android/iOS Firebase resources, APNs, and secret-managed backend credentials using [`docs/FCM_SETUP.md`](../../../docs/FCM_SETUP.md).
2. Do not commit Firebase service-account files or generated configuration containing sensitive values.
3. Run the client token API tests and backend notifications integration tests; verify delivery on physical Android/iOS devices before release.

## 10. Testing

`test/features/notifications_bloc_test.dart`.
