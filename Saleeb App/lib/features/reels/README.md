# Reels

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Vertical full-screen short videos with like/save/share-count and a simulated upload.

**Implemented:** feed, like, save, share (copies a link), simulated upload progress.  
**Planned / not implemented:** real upload, transcoding, comments on reels (🧭).

## 2. User flow

Reels tab → swipe → like/save/share; `/shared/reels-upload` → pick video → progress.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/reels/
  data/mock_reels_repository.dart
  domain/reels_domain.dart
  presentation/cubit/reels_cubit.dart
  presentation/pages/reels_page.dart
```

## 4. Data models

`Reel`, `UploadProgress` (`reels_domain.dart`).

## 5. JSON examples

Real seed record from `assets/mock/media/reels.json`:

```json
[
  {
    "id": "RL-01",
    "badge": "اختيار خدام الأسرة",
    "title": "المحبة مش كلام وبس",
    "subtitle": "حركة صغيرة منك ممكن تفرّح حد.",
    "durationSeconds": 35,
    "thumbnail": "assets/images/saleeb/reel_thumb.jpg",
    "likes": 42,
    "videoUrl": "https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4",
    "authorId": "SRV-0001",
    "saves": 3,
    "shares": 1
  }
]
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/reels` | feed | signed-in |
| POST | `/reels/{id}/like`  `/save`  `/share` | interactions | signed-in |
| POST | `/reels` | create (multipart or pre-signed upload) | signed-in, staff review for students (policy) |

## 7. Backend implementation guide

Use pre-signed object-storage uploads + a transcoding job; expose HLS URLs. Count shares server-side.

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class ReelsRepository {
  Future<Result<List<Reel>>> feed(AppUser viewer);
  Future<Result<void>> toggleLike(AppUser viewer, String reelId);
  Future<Result<void>> toggleSave(AppUser viewer, String reelId);
  Future<Result<void>> registerShare(AppUser viewer, String reelId);
  Stream<UploadProgress> upload(
    AppUser viewer, {
    required String title,
    required String description,
    required String media,
  });
}
```

`MockReelsRepository` streams fake `UploadProgress`; videos are public sample URLs.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).

## 10. Testing

No dedicated test.

---

## 11. Student publishing, reactions, save, share and controlled comments

Reels use the same engine as Community; the full description, roles, defaults, API proposal and test list are in `../community/README.md` section 11. Reels-specific points:

- Students are **off by default** for Reels (independent from Community posts). `MockReelsRepository.upload` calls `PublishGuard.may(viewer, ContentKind.reel)`; the upload button is shown only when `canPublish` is true.
- `Reel` now carries `reactions`, `myReaction`, `commentCount`, `familyId`. Tap = love/remove, long press = the family's reaction catalog (`ReelsRepository.react`).
- Save and share go through the same rules as posts (`InteractionStore` + per-family switches); saved Reels appear in the **Saved** page.
- Students comment with predefined comments only (scope *both* or *reels*); the comments sheet shows no text field for them.
- The Reels feed is filtered by the author's family.
