# My Account & Student Profile

Student "My Account" tab, profile page, friends and the admin layout dashboard.

> **Status (2026-12-24):** remote API backed. `RemoteMyAccountRepository`
> (`data/remote_my_account_repository.dart`) calls the authenticated API;
> there is no mock data layer. Sections below describing a mock/proposed
> backend are historical — see `docs/API_INTEGRATION_STATUS.md` and
> `docs/QA_TEST_PLAN.md` for current coverage.

## Implemented
- **My Account page** (`presentation/my_account_page.dart`): header (picture, name, bio, family, stage, group, friends count) + cards built from the family's PUBLISHED layout. Students can immediately select up to three supplied bio statements and multi-select hobbies; identity, contact, family, stage, group and other account data remain staff-managed. Neither bio selections nor hobbies require approval, and students cannot enter free-form text.
- **Cards** (`account_sections.dart`): basic info, attendance (`AttendanceRepository`), wallet (`ShopRepository.wallet`, family currency, optional recent transactions), achievements (`AchievementsGallery`), confession info, talents, friends (`SocialRepository`), offers (`dashboardOffers`, active only → Offers/Shop).
- **Account changes:** students have no self-edit controls. Assigned servants can update their students through the scoped account-management flow; the server enforces this boundary regardless of client permissions.
- **Protected:** family, stage, group, servant, role, permissions, attendance, wallet balance, points, achievements. Profile updates reject protected-field changes (`UnauthorizedFailure`), validate everything (`ProfileEditRules`) and the server enforces the same rules.
- **Friends:** `Friendship` records with states (pending, accepted, rejected, cancelled, removed), `FriendRules` (relation, mutual, eligible), search of same-family students, send / accept / reject / cancel / unfriend, incoming + outgoing, mutual count + list. Other families are invisible. Only the receiver accepts/rejects; only the sender cancels; no duplicates.
- **Publishing permissions** (community module): `community`, `reels`, `profileContent`, all off by default and independent, per student and as family default. Profile picture and bio are NOT public publishing. Revoke is immediate. Every change writes an audit entry shown in Community management → Change log. The Admin chooses which roles may grant (`InteractionSettings.grantRoles`, default secretary + assistant secretary).
- **Layout dashboard** (`/dash/profile-layout`, `/staff/profile-layout`): per-family sections (show/hide, drag order), bio limit, wallet transactions, visible basic fields, student-editable fields, talent catalog; Save draft / Preview (mobile or web, RTL or LTR) / Publish / Restore default / Discard draft. Students only ever see the published version.
- **Permissions** (`profile_layout.*`): view, manage, publish, preview, manage_family_configuration. Admin all; secretary all except family configuration; others none (grantable through the permission editor).
- **QR & privacy:** personal signed QR (`GET auth/me/qr`, `/shared/qr`, 120 s), legal consents (`legal/consents/me`) and in-app account deletion (`POST me/account-deletion`) are available from Settings/legal flows.

## Not implemented / limitations
- `studentCanUploadProfileContent` exists as a flag with switch, audit and API, but no screen in the app uploads public profile content yet.
- Picture crop is not supported (image picker only; selected images upload through `media_upload.dart`).
- Layout versioning is only `version` + one draft; no history list.
- Tests: `test/my_account/my_account_core_test.dart` (pure) and `my_account_flow_test.dart`; the full offline suite passes via `flutter test --no-pub`.

## API endpoints used (all under `/api/v1`)
- `GET me/profile` (cards/layout/profile data) and `PUT me/profile` (bio, avatar after `media_upload`, `bioEn`); `PUT me/profile/bio` (phrase ids/hobbies/talents); `POST me/profile/avatar-request` + `GET profile/avatar-requests` + `POST profile/avatar-requests/{studentId}/review` (avatar approval); `POST me/account-deletion` in Settings.
- `GET families/{familyId}/profile-layout`, `GET/PUT families/{familyId}/profile-layout/draft`, `POST families/{familyId}/profile-layout/publish`, `DELETE families/{familyId}/profile-layout/draft`.
- Friends/social: `GET social/overview`, `social/search?q=`, `social/mutual/{userId}`, `POST/DELETE social/requests/{userId}`, `POST social/requests/{userId}/accept|decline`, `DELETE social/friends/{userId}`.
- Publishing permissions: `GET families/{f}/community/publish-self`, `publish-state`, `publish-audit`, `publish-default`; `PUT families/{f}/community/publish-state/{studentId}` and `publish-default`.
- See `Saleeb Backend/docs/swagger.json` (360 paths / 458 operations) and `docs/API_INTEGRATION_STATUS.md` for exact shapes.
