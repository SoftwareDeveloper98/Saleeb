# Social profiles and friends

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Friend requests, friends list and public social profile (bio, avatar).

**Implemented:** send/cancel/accept/decline/unfriend, profile view, bio/avatar update.  
**Planned / not implemented:** suggestions, privacy settings (🧭).

## 2. User flow

Profile → Add friend → other side accepts in Friends (`/shared/friends`).

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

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

## 6. Backend API contract (all PROPOSED)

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

## Student bio builder

The app-wide student keyboard guard remains enabled. On their own social profile, students can build a short bio by selecting up to three approved sentence chips; no text field or keyboard is shown. The dedicated `PUT /me/profile/bio` endpoint accepts only approved phrase IDs, generates the localized bio on the server, and changes no other field.

## Student profile-picture approval

Students may choose/upload a picture from their own social profile. The image is stored as a pending request and does not replace the visible profile picture until an assigned servant (or higher-scope staff member) approves it. Servants review the current and requested images from Profile picture approvals; rejection clears the request without changing the existing picture. Replacing an outstanding request updates the pending image.

Backend routes: `POST /me/profile/avatar-request`, `GET /profile/avatar-requests`, and `POST /profile/avatar-requests/{studentId}/review`. Server-side student-scope checks apply to the review queue and decisions.
