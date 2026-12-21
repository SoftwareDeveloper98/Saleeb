# Chat

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Private and group conversations with read state, reactions and search, restricted by child-safety rules (students talk only to in-scope staff; groups containing students need staff).

**Implemented:** conversations, room, send, react, contacts, start private, create group, search.  
**Planned / not implemented:** realtime transport (WebSocket/SignalR), attachments upload, typing indicators (🧭).

## 2. User flow

Chat list → room → send; New chat → pick contact or create group (staff-only for groups with students).

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/chat/
  data/remote_chat_repository.dart
  domain/chat_domain.dart
  presentation/cubit/chat_cubits.dart
  presentation/pages/chat_pages.dart
```

## 4. Data models

`ChatMessage`, `ChatConversation`, `ChatRoom` (`chat_domain.dart`).

## 5. JSON examples

Real seed record from `assets/mock/chat/conversations.json`:

```json
[
  {
    "id": "CV-01",
    "type": "group",
    "title": "أسرة تانية إعدادي (أ)",
    "memberIds": [
      "STU-0001",
      "STU-0002",
      "STU-0003",
      "STU-0004",
      "SRV-0001",
      "SRV-0003"
    ],
    "createdBy": "SRV-0001"
  }
]
```

Real seed record from `assets/mock/chat/messages.json`:

```json
[
  {
    "id": "MS-01",
    "conversationId": "CV-01",
    "senderId": "SRV-0001",
    "text": "أهلاً بيكم يا شباب في جروب الأسرة",
    "minutesAgo": 300,
    "media": null,
    "readBy": [
      "SRV-0001",
      "STU-0001",
      "STU-0002"
    ],
    "reactions": {
      "STU-0001": "👍"
    }
  }
]
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/chat/conversations` | list | signed-in |
| GET | `/chat/conversations/{id}` | room + messages | member |
| POST | `/chat/conversations/{id}/messages` | send | member |
| PUT | `/chat/messages/{id}/reaction` | react | member |
| GET | `/chat/contacts` | allowed contacts | signed-in |
| POST | `/chat/private`  ·  `/chat/groups` | start | child-safety rules |
| GET | `/chat/search?q=` | search | signed-in |

## 7. Backend implementation guide

Enforce who-can-message-whom on the server; use a realtime hub for delivery and keep REST for history. Persist read receipts per (message, user).

## 8. Current implementation

Repository contract (from source):

```dart
abstract interface class ChatRepository {
  Future<Result<List<ChatConversation>>> conversations(AppUser viewer);
  Future<Result<ChatRoom>> room(AppUser viewer, String conversationId);
  Future<Result<void>> send(
    AppUser viewer,
    String conversationId,
    String text, {
    String? media,
  });
  Future<Result<void>> react(AppUser viewer, String messageId, String? emoji);
  Future<Result<List<PersonInfo>>> contacts(AppUser viewer);
  Future<Result<String>> startPrivate(AppUser viewer, String otherId);
  Future<Result<String>> createGroup(
    AppUser viewer,
    String title,
    List<String> memberIds,
  );
  Future<Result<List<ChatMessage>>> search(AppUser viewer, String query);
}
```

`RemoteChatRepository` (Dio calls to the backend chat API).

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).
4. Add a realtime subscription in the cubit; keep `send` idempotent with a client message id.

## 10. Testing

Child-safety rules are covered in `test/core/rbac_test.dart` only partially; chat has no dedicated test.
