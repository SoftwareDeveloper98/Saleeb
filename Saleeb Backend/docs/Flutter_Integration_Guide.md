# Flutter Integration Guide

This guide describes how `Saleeb App` (`saleeb_app`) talks to the ASP.NET Core API in this repository. **The Flutter app is already wired to the API and has no mock layer**: every repository registered in `lib/app/injection_container.dart` calls the endpoints below, and failed calls surface a `Failure` instead of falling back to local data. The only exceptions are the Bible/Agpeya readers (bundled asset packs) and onboarding (API with shipped-asset fallback when nothing is published or the server is unreachable), noted in §5.

## 1. Base URL (Production)

`AppConfig` (`lib/core/config/app_config.dart`) reads one compile-time value, so nothing is hard-coded:

| Environment | Command / profile |
|---|---|
| Local API (Visual Studio F5 / `dotnet run`), Android emulator | `flutter run -t lib/main_production.dart --dart-define-from-file=env/production.emulator.json` (`http://10.0.2.2:5299/api/v1/`) |
| Local API, Chrome | `flutter run -d chrome --web-port 8080 -t lib/main_production.dart --dart-define-from-file=env/production.localhost.json` (`http://localhost:5299/api/v1/`) |
| Local API (`--urls http://0.0.0.0:5299`), real phone | `flutter run -t lib/main_production.dart --dart-define-from-file=env/production.device.json` (`http://<PC-LAN-IP>:5299/api/v1/`) |
| **Production** | `flutter build apk --release -t lib/main_production.dart --dart-define=API_BASE_URL=https://api.example.com/api/v1/` |

Always end the base URL with `/` so Dio joins relative paths correctly (`auth/login`, `families/{id}`…). Use a real HTTPS host for deployed builds. The app has one flavor (production); the former testing flavor was removed. The `USE_MOCK_DATA=false` entries still present in `Saleeb App/env/*.env` are historical and ignored by the app. The server must list the web origin in `Cors__AllowedOrigins` for the Flutter **Web/PWA** build (mobile apps are not subject to CORS).

## 2. Request/response rules

* JSON is camelCase. Enums are camelCase strings. IDs are GUID strings. Dates are ISO-8601 UTC with `Z` — parse with `DateTime.parse(s)` (it yields a UTC `DateTime`) and format with `toUtc().toIso8601String()` when sending.
* Nullable fields are always present and `null` when empty.
* Names bridge: `gradeId` = Stage id, `classId` = Group id, `classIds` = every Group id of the user (matches `AppUser`).
* Every list is paged: send `page`, `pageSize` (≤100), `q`, `sort`, `dir`; read `items`, `page`, `pageSize`, `totalCount`, `totalPages`, `hasNext`, `hasPrevious`. For infinite scroll request the next page while `hasNext` is true.
* Every response (success or error) carries `X-Correlation-Id`; error bodies carry the same value as `traceId`. `429` responses additionally carry `Retry-After` (seconds). CORS exposes `X-Total-Count`, `X-Correlation-Id` and `Retry-After`.

```dart
class Paged<T> {
  Paged(this.items, this.page, this.pageSize, this.totalCount, this.totalPages, this.hasNext, this.hasPrevious);
  final List<T> items; final int page, pageSize, totalCount, totalPages; final bool hasNext, hasPrevious;
  factory Paged.fromJson(Map<String, dynamic> j, T Function(Map<String, dynamic>) f) => Paged(
      (j['items'] as List).map((e) => f(e as Map<String, dynamic>)).toList(),
      j['page'], j['pageSize'], j['totalCount'], j['totalPages'], j['hasNext'], j['hasPrevious']);
}
```

## 3. Authentication flow

