# Unified media (images) — management library + device upload

One selector, one library, one reference format. The management side is an
on-device catalog (`MediaLibrary` + `LocalMediaStorage` in `SharedPreferences`);
device-picked files and local/blob refs are uploaded to the backend with
`media_upload.dart` (`POST api/v1/media`), which returns a served `/media/...`
URL stored as an external ref. Server-side validation, image metadata stripping (no
re-encode) and per-user quotas apply to those uploads.

## Source types (`MediaSourceType`)
| Type | Ref stored by features | Notes |
|---|---|---|
| bundled | `assets/images/...` | Listed in `BundledMedia`. Read-only: never replaced/deleted at runtime. |
| uploaded | `media://<id>` (catalog) or `/media/...` URL (server) | Catalog bytes live in `MediaStorage` (`LocalMediaStorage` = local device storage); no device path is ever kept. `media_upload.dart` uploads a device-picked file/blob (`mediaNeedsUpload`) and returns the server URL. |
| external | `https://...` | Stays a link; never downloaded. |
Features keep storing a plain string (see `MediaRef`), so existing data keeps working.

## Parts
- `media_selector.dart` — `showMediaSelector` / `pickManagedImage`: tabs Upload · URL · App images, preview, confirm. Tabs shown depend on `media.*` rights.
- `media_fields.dart` — `MediaImageField` (one image) and `MediaGalleryField` (ordered gallery, first = main, make-main / replace / remove / drag to reorder).
- `media_library.dart` — `MediaLibrary`: browse, upload, addUrl, select, update, replace, delete, usages, audit. `MediaStorage` abstraction (`LocalMediaStorage` keeps the catalog on device).
- `media_upload.dart` — `mediaNeedsUpload` / `resolveMediaUrl`: uploads local file/blob refs via multipart `POST api/v1/media` (`file`) and returns the server URL. Used by remote repositories when a device-picked image is saved.
- `media_validation.dart` — pure checks. File type from **bytes** (JPG/PNG/WebP/GIF); SVG/HTML/exe refused; renamed files caught; size limit; URL must be http(s), no credentials.
- `media_policy.dart` — default `media.*` per role.
- UI: `features/media/presentation/media_library_page.dart` (`/dash/media`, `/staff/media`).

## Server uploads (`POST api/v1/media`)
- Accepts multipart `file` and optional `familyId`; returns `{ url }`.
- Validates size/extension/content-type/magic bytes and media references; image containers (JPEG/PNG/WebP) are stripped of embedded EXIF/XMP/text metadata (GPS, device ids) by `MediaMetadataSanitizer` without touching compressed image data (GIF and unparseable files pass unchanged); videos are type/size/magic-byte checked. Transcoding, malware scanning and object storage remain external.
- Per-user quotas: `Storage:MaxFilesPerUser=500`, `Storage:MaxBytesPerUser=512 MB`; exceeding either returns `409 storage_quota_exceeded`.
- Files are served from `/media/<random-name>` with `nosniff`; original names are never used on disk. Mount a persistent volume and back it up or move to object storage/CDN.

## Permissions (module `media`)
`view, upload, add_external_url, select_existing, replace, delete, reorder, manage_library, manage_shared_assets`.
Defaults: Admin all · Secretary all except `manage_shared_assets` · Assistant view/upload/url/select/replace/reorder · Servant view + select_existing only (upload/URL need an explicit grant) · Student none.
`delete` and `manage_shared_assets` are sensitive; `manage_shared_assets` is admin-only. The feature that uses the image keeps its own permission (uploading is not publishing).

## Family isolation
Every uploaded/URL asset has a `familyId` (or none = shared). Browsing returns bundled + shared + the actor's families only. Another family cannot select, replace, rename or delete it. An admin working outside a family uploads **shared** media. Reusing an image never copies or re-owns it.

## Usage tracking and safe delete
Features call `syncUsages` / `replaceUsages` (Shop products do, from real data). `delete` is refused while any usage exists; removing a reference from one feature only drops that usage. **No "replace then delete" workflow yet.**

## Integrated now
Shop product gallery · Shop offer banner · Shop category image (new `image` field, shown on the student shop chips) · Home page sections/banners · Onboarding and tour illustrations · Daily-verse image · Events cover · Competitions/Achievements cover (gami editors) · Hot campaigns (banner + widget image, GIF allowed) · Season content banner · Season theme backgrounds/banners/decorations (GIF allowed).
Student-facing pickers (profile photo, posts, reels, chat) use `pickMedia` then upload through `media_upload.dart` when saving to the API.

## Not done / limitations
- Not moved: notifications artwork, lucky-wheel art, community attachments by staff — these screens have no image field today, so nothing was added.
- No cropping UI and no aspect-ratio editor; display fit/position fields exist on `MediaAsset` (`setDisplay`) but are not exposed in the selector UI. Images are never distorted (cover/contain only).
- Image dimension validation is not implemented (bytes/size/type only); no real URL probing beyond loading the preview in the picker.
- The on-device catalog (`MediaLibrary` + `LocalMediaStorage`) is still local to the device; there is no server CRUD/list endpoint for the catalog itself — only device uploads, server sanitization/quotas and serving are remote.
- Upload progress/cancel is not shown in the management picker (`media_upload.dart` awaits the single request).

## Backend status
`POST api/v1/media` is live; catalog listing/CRUD endpoints (`GET /api/v1/media`, `PATCH/DELETE /api/v1/media/:id`, `/usages`) do not exist. The device catalog remains the management seam until such endpoints exist.
