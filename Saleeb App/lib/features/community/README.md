# Community feed

> **Status (2026-12-24): remote API backed.** `RemoteFeedRepository` (`data/remote_feed_repository.dart`) and `RemoteInteractionRepository` (`data/remote_interaction_repository.dart`) call the authenticated API (posts, comments, likes, reports, blocks, publishing grants, comment templates, reel metadata). Sections below mentioning mock seed files, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Posts, comments/replies, reactions, edit/delete, report, block. Moderation is performed through `management/` (reports are reviewed there).

**Implemented:** paged feed and thread, create/edit/delete, eight configurable reactions, comments + replies + likes, report (post/comment/profile/media), block user and text filter. Tap a post to apply Like; hover (or press and hold on touch devices) to choose Like, Love, Happy, Laugh, Sad, Angry, Pray or Clap. Feed videos auto-play muted after scrolling settles when they are the most-visible item; playback pauses while scrolling, when another video takes focus, when the route is covered, and when the app backgrounds. The inline player supports play/pause, sound, scrubbing and full-screen viewing.
**Planned / not implemented:** hashtags and reliable video playback for uploaded `media://` blobs without a playable URL. Student @mentions in predefined comments are implemented for accepted friends.

## 2. User flow

Feed → post → react/comment; ⋯ menu → report/block. Reports go to the moderation queue (`/dash/moderation`, `/staff/moderation`).

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/community/
  data/mock_feed_repository.dart
  domain/feed_domain.dart
  presentation/cubit/feed_cubits.dart
  presentation/pages/feed_page.dart
  presentation/pages/moderation_page.dart
  presentation/pages/post_detail_page.dart
  presentation/widgets/post_widgets.dart
```

## 4. Data models

`FeedPost`, `FeedComment`, `PostThread`, `ContentReport` (`feed_domain.dart`).

## 5. JSON examples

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

Real seed record from `assets/mock/community/comments.json`:

```json
[
  {
    "id": "CM-01",
    "targetType": "post",
    "targetId": "FP-01",
    "parentId": null,
    "authorId": "STU-0001",
    "text": "حاضر يا أبونا!",
    "minutesAgo": 30,
    "reactions": {
      "like": 2
    }
  }
]
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/feed` | posts visible to the caller | signed-in |
| GET | `/posts/{id}` | thread | signed-in |
| POST | `/posts` | create | signed-in (child-safety rules) |
| PATCH/DELETE | `/posts/{id}` | edit/delete | owner or `reports.remove_content` |
| PUT | `/posts/{id}/reaction` | react | signed-in |
| GET/POST | `/{targetType}/{id}/comments` | list/add | signed-in |
| POST | `/comments/{id}/like`  ·  DELETE `/comments/{id}` | like / delete | signed-in / owner or staff |
| POST | `/reports` | report content | signed-in |
| POST | `/users/{id}/block` | block | signed-in |

## 7. Backend implementation guide

Apply child-safety visibility rules on the server (`core/auth/child_safety.dart` is the specification). Run the text filter server-side and store reports with `status`, `ownerId`, `createdAt` to feed moderation.

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class FeedRepository {
  Future<Result<List<FeedPost>>> getFeed(AppUser viewer);
  Future<Result<PostThread>> getThread(AppUser viewer, String postId);
  Future<Result<void>> createPost(
    AppUser viewer, {
    required String text,
    List<String> media,
  });
  Future<Result<void>> editPost(AppUser viewer, String id, String text);
  Future<Result<void>> deletePost(AppUser viewer, String id);
  Future<Result<void>> react(AppUser viewer, String postId, String? reaction);
  Future<Result<void>> addComment(
    AppUser viewer,
    String targetType,
    String targetId,
    String text, {
    String? parentId,
  });
  Future<Result<void>> likeComment(AppUser viewer, String commentId);
  Future<Result<void>> deleteComment(AppUser viewer, String commentId);
  Future<Result<List<FeedComment>>> comments(
    AppUser viewer,
    String targetType,
    String targetId,
  );
  Future<Result<void>> report(
    AppUser viewer,
    String targetType,
    String targetId,
    String reason,
  );
  Future<Result<void>> blockUser(AppUser viewer, String userId);
  Future<Result<List<ContentReport>>> reports(AppUser viewer);
  Future<Result<void>> resolveReport(
    AppUser viewer,
    String reportId, {
    required bool removeContent,
  });
}
```

