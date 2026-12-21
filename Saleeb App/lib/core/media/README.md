# Unified media (images) — upload, URL, existing app images

One selector, one library, one reference format. Everything below is a **local
mock** (data in device storage); no real upload service exists yet.

## Source types (`MediaSourceType`)
| Type | Ref stored by features | Notes |
|---|---|---|
| bundled | `assets/images/...` | Listed in `BundledMedia`. Read-only: never replaced/deleted at runtime. |
| uploaded | `media://<id>` | Bytes in `MediaStorage` (mock: local storage). No device path is ever kept. |
| external | `https://...` | Stays a link; never downloaded. |
Features keep storing a plain string (see `MediaRef`), so existing data keeps working.

## Parts
- `media_selector.dart` — `showMediaSelector` / `pickManagedImage`: tabs Upload · URL · App images, preview, confirm. Tabs shown depend on `media.*` rights.
- `media_fields.dart` — `MediaImageField` (one image) and `MediaGalleryField` (ordered gallery, first = main, make-main / replace / remove / drag to reorder).
- `media_library.dart` — `MediaLibrary`: browse, upload, addUrl, select, update, replace, delete, usages, audit. `MediaStorage` abstraction.
- `media_validation.dart` — pure checks. File type from **bytes** (JPG/PNG/WebP/GIF); SVG/HTML/exe refused; renamed files caught; size limit; URL must be http(s), no credentials.
- `media_policy.dart` — default `media.*` per role.
- UI: `features/media/presentation/media_library_page.dart` (`/dash/media`, `/staff/media`).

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
Student-facing pickers (profile photo, posts, reels, chat) still use `pickMedia` on purpose: they are not management media.

## Not done / limitations
- Not moved: notifications artwork, lucky-wheel art, community attachments by staff — these screens have no image field today, so nothing was added.
- No cropping UI and no aspect-ratio editor; display fit/position fields exist on `MediaAsset` (`setDisplay`) but are not exposed in the selector UI. Images are never distorted (cover/contain only).
- Image dimension validation is not implemented (bytes/size/type only); no real URL probing beyond loading the preview in the picker.
- Upload progress/cancel: the mock saves instantly, so there is no progress bar.
- Uploaded bytes live in `SharedPreferences` (base64): fine for a mock, **not** for production sizes. Web `blob:` picks are converted to bytes first.
- Widget/flow tests need `flutter test`; only pure logic was run (28 tests).

## Future backend
`POST /media` (multipart) → `{id,url,variants}`, `POST /media/url`, `GET /media?scope&category&q&cursor`, `PATCH/DELETE /media/:id`, `GET /media/:id/usages`. Server must validate type by content, enforce size/dimensions, family scope, and refuse deletes while referenced. Swap `MediaStorage` for an uploader and keep `MediaLibrary`'s methods as the repository seam.