1. `POST auth/login` `{ "nationalId": "<14-digit National ID>", "password": "…", "deviceId": "<stable id>" }` → `{ user, accessToken, refreshToken, expiresIn }`. Both tokens are stored in the app's `TokenStore`. Login is **National ID + password only** for every role; phone/email/username/legacy codes are not accepted (the server allows the legacy `identifier` key only when `RecoveryOptions.AllowLegacyIdentifiers` is enabled, i.e. Development/Testing).
2. Send `Authorization: Bearer <accessToken>` on every call (`DioClient`'s interceptor does this).
3. On `401` the app calls `POST auth/refresh` `{ "refreshToken": "…", "deviceId": "…" }` once per failed request (concurrent 401s share one call). **The response contains a NEW refresh token — save it.** The old one is dead; sending it again is treated as theft and revokes every session of that user (`401 token_reused`). `ApiRefreshHandler` already stores both rotated tokens before retrying.
4. `POST auth/logout` `{ "refreshToken": "…" }` on sign-out, and `DELETE notifications/device-token?token=…` to stop pushes.
5. `POST auth/change-password` `{ current, next, confirm }` — after success the old access tokens stop working (credential version); log in again to continue. The server requires **≥ 8 characters with letters and digits**; the app mirrors the same rule client-side (`AppConfig.minPasswordLength = 8`, `Validators.passwordIssue`) before submitting.
6. `423 locked` after 5 wrong passwords (10 minutes). `403 account_inactive` for deactivated accounts. `mustChangePassword=true` in `user` means the account has a temporary password.
7. **Personal QR:** `GET auth/me/qr` (any authenticated role) → `{ userId, role, fullName, nationalId, payload, issuedAt, expiresAt }` with a 120-second validity. The app's `features/user_qr` renders it at `/shared/qr` (entry points: More / My Account / Servant Profile).
8. Students self-register with `POST auth/register` (additive fields: `gradeId`/`groupId`, `birthDate` `yyyy-MM-dd`, and for minors optional `guardianName`, `guardianPhone`, `guardianConsent`, plus `acceptedLegalVersion` when consent is required); `GET auth/grades` and `GET auth/grades/{gradeId}/groups` feed the registration form, and `GET auth/teams` returns the searchable football-club catalog. Registration can return a pending receipt (`RegistrationSubmittedDto`) when approval is required.
9. Forgot password uses a short-lived recovery code: `POST auth/password-reset/request` `{ "identifier": "<National ID (legacy identifiers only in Development/Testing)>" }` always returns `200 { "code": "…" }`; `code` is populated in demo/development/testing (`"123456"`), null in other environments where the configured `RecoveryDelivery` provider (`none`/`webhook`/`smtp`, with timeout, retries and per-account cooldown) delivers or records the outcome. `POST auth/password-reset/confirm` `{ identifier, code, newPassword }` returns `204`, revokes refresh tokens and clears any lockout. Invalid/expired code → `400 validation` with `errors.code`; weak password → `400 validation` with `errors.password` (server: ≥ 8 characters, letters + digits).
10. **Legal & account deletion:** `GET legal/documents` (public) lists the current legal documents (`privacy`, `terms`, `community-standards`, version `2026-12-23`); `POST legal/consents` `{ version, guardianName?, guardianPhone? }`, `GET legal/consents/me` and `DELETE legal/consents/me` manage consent for the signed-in user. `POST me/account-deletion` `{ password }` clears PII/content, revokes tokens and soft-deletes relations (`204`; wrong password `401 invalid_credentials`). Public HTML pages: `/privacy`, `/terms`, `/community-standards`, `/account-deletion`, `/legal/{key}`; unauthenticated deletion requests: `POST /api/v1/public/account-deletion-requests` or the form endpoint `/form`.

## 4. Error handling

All errors share one RFC 7807 shape (see `API_Documentation.md`):

```json
{ "type": "https://httpstatuses.io/400", "title": "Validation failed.", "status": 400,
  "code": "validation", "errors": { "field": ["message"] }, "traceId": "00-…" }
```

The app parses this in `ApiError.from(dioException)` (`lib/core/network/api_error.dart`) — `status`, `code`, `title` (fallback `detail`), `errors` — and maps it to `Failure`s in `apiFailure(...)` plus repository-specific business codes. Recommended mapping:

| Status / `code` | Flutter handling |
|---|---|
| connection / timeout | `NetworkFailure` / `DioClient.mapError` |
| 400 / 422 (`validation`, `bad_request`) | `ValidationFailure` — field messages from `errors[field]` where available |
| 401 (`unauthorized`, `invalid_token`, `token_expired`, `invalid_credentials`, `token_reused`) | refresh once, otherwise sign out → `UnauthorizedFailure`; `apiFailure` maps 401 to `UnauthorizedFailure` |
| 403 (`forbidden`, `account_inactive`, business codes) | `UnauthorizedFailure` / feature-specific failure (hide the action; permissions are in `GET permissions/me`) |
| 404 | `NotFoundFailure` (also returned for other families' data) |
| 409 + `code` | `ValidationFailure(message)` or a feature-specific failure, e.g. `insufficient_balance`, `out_of_stock`, `duplicate_submission`, `event_full`, `concurrency_conflict` |
| 423 `locked` | locked-account failure in the auth repository ("try again later") |
| 429 `rate_limited` + `Retry-After` | `TooManyAttemptsFailure` in the auth repository ("try again in a minute"); general calls fall back to `DioClient.mapError` |
| 5xx (`server_error`) | `UnexpectedFailure`; show `X-Correlation-Id` / `traceId` in diagnostics |

JWT failures are written by the authentication handler as the same problem body: no token → `unauthorized`, expired token → `token_expired`, anything else → `invalid_token` (with `WWW-Authenticate`); policy failures → 403 `forbidden`. Exception, JWT and 429 responses are `application/problem+json`; model-state validation on `[Produces("application/json")]` controllers keeps the same body with `application/json`.

```dart
Failure mapError(Object error) => apiFailure(error, business: (api) => switch (api.code) {
  'insufficient_balance' || 'out_of_stock' => ValidationFailure(api.message),
  _ => null,
});
```

## 5. Feature → endpoint map

| Flutter repository / screen | Endpoints (all under `/api/v1`) |
|---|---|
| `AuthRepository`, `MyAccountRepository` (login, register, password) | `auth/login` (`nationalId`), `auth/refresh`, `auth/logout`, `auth/register`, `auth/grades`, `auth/grades/{gradeId}/groups`, `auth/teams`, `auth/me`, `auth/me/qr` (personal QR, 120 s), `auth/change-password`, `auth/password-reset/request`, `auth/password-reset/confirm`; dedicated legal repositories use `legal/documents`, `legal/consents`, `legal/consents/me` (POST/GET/DELETE) and `me/account-deletion` |
| `FamilyRepository`, `OrgRepository` (families, stages, groups, members, tree) | `families`, `families/{id}`, `families/{id}/members`, `families/{f}/stages`, `families/{f}/groups`, `families/{f}/groups/{g}/members`, `families/{f}/org/tree` |
| `AccountsRepository`, `UserAdminRepository`, `StaffRepository` | `accounts` (list/create/update — incl. breakdown fields and `customRoleId`), `accounts/{id}/status`, `accounts/{id}/reset-password` (temporary password is returned **once**), `students`, `students/{id}`, `families/{f}/dashboard`, `families/{f}/gamification/points` |
| `ProfileRepository`, student list/detail | `students?familyId=&groupId=`, `students/{id}` |
| `PermissionRepository`, `RbacStore` | `permissions/catalog`, `permissions/me`, `permissions/users/{id}` (GET/PUT delegation), `permissions/workspace` (GET/PUT; family policies, audit, templates), `permissions/workspace/reset` (POST, admin), `permissions/custom-roles` (GET/PUT; admin writes), `permissions/users/{id}/custom-role` (PUT `{ customRoleId }`, admin only; null/empty clears). `PermissionCatalog.All` is the tested 223-key baseline; `Extended` adds 3 account-import keys and `RuntimeAll` (226 keys) is the enforced runtime set. The app pulls workspace + custom roles after sign-in (`RbacStore.syncFromServer()`) and mirrors custom-role edits best-effort; the server enforces role defaults, custom-role scopes and per-user grants. |
| `AttendanceRepository` | `families/{f}/attendance/sessions` (+ `/{id}`, `/{id}/close`, `/{id}/records/{studentId}`), `attendance/my-qr`, `attendance/scan`, `attendance/my-history`, `families/{f}/attendance/policy`, `…/summary` |
| `CompetitionRepository`, `GamiRepository`, `PointsRepository`, leaderboards, achievements | `families/{f}/gamification/…`: `competitions`, `challenges`, `challenges/{id}/submissions`, `submissions`, `submissions/{id}/review`, `points`, `leaderboard`, `achievements`, `achievements/counts`, `students/{id}/achievements`, `audit`, `config` (GET/PUT), `categories`, `me/overview`, `stats`; competitions accept extras (`titleEn`, `descEn`, `cover`, `stageIds`, `managerIds`, `scoring`, `autoEnroll`, `showLeaderboard`, `prizePoints`, `achievementId`, `milestones`) and multi-group scope (`scope:"groups"`, `groupIds`); challenges accept extras (`requirementsAr/En`, `evidence`, `shopPoints`, `achievementId`, `maxParticipants`, `allowResubmit`). `config.servantMaxPoints` is enforced on challenge creation and point awards. Cross-family and global: `api/v1/gamification/leaderboard`, `api/v1/gamification/cross-family-competitions` (GET/POST, `/{id}` PUT/DELETE, `/{id}/{publish|end|cancel|pause|resume|archive|draft}`, `/{id}/join`, `/{id}/board`, `/{id}/publish-results`; `scope:"crossFamily"` with `familyIds`). |
| `ShopRepository`, `PointsRepository`/`RewardsRepository` (`RemoteRewardsRepository`) | `families/{f}/shop/…`: `products`, `categories`, `offers`, `me/wallet`, `me/wallet/transactions`, `me/orders` (**Idempotency-Key**), `orders`, `orders/{id}/status`, `currency/distribute`, `stats` (the rewards views are backed by shop products + wallet) |
| `FeedRepository`, `InteractionRepository`, `ModerationRepository`, `ReelsRepository` | `families/{f}/community/…`: `posts`, `posts/{id}/like`, `posts/{id}/comments`, `posts/{id}/report`, `reports`, `publish-grants`; posts carry `kind` (`text`/`photo`/`video`), `authorRole` and reel metadata (`durationSeconds`, `thumbnailUrl`), comments carry `authorRole`; reels are community posts of kind `video`/`photo` plus interaction routes; `families/{f}/content-policy`; chat messages can be reported with `POST chat/families/{familyId}/messages/{id}/report` |
| `EngagementRepository` (legacy models) | `api/v1/engagement`: `achievements?familyId=`, `challenges?familyId=`, `challenges/{id}/join` (204, 409 `challenge_ended`), `challenges/{id}/complete` (200, 409 `not_joined`/`already_completed`/`challenge_ended`), `spin/status`, `spin` (200, 409 `already_spun`), `offers`, `rewards/{id}`, `redemptions`, `redemptions/{id}` — backed by the gamification, wheel and shop tables |
| `EventsRepository`, `EventAdminRepository` | `families/{f}/events`, `…/{id}/register`, `…/{id}/registrations` |
| `NotificationsRepository` | `notifications` (inbox rows carry additive `titleEn`/`bodyEn`), `notifications/unread-count`, `notifications/{id}/read`, `notifications/read-all`, `notifications/device-token`. Each notification write also persists a durable `PushOutboxMessages` row delivered by `PushOutboxWorker` (claims, retries, dead-letter) |
| `HomeRepository`, `HomeConfigRepository` | `families/{f}/home/me`, `home/draft`, `home/publish`, `home/history`, `home/history/{id}/restore` |
| `AboutInfoRepository` | `about` |
| `DashboardRepository` | `families/{f}/dashboard` |
| `DailyVerseRepository`, `SeasonRepository`, `InternalOnboardingRepository`, `OnboardingRepository` | daily-verse workflow under `content/verses…`; `seasons…`; tours under `content/tours…`; `onboarding` (published pages are public, editing is admin-only; the app falls back to shipped onboarding pages when nothing is published or the server is unreachable) |
| `ChatRepository`, `SocialRepository`, `WheelRepository`, `HotCampaignRepository`, `ResetRepository`, `UserQrRepository`, legal | `chat/…`, `social/…` (profiles include `canChat`; relation states include `rejected`/`cancelled`), `wheel/…`, `hot-campaigns/…`, password-reset requests under `password-resets/…`, personal QR `auth/me/qr`; legal documents/consents (`legal/documents`, `legal/consents`) and `me/account-deletion` |
| Media picker / upload | `POST media` (multipart field `file`, optional `familyId`) → `{ url }`. The app's local media catalog (`core/media/media_library.dart`, device storage) uploads device-picked/blob/file refs via `media_upload.dart`. Server validates magic bytes/references, strips embedded EXIF/XMP/text metadata from JPEG/PNG/WebP containers (no re-encode; GIF unchanged), enforces per-user quotas (`Storage:MaxFilesPerUser=500`, `MaxBytesPerUser=512 MB`, `409 storage_quota_exceeded`) and serves `/media` with `nosniff`; videos are size/type/magic-byte checked |
| Server-managed Scripture (not used by the app screens) | `bible/home/{userId}`, `bible/chapter`, `bible/search`, `bible/bookmarks/{userId}`, `bible/is-bookmarked/{userId}`, `bible/toggle-bookmark/{userId}`, `bible/mark-read/{userId}`, `bible/{edition}/books…`, `bible/import/chapters`, `agpeya/hours`, `agpeya/prayer/{hourId}` — see `docs/SCRIPTURE.md`. The Flutter Bible/Agpeya screens currently read bundled/imported asset packs (`AssetBibleRepository`, `AssetAgpeyaRepository`). |
| Merged from Backend 2 — Church Management (not wired into the Flutter app) | `church-management/grades`, `classes`, `guardians`, `servants`, `students`, `students/{id}/guardians`, `students/{id}/private-information`, `students/{id}/families`, `students/{id}/servants`, `students/{id}/enrollments`, `classes/{id}/servants` — see `docs/CHURCH_MANAGEMENT.md` |

### Worked examples

**Purchase (idempotent).** Generate the key once per user action (e.g. a UUID when the confirm button is tapped) and reuse it on every retry:

```dart
final key = const Uuid().v4();
final r = await dio.post('families/$familyId/shop/me/orders',
    data: {'productId': id, 'qty': 1},
    options: Options(headers: {'Idempotency-Key': key}));
// 201 first time, 200 + same body on a retry; 409 insufficient_balance | out_of_stock
```

**Attendance QR.** Student: `GET attendance/my-qr` → render `payload` as a QR code and refresh at `expiresAt`. Servant: scan → `POST attendance/scan` `{ "sessionId": "...", "token": "<payload>" }`. Status is `present` or `late` (late after the family's `lateAfterMinutes`); points are awarded once.

**Upload.** `FormData.fromMap({'file': await MultipartFile.fromFile(path), 'familyId': id})` → `POST media`. Limits: images 5 MB, videos 50 MB; types jpg/png/webp/gif, mp4/mov/webm; per-user quotas 500 files / 512 MB (`409 storage_quota_exceeded`). Images are metadata-stripped server-side (embedded EXIF/XMP/text removed; no re-encode). Put the returned `url` into `mediaUrl` of a post/product/event.

**Personal QR.** `GET auth/me/qr` → `{ userId, role, fullName, nationalId, payload, issuedAt, expiresAt }`; display `payload` and refresh before `expiresAt` (120 s).

## 6. Permissions in the UI

`GET permissions/me` returns the caller's effective keys (role default + delegations − denials). Use it to show/hide buttons; the server enforces the same keys, so a hidden button is never the only protection. Students never receive staff keys.

## 7. Scope rules the UI should expect

* A secretary only sees their own family; a servant only their assigned groups/students; a student only themselves and public family content.
* Asking for anything outside that scope returns **404** (not 403). Treat it as "not found" and refresh the list.

## 8. Integration status and remaining gaps

No mandatory Flutter-side change is left for the main app: remote repositories are registered, refresh-token rotation saves both tokens, errors are parsed from the common envelope, and National ID login, personal QR, legal consents, account deletion, registration compliance fields and media uploads are wired. The backend never edits the Flutter project; the open items are:

1. **Password policy aligned:** the client enforces the same ≥ 8 characters with letters and digits rule as the server (`AppConfig.minPasswordLength = 8`, `Validators.passwordIssue`) and shows a strength meter on new-password fields, so weak passwords are caught before a `400 validation` round-trip.
2. **Operations still without a server counterpart** deliberately return `ApiUnsupportedFailure` (never faked): comments on targets other than posts/reels, accounts bulk reassignment / copy-export text with audit / account audit log, user-admin choosing a password on edit or hard-deleting an account (accounts are deactivated instead), and reel uploads from a source that is neither a file nor a blob. Permission workspace and custom staff roles are server-backed now (custom-role edits mirror to `PUT permissions/custom-roles` best-effort; the server remains authoritative), the legacy `EngagementRepository` members are served by `/api/v1/engagement/...`, cross-family competitions by `/api/v1/gamification/cross-family-competitions`, and `customRoleId` is supported on accounts/user-admin. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`.
3. **Bible and Agpeya in the app** read shipped asset packs; the server endpoints under `/api/v1/bible` and `/api/v1/agpeya` exist for server-managed scripture once an operator imports/configures content (`docs/SCRIPTURE.md`).
4. **Church Management** (`/api/v1/church-management`, 35 operations) is available on the API for registry/administration use but has no Flutter screen yet (`docs/CHURCH_MANAGEMENT.md`).
5. **Password recovery delivery:** `/api/v1/auth/password-reset/request` returns the 6-digit code in the response only in demo/development/testing (`"123456"`); other environments return `code: null` and optionally deliver through the configured `RecoveryDelivery` provider (`none`/`webhook`/`smtp`, with timeout, retries, per-account cooldown and audit outcomes).
6. **Demo seed:** `Seed__DemoData=true` plus `Seed__DemoPassword` populates accounts for all five user types (student `STU-0001` National ID `32000000000001`, servant `SVT-1001`, secretary `SEC-1001`, assistant secretary `AST-1001`, demo admin `ADM-1001` National ID `32000000000015` — full list in `Seed/Data/users.json`), RBAC workspace/custom roles (assigned to `SVT-1003` and `AST-1002`), gamification configs/extras, the cross-family competition `GC-X-01`, family-scoped demo video reels, 86 active bilingual starter comment templates across `FAM-001` and `FAM-002`, and legacy engagement data for `STU-0001`. `gami.config` controls `servantMaxPoints` (default 300) and is enforced server-side. Demo accounts sign in with National ID + configured demo password (`Demo12345` locally).