`MockFeedRepository` implements both `FeedRepository` and `ModerationRepository`.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).

## 10. Testing

No dedicated test; recommended: moderation review (remove/warn) cases.

---

## 11. Student publishing, interactions and predefined comments (Community + Reels)

Community and Reels share one engine (`domain/interaction_core.dart`, `domain/interaction_repository.dart`, `data/interaction_store.dart`, `data/mock_interaction_repository.dart`). Everything in this section is **implemented against the mock layer**; the server side is **proposed only** (section 11.8).

### 11.1 Who may publish

| Role | Posts | Reels | Default |
|---|---|---|---|
| Admin, Secretary | yes | yes | all `community.*` actions |
| Assistant secretary | yes | yes | own content + may enable students |
| Servant | yes | yes | own content; cannot enable students unless granted |
| **Student** | **no** | **no** | off for both, independent switches |

The UI reads effective publishing access to hide unavailable create controls: students use the self-only `GET /families/{familyId}/community/publish-self` result, while staff controls use their effective `community.create` / `community.reels_create` permission. This is presentation only; the server still checks every create request and a hidden button is never the security guard. The coarse `Permission.createPost` was removed from the student row of the RBAC matrix, so a student has no publishing right except an explicit grant.

`PublishGuard.may` for staff = the coarse right **and** `community.create` / `community.reels_create` in their own family (`AccessEngine`). For students = `PublishRules.studentMay`: a per-student record wins over the family default (`studentId = '*'`); with neither, the answer is **false**. Revoking applies on the next call (nothing is cached).

### 11.2 How managers enable students

Dashboard `/dash/community` and phone `/staff/community` → tab **Student publishing**:
- *Family default* switches (Admin and Secretary only).
- *Per student* checkboxes, one for posts and one for Reels. An Assistant or an authorized Servant only sees the students in their scope.

`setStudentPublishing` validates the student's REAL family (never the `familyId` the screen sends) and needs `community.students_community_create` / `community.students_reels_create` for that student (`AccessScope.student`). A secretary of another family, a student, or a servant without the right gets `UnauthorizedFailure`.

### 11.3 Reactions, share, save

- Reactions catalog per family (`InteractionSettings.reactions`): like, love, happy, laugh, sad, angry, pray, clap; each can be switched off, with name and emoji. One row per (content, user) in `InteractionStore`, so a duplicate is impossible; picking the same reaction again removes it; picking another changes it. Counts are computed from the rows.
- Per family and per kind (Community / Reels) managers can switch off react, share, save and comment **for students** (`community.manage_settings`).
- Save/unsave is one store for both kinds; **Saved** (`/shared/saved`, entry in More and on the Reels page) has two tabs, posts and Reels. Only the caller's own rows are read, and items no longer visible are dropped.
- **Share** copies the deep link (works on web and phone). The native `share_plus` dependency is present, but a native share sheet is not wired into the community actions yet.

### 11.4 Controlled comments for students

Students have **no text field and no keyboard** for comments: `PredefinedCommentSheet` shows category chips → comments of the category → a preview → **Send**. The app-level `StudentKeyboardGuard` prevents editable descendants from receiving focus throughout student sessions, including the dedicated chip-based bio-and-hobbies editor; logged-out and staff flows remain editable. Text-based search, chat composition, and comment entry remain disabled for students. `InteractionRepository.submitPredefined(viewer, kind, contentId, templateId)` takes **no text parameter**. It re-resolves the template for that family and kind (`CommentRules.resolve`), so a disabled, deleted, other-family or other-scope template is rejected even if its id is sent by hand. `FeedRepository.addComment` rejects students with `comment.predefinedOnly`. The demo backend seeds 86 active bilingual starter templates across its two demo families; staff are prompted to keep added templates age-appropriate and free of profanity, insults, sexual content, and private/sensitive details.

A published `ContentComment` stores the template id **and a text snapshot** (`textArSnapshot`, `textEnSnapshot`); editing or deleting the template later never changes history. Staff keep free-text comments. Post comments are windowed (20 at a time) and `InteractionRepository.commentsPage` is page-shaped for the future API.

### 11.5 Comment engine management

Tab **Predefined comments**: categories (ar/en name, emoji, order with up/down, active, scope *both / community / reels*) and their comments (ar/en text, emoji, order, active), plus a live **What students see** preview per kind. Each family has its own configuration; Admin manages any family, a Secretary her own, Assistant/Servant only within their scope and rights (`community.manage_comment_categories`, `community.manage_comment_templates`). A template can only be attached to a category of the same family. Deleting a category removes its comments but not comments already sent.

