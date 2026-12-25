# Chat

## Status

Chat is backed by the Saleeb API through `RemoteChatRepository`. Conversations, messages, reactions, contacts, private/group creation, search, message reporting, and private-chat blocking are implemented. Child-safety and membership rules are enforced by the server. Chat message sends do not currently create inbox or push-outbox notifications; other features' notifications use the durable push outbox and require Firebase/APNs credentials — see [`docs/FCM_SETUP.md`](../../../docs/FCM_SETUP.md) and [`docs/PRODUCTION_READINESS.md`](../../../../docs/PRODUCTION_READINESS.md).

Not implemented: realtime transport (WebSocket/SignalR), typing indicators, chat push rows, a dedicated in-chat attachment picker (messages carry a validated `mediaUrl` reference uploaded through `POST api/v1/media`), and server paging beyond the newest 500 messages.

## Architecture

```text
lib/features/chat/
  domain/chat_domain.dart                 models and ChatRepository contract
  data/remote_chat_repository.dart        authenticated Dio/API integration
  presentation/cubit/chat_cubits.dart     async state and mutations
  presentation/pages/chat_pages.dart      conversation list, room, safety actions
```

`ChatRepository` is registered from `lib/app/injection_container.dart`; the API contract lives in `Saleeb Backend/src/Saleeb.Api/Features/ChatController.cs` and service rules in `Saleeb Backend/src/Saleeb.Application/Features/ChatService.cs`.

## API contract

Base path `/api/v1`; all routes require a bearer token. Standard Saleeb problem responses and error codes are used.

| Method | Path | Purpose |
|---|---|---|
| GET | `/chat/conversations` | List the caller's conversations and unread counts. |
| GET | `/chat/conversations/{id}` | Open a member-only room, mark it read, and return the newest 500 messages chronologically. Includes whether the caller blocked the other private-chat participant. |
| POST | `/chat/conversations/{id}/messages` | Send a text/media reference; private messaging is rejected if either user blocked the other. |
| PUT | `/chat/messages/{id}/reaction` | Add/remove the caller's reaction. |
| POST | `/chat/families/{familyId}/messages/{id}/report` | Report a message from a conversation the caller belongs to into that family's moderation queue. |
| GET | `/chat/contacts` | List permitted contacts. |
| POST | `/chat/conversations/private` | Start/reuse a private conversation, subject to safety and block rules. |
| POST | `/chat/conversations/group` | Create a supervised group (staff only, at least three members). |
| GET | `/chat/search?q=` | Search messages in the caller's conversations. |
| PUT / DELETE | `/community/blocks/{userId}` | Block/unblock a user. A block prevents private chat creation and sending in either direction. |

Message reports are family-scoped, require the reporter to be a member of the conversation, reject self-reports and duplicate open reports, and retain a message excerpt for moderation. Moderators use the existing community reports queue and its audit actions. Group chat delivery itself is not altered by a one-to-one block.

## Safety rules

- Students cannot start private conversations with other students.
- Staff/student direct messages require an allowed shared family relationship; administrators retain the existing role rules.
- Groups with students require staff supervision and are staff-created.
- Private messages are hidden behind member-only 404 behavior; a block prevents sending/starting private conversations from either side.
- A user can report another participant's message; report handling and removals use the existing family-scoped moderation permissions and audit log.
- UI checks are convenience only. The API remains authoritative.

## Verification

`Saleeb Backend/tests/Saleeb.IntegrationTests/ChatTests.cs` covers membership isolation, child-safety rules, report scope and duplicate handling, block/unblock enforcement, and the latest-500 chronological history window. Run the backend integration suite with `dotnet test Saleeb.sln -c Release`. Flutter behavior should also be checked with `flutter test` and on physical devices before a public release.
