# My Account & Student Profile

Student "My Account" tab, edit page, friends and the admin layout dashboard.
Mock data only; every repository is an interface ready to be replaced by an API.

## Implemented (mock)
- **My Account page** (`presentation/my_account_page.dart`): header (picture, name, bio, family, stage, group, friends count, Edit) + cards built from the family's PUBLISHED layout. Single column on phones, two balanced columns from 760 px (`account_layout.dart`), shared by the real page and the admin preview.
- **Cards** (`account_sections.dart`): basic info, attendance (`AttendanceRepository`), wallet (`ShopRepository.wallet`, family currency, optional recent transactions), achievements (`AchievementsGallery`), confession info, talents, friends (`SocialRepository`), offers (`dashboardOffers`, active only → Offers/Shop).
- **Edit page** (`edit_account_page.dart`): only fields in `layout.editable`; sends only changed fields. Picture: preview, replace, remove (back to default avatar), loading state, errors via the existing media picker. Bio: limit from the layout (ar/en, empty fallback).
- **Editable by default:** picture, bio, full name, birth date, confession father, confession church. Talents only when the family enables it.
- **Protected:** family, stage, group, servant, role, permissions, attendance, wallet balance, points, achievements. `MockMyAccountRepository.updateProfile` rejects them (`UnauthorizedFailure`), validates everything (`ProfileEditRules`) and writes all-or-nothing.
- **Friends:** `Friendship` records with states (pending, accepted, rejected, cancelled, removed), `FriendRules` (relation, mutual, eligible), search of same-family students, send / accept / reject / cancel / unfriend, incoming + outgoing, mutual count + list. Other families are invisible. Only the receiver accepts/rejects; only the sender cancels; no duplicates.
- **Publishing permissions** (community module): `community`, `reels`, `profileContent`, all off by default and independent, per student and as family default. Profile picture and bio are NOT public publishing. Revoke is immediate. Every change writes an audit entry (student, permission, previous, next, manager, scope, time) shown in Community management → Change log. The Admin chooses which roles may grant (`InteractionSettings.grantRoles`, default secretary + assistant secretary).
- **Layout dashboard** (`/dash/profile-layout`, `/staff/profile-layout`): per-family sections (show/hide, drag order), bio limit, wallet transactions, visible basic fields, student-editable fields, talent catalog; Save draft / Preview (mobile or web, RTL or LTR) / Publish / Restore default / Discard draft. Students only ever see the published version.
- **Permissions** (`profile_layout.*`): view, manage, publish, preview, manage_family_configuration. Admin all; secretary all except family configuration; others none (grantable through the permission editor).
- **Tests:** `test/my_account/my_account_core_test.dart` (pure, run), `my_account_flow_test.dart` (needs `flutter test`; NOT run in the build environment).

## Not implemented / future backend
- `studentCanUploadProfileContent` exists as a flag with switch, audit and API, but no screen in the app uploads public profile content yet.
- Picture crop is not supported (image picker only).
- Everything runs on local mock storage; the backend must repeat ALL validation (protected fields, bio limit, family scope, grant roles).
- Layout versioning is only `version` + one draft; no history list.

## Proposed ASP.NET API
```
GET    /api/my-account                      → MyAccountView (layout applied)
PATCH  /api/my-account                      → changed fields only; 403 on protected fields
GET    /api/profile-layout/{familyId}       → { published, draft }
PUT    /api/profile-layout/{familyId}/draft
POST   /api/profile-layout/{familyId}/publish
POST   /api/profile-layout/{familyId}/restore-default
DELETE /api/profile-layout/{familyId}/draft
GET    /api/friends | /api/friends/requests | /api/friends/search?q=
POST   /api/friends/requests/{userId} | /accept | /reject | DELETE …/{userId}
GET    /api/friends/{userId}/mutual
PUT    /api/community/students/{id}/publishing   (community, reels, profileContent)
GET    /api/community/publishing-audit?familyId=
```
