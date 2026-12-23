# Store Review and QA Guide

This guide explains how to provision review accounts and walk through the
account, moderation, consent and deletion flows required by Google Play and the
Apple App Store. Never commit reviewer passwords or production secrets.

## 1. Review environment and demo accounts

Run the backend with demo seed enabled (`Seed__DemoData=true`,
`Seed__DemoDataMode=Sync`) and supply credentials through protected variables:

- `Seed__DemoPassword` for all non-admin demo accounts.
- `Seed__DemoAdminPassword` for `ADM-1001` (falls back to `Seed__DemoPassword` if unset).
- `Seed__ResetPasswords=true` while testing so seeded passwords are authoritative.

**Do not put the actual password in repository files, store listing text or
screenshots.** Store the review password in the protected store console
credentials field and in the App Review notes; rotate it after review if the
environment remains up.

Login is **National ID + password** only.

| Persona | Name in seed | National ID (login) | Seeded role | Password source |
|---|---|---|---|---|
| Student | مينا ماجد صبحي فهمي | `32000000000001` | Student (approved, active family member) | `Seed__DemoPassword` |
| Student (secondary) | مريم عادل فكري جرجس | `32000000000002` | Student | `Seed__DemoPassword` |
| Servant / moderator | كيرلس ميخائيل فهمي جرجس | `32000000000011` | Servant (staff) | `Seed__DemoPassword` |
| Assistant secretary | محمد فؤاد سمعان عازر | `32000000000014` | Assistant secretary | `Seed__DemoPassword` |
| Secretary | أحمد سمير لبيب سمعان | `32000000000013` | Secretary | `Seed__DemoPassword` |
| Admin | أبونا بيشوي عازر فهمي | `32000000000015` | Admin (`ADM-1001`) | `Seed__DemoAdminPassword` |

Additional student/servant/assistant/secretary accounts and local defaults are
listed in `docs/DEMO_USERS_AND_PASSWORDS.md` (development only; configure fresh
values for any externally reachable review environment). The demo seed assigns
accounts to the seed family so the staff personas can review reports and the
student persona can create feed posts, reels, chat messages, reports and QR
attendance sessions.

## 2. Registration and consent walkthrough

1. Open Register. Fill all required fields including National ID (`300...` or
   another valid 14-digit format), phone, grade, group and both football teams.
2. Choose a date of birth. For applicants under 18 the form requires guardian
   name, guardian mobile and the guardian-consent checkbox. The regular consent
   checkbox for Terms of Use, Privacy Policy and Community Standards is required
   for everyone; each policy opens in-app and is also served publicly at
   `/terms`, `/privacy` and `/community-standards`.
3. Submit. The account is created as `pending` and does not appear in rosters,
   leaderboards, events or chat contacts until a staff member approves it.
4. Staff can approve/reject from the dashboard; rejection soft-deletes pending
   family-membership/assignment rows. Reviewers can also sign in with the
   approved seeded student to skip the approval wait.

## 3. UGC, reporting, blocking and moderation (student + staff)

1. **Student creates content:** sign in as student `32000000000001`, publish a
   post with text and an uploaded image (picked from device), and add a comment.
   Confirm the server returns a `/media/...` URL (not a local device path).
2. **Student reports and blocks:** as student `32000000000002`, report the post
   (Report action) and block the author. Confirm the author's content/contact
   disappears and a second report of the same open target is rejected.
3. **Staff moderates:** sign in as servant `32000000000011` (or secretary/admin),
   open the moderation/report queue, verify the open report appears with excerpt,
   reporter and reason. Add an internal note, choose Warn, then resolve another
   report with Hide or Delete. Confirm the moderation history shows audit rows.
4. **Appeal path:** decisions reference `support@saleeb.app` in the warning and
   Community Standards. Reviewer can confirm the published contact and policy are
   reachable in-app (Settings > Legal) and on the public web pages.
5. **Chat moderation:** students cannot start private student-to-student chats;
   staff conversations are allowed. A conversation participant can report a
   chat message for moderator review.

## 4. Account deletion walkthrough

1. As any signed-in user, open Settings -> Delete account. Read the warning,
   enter the current password and confirm. The account is de-identified and all
   sessions are revoked; the app returns to login.
2. Verify the deleted account can no longer sign in with its National ID.
3. Public web path: open `/account-deletion` (and the public deletion request
   endpoint) on the API host. The page explains the same deletion process and
   offers a request form (rate-limited, generic 202 response) for users who
   cannot sign in.
4. Legacy `DELETE /api/v1/me/account` remains an alias of the same authenticated
   deletion flow; `POST /api/v1/me/account-deletion` is the documented contract.

## 5. Other reviewer checks

- **National ID login and personal QR:** profile/More -> My QR shows the
  role-tagged personal QR; staff can scan attendance QR; QR refreshes before
  expiry without exposing secrets in logs.
- **Bilingual:** switch between Arabic (RTL) and English (LTR) in Settings and
  confirm navigation, forms, legal pages, notifications and media remain usable.
- **Push notifications:** grant notification permission on a physical device
  with injected Firebase/APNs config; trigger a staff announcement or report
  warning; verify localized title/body follows the app language.
- **Content rights:** Agpeya text and demo reels/imagery are documented in
  `assets/content/LICENSES.md`; replace/lock written licenses before public
  submission (see the open items there).
- **Privacy manifest:** iOS `Runner/PrivacyInfo.xcprivacy` is bundled and declares
  collected data and required-reason APIs; verify the Xcode privacy report on the
  signed archive.
