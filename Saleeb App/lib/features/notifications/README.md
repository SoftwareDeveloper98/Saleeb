# Notifications

> **Status (2026-12-24):** remote API backed (`RemoteNotificationsRepository`).
> Backend inbox, device-token APIs and a durable push outbox (`PushOutboxMessages`
> + `PushOutboxWorker`: claims, retries/backoff, dead-letter after max attempts)
> are implemented. FCM code is integrated for Android/iOS, but actual delivery
> requires the Firebase app registrations, APNs setup and backend credentials
> documented in [`docs/FCM_SETUP.md`](../../../docs/FCM_SETUP.md). Web push is not
> enabled. Missing Firebase config is a safe logged no-op that marks outbox rows
> sent.

## 1. Overview

In-app notification inbox for students and servants with read state. Event
announcements, moderation warnings, shop decisions, birthday greetings, team
results and hot campaigns create bilingual notifications (additive `titleEn`/
`bodyEn` fields alongside Arabic `title`/`body`).

**Implemented:** remote inbox list, mark read/all read, notification details,
unread badge, authenticated device-token lifecycle, foreground in-app alerts,
background OS notifications, and safe warm/cold tap routing. Notification
preference switches remain local UI preferences and are not yet enforced by the
backend.

## 2. User flow

Bell icon → list → tap opens detail and marks read; 'mark all' clears the badge.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/`
(`RemoteNotificationsRepository`, authenticated Dio API) → `presentation/`
(BLoC/pages). FCM is isolated behind `core/push/PushService`; dependencies are
wired in `lib/app/injection_container.dart`.

```
lib/features/notifications/
  data/remote_notifications_repository.dart
  domain/entities/app_notification.dart
  domain/repositories/notifications_repository.dart
  domain/usecases/notifications_usecases.dart
  presentation/bloc/notifications_bloc.dart
  presentation/notification_presentation.dart
  presentation/pages/notifications_page.dart
  presentation/widgets/notification_tile.dart
```

## 4. Data models

`AppNotification` (`domain/entities/app_notification.dart`) with id, category,
Arabic `title`/`body`, additive English `titleEn`/`bodyEn`, read state, timestamp,
link/route metadata and payload. The inbox is paged by the backend.

## 5. Backend API contract

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`. The API uses the
RFC 7807 problem response format (`code`, `errors`, `traceId`, `X-Correlation-Id`).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/notifications?page=&pageSize=&unread=` | paged inbox of the caller | signed-in |
| GET | `/notifications/unread-count` | unread badge count | signed-in |
| POST | `/notifications/{id}/read` | mark one read | owner |
| POST | `/notifications/read-all` | mark all read | owner |
| DELETE | `/notifications/{id}` | delete one notification | owner |
| PUT | `/notifications/device-token` | register/refresh an installation token (`token`, `platform`) | signed-in |
| POST | `/notifications/device-token/remove` | remove the caller's device token on sign-out (token in JSON body) | signed-in |
| DELETE | `/notifications/device-token?token=...` | legacy removal route; avoid for new clients because tokens can enter URL logs | signed-in |

The inbox list request loops pages (100/page, max 20 pages) until `hasNext` is
false; the UI renders 25 rows at a time with `WindowedListView`. Notification
payloads are text/link only (no media refs).

## 6. Backend implementation

The backend persists an inbox `Notification` row and a `PushOutboxMessage` (with
deduplication key and localized `TitleEn`/`BodyEn` data) in the same transaction.
`PushOutboxWorker` claims pending rows, dispatches via Firebase when configured,
retries with exponential backoff, dead-letters after `PushOutbox:MaxAttempts` and
emits metrics. The inbox remains the source of truth if push delivery fails. See
`Saleeb Backend/docs/Architecture_and_Audit.md` and `docs/Deployment_Guide.md` §3.

## 7. Notification repository contract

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

The production app uses `RemoteNotificationsRepository`; no mock repository
exists.

## 8. Production configuration

1. Configure Android/iOS Firebase resources, APNs, and secret-managed backend
   credentials using [`docs/FCM_SETUP.md`](../../../docs/FCM_SETUP.md).
2. Do not commit Firebase service-account files or generated configuration
   containing sensitive values.
3. Run the client token API tests and backend notifications/outbox integration
   tests; verify delivery on physical Android/iOS devices before release.

## 9. Testing

`test/features/notifications_bloc_test.dart`, `test/features/notifications/*` and
backend outbox unit/integration suites; the full offline suite passes with
`flutter test --no-pub` and backend `dotnet test Saleeb.sln -c Release`.
