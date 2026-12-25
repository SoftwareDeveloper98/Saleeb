# Social profiles and friends

> **Status (2026-12-24): remote API backed.** `RemoteSocialRepository` (`data/remote_social_repository.dart`) calls the authenticated API for profiles (including `canChat`), friend requests/relations (`pending`, `accepted`, `rejected`, `cancelled`, removed), mutual friends, avatar requests and bios; the server enforces family isolation and "students only" rules. Sections below mentioning `MockSocialRepository`, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only · 🧭 planned. Social profiles, friendships, and interaction comments are backed by the API in this repository; the endpoint summary below is a legacy reference.

## 1. Overview

Family-scoped friend requests, friends list and public social profiles (bio, hobbies, avatar).

**Implemented:** send/cancel/accept/decline/unfriend between active members of the same family, profile view, student bio/hobby selection, and avatar requests with staff approval.
**Planned / not implemented:** suggestions, privacy settings (🧭).

## 2. User flow

Profile → Add friend → other side accepts in Friends (`/shared/friends`).

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (`RemoteSocialRepository`) → `presentation/` (pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/social/
  data/mock_social_repository.dart
  domain/social_domain.dart
  presentation/profile_pages.dart
```

## 4. Data models

`SocialProfile`, `FriendsOverview`, `FriendStatus` (`social_domain.dart`).

## 5. JSON examples

This feature has no JSON seed of its own; its data comes from other features (see section 8).

## 6. Legacy backend API sketch (current endpoints are documented in backend API docs)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/users/{id}/social` | profile + friend status | signed-in (child-safety visibility) |
| GET | `/friends` | overview | signed-in |
| POST | `/friends/{userId}/request`  `/accept`  `/decline` | requests | signed-in |
| DELETE | `/friends/{userId}` | unfriend / cancel | signed-in |
| PATCH | `/me/social` | bio, avatar | self |

## 7. Backend implementation guide

Friend edges as rows `(a,b,status)`; check child-safety rules before allowing a request.

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class SocialRepository {
  Future<Result<SocialProfile>> profile(AppUser viewer, String userId);
  Future<Result<FriendsOverview>> overview(AppUser viewer);
  Future<Result<void>> sendRequest(AppUser viewer, String userId);
  Future<Result<void>> cancelRequest(AppUser viewer, String userId);
  Future<Result<void>> accept(AppUser viewer, String userId);
  Future<Result<void>> decline(AppUser viewer, String userId);
  Future<Result<void>> unfriend(AppUser viewer, String userId);
  Future<Result<void>> updateProfile(AppUser viewer, {String? bio, String? avatar});
}
```

`MockSocialRepository` (`social_graph_v1`).

Local-storage keys used: `social_graph_v1`.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).

## 10. Testing

No dedicated test.

> Friends are `Friendship` records (see `features/my_account/domain/my_account_core.dart`): states, same-family eligibility, mutual friends and search.

## Student bio and hobbies

Students choose up to three bio statements from the supplied bilingual list and select hobbies from the multi-select list. Saving updates both fields directly on their own profile—no approval queue is involved. The dedicated `PUT /me/profile/bio` endpoint accepts only phrase IDs, the selected language and hobby values; protected account fields remain unavailable from this route. Students do not get free-form text entry; the app-wide keyboard guard remains in force on every screen.

## Family friendships and student mentions

Friend discovery returns active users in the same family across roles. Friend requests are permitted between any two active family members; the server still rejects self-requests and cross-family requests. Students can use the @ picker in the predefined comment sheet to choose an existing friend, then select a configured comment without opening the keyboard. The chosen friend is mentioned in the comment snapshot and receives an in-app notification. The backend verifies the accepted friendship before publishing the mention.

## Student profile-picture approval

Students may choose/upload a picture from their own social profile. The image is stored as a pending request and does not replace the visible profile picture until an assigned servant (or higher-scope staff member) approves it. Servants review the current and requested images from Profile picture approvals; rejection clears the request without changing the existing picture. Replacing an outstanding request updates the pending image.

Backend routes: `POST /me/profile/avatar-request`, `GET /profile/avatar-requests`, and `POST /profile/avatar-requests/{studentId}/review`. Server-side student-scope checks apply to the review queue and decisions.
