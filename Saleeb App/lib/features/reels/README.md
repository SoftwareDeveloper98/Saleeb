# Reels

**Status:** connected to the authenticated API. Reels are family-scoped photo/video community posts. The backend enforces visibility, role permissions, student publishing switches, moderation and per-family interaction settings. Flutter provides a vertical full-screen player with API paging, active-video autoplay/looping, next-video preparation, background/off-screen pause, feed-wide mute, tap-to-pause, double-tap reaction, seekable progress, likes/reactions, comments, saves, shares and real upload progress. Demo seed data provides six family-one video posts for feed and swipe testing, using the sample video URLs already present in the seed set.

## Flutter architecture

- `domain/reels_domain.dart`: `Reel`, upload progress and `ReelsRepository` contract.
- `data/remote_reels_repository.dart`: maps API post DTOs and calls the backend.
- `presentation/cubit/reels_cubit.dart`: paged feed and upload state.
- `presentation/pages/reels_page.dart`: vertical player, actions, comments and upload screen.
- `lib/app/injection_container.dart`: registers the remote repository.

## Backend contract

All endpoints use `/api/v1` and bearer authentication. Family membership and permissions are checked by the server; the family ID sent by Flutter is not trusted as authorization.

| Method | Path | Purpose |
|---|---|---|
| GET | `/families/{familyId}/community/posts?kind=reel&page=1&pageSize=8` | Unified, newest-first photo/video feed with stable paging and interaction metadata. `kind=reels` is also accepted; `aroundId` places a shared reel on the initial page. |
| POST | `/media` (multipart `file`, `familyId`) | Validates and stores an uploaded image/video; response includes a public media URL. |
| POST | `/families/{familyId}/community/posts` | Publishes `{ text, mediaUrl, kind, durationSeconds?, thumbnailUrl? }`. For video/photo posts the backend applies Reels publishing permissions. |
| PUT / DELETE | `/families/{familyId}/community/interaction/reel/{id}/reaction` | Set or clear the caller's reaction. |
| POST | `/families/{familyId}/community/interaction/reel/{id}/save` | Toggle the caller's saved state. |
| POST | `/families/{familyId}/community/interaction/reel/{id}/share` | Record a share and return the server-side total. |
| GET / POST | `/families/{familyId}/community/posts/{id}/comments` | Read and add comments; students use the configured predefined-comment flow. |

Staff need `community.reels_create` to publish photo/video content. Students need their effective Reels publishing grant/default (`reels`), independent of the Community text-post setting. UI gates are hints only; server checks remain authoritative.

## Upload and delivery notes

Flutter streams file bytes to `/media`, reports transfer progress, then creates the post. A failed post request can leave an unreferenced media asset, so a production deployment should add orphan cleanup. Image uploads have embedded metadata stripped (JPEG/PNG/WebP; no re-encode, GIF unchanged) and videos are stored byte-for-byte after magic-byte/type/size checks; transcoding, adaptive HLS/DASH renditions, CDN delivery, malware scanning and automated poster-frame generation are not implemented yet. Configure media storage and its public base URL before production use, and enforce suitable reverse-proxy request limits.

## Tests

- `Saleeb App/test/reels/reels_flow_test.dart`: response mapping, unified paging, interactions and upload contract.
- `Saleeb App/test/reels/reels_cubit_test.dart`: feed state, paging and stale-request behavior.
- Backend integration tests exercise publishing policy and API authorization.