### 11.6 Family isolation

A post or Reel belongs to its author's family. `PublishGuard.seesFamily` is used by the feed, Reels, saved, reactions and comments: Admin sees all, everybody else only their own family (staff also families they were granted); content without a family stays public. An id from another family behaves as **not found**. No repository trusts a `familyId` from the UI: it is always re-derived from the signed-in user or the content.

### 11.7 Models

`CommunityPost` (= `FeedPost`), `Reel`, `ContentReaction` (`InteractionStore` rows `{k, u, r}`), `ContentComment`, `SavedContent` (`{userId, contentType, contentId, familyId, createdAt}`), `CommentCategory`, `PredefinedComment`, `StudentPublishGrant` (`StudentPublishingPermission`: `familyId, studentId|'*', community, reels, grantedBy, updatedAt`), `InteractionSettings`, `ReactionDef`. All are plain Dart with `fromJson/toJson`. Seeds: `assets/mock/community/ci_*.json` (two families; FAM-001 has students off by default with one granted exception).

Permissions (module `community`, in the granular permission screens): `view, create, publish, edit_own, edit_any, delete_own, delete_any, manage_comments, manage_comment_categories, manage_comment_templates, reels_create, reels_publish, reels_edit_own, reels_edit_any, reels_delete_own, reels_delete_any, reels_manage_comments, students_community_create, students_reels_create, manage_settings`.

### 11.8 PROPOSED ASP.NET API (does not exist yet)

```
GET    /api/community/posts?cursor=&limit=            GET /api/reels?cursor=&limit=      (server filters by caller's family)
POST   /api/community/posts                           POST /api/reels                    (403 unless the caller may publish)
PUT    /api/content/{kind}/{id}/reaction              body { reaction: "love" | null }   (upsert, unique (kind,id,user))
POST   /api/content/{kind}/{id}/share
PUT    /api/content/{kind}/{id}/save                  body { saved: true|false }
GET    /api/me/saved?kind=community|reel&cursor=
GET    /api/content/{kind}/{id}/comment-options       -> categories + templates for the caller's family and kind
POST   /api/content/{kind}/{id}/comments              body { predefinedCommentId }  (server copies the text snapshot; NO free text for students)
GET    /api/content/{kind}/{id}/comments?cursor=
GET    /api/families/{fid}/comment-categories         POST/PUT/DELETE, PUT .../order
GET    /api/families/{fid}/predefined-comments        POST/PUT/DELETE, PUT .../order
GET    /api/families/{fid}/student-publishing         PUT /api/families/{fid}/student-publishing/{studentId}  body { community?, reels? }
PUT    /api/families/{fid}/student-publishing/default
GET/PUT /api/families/{fid}/interaction-settings
```

Server rules to implement: derive the family from the token and the entity (never from the body); re-check `community.*` permission and scope on every call; unique indexes on reactions `(kind, contentId, userId)` and saves `(userId, kind, contentId)`; store `predefinedCommentId`, `textArSnapshot`, `textEnSnapshot`, `familyId` on each comment; return 404 for another family's content.

### 11.9 Implemented vs. future work

Implemented (mock, in the app): everything above, including enforcement in the repositories, UI, management pages, seeds, translations, tests.
Not done / needs a backend or a package: the real API and database; native share sheet (`share_plus`); real-time counters; moderation-queue review of student posts (not requested); a server-side audit log of grant changes; notification when a manager enables publishing.

### 11.10 Tests

- `test/community/interaction_core_test.dart` — pure rules (defaults off, independent switches, per-student vs family default, revoke, other family, scope, disabled templates, snapshots, validation, reactions catalog). **15 tests passed** in the pure-Dart harness.
- `test/community/interaction_flow_test.dart` — through the real repositories on the mock JSON: students cannot publish by default (posts and Reels), staff can, secretary enables and revokes, other family's secretary and servants are refused whatever `familyId` is sent, family isolation of feed/Reels/ids, no free-text comments for students, snapshot kept after editing a template, scope separation, disabled/other-family templates refused, reactions (set/change/remove, no duplicates), per-family share switch, saved split by kind. **Written but NOT run yet — it needs `flutter test`** (asset bundle).
