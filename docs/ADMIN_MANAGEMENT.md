# Admin management (dialogs, auth, families, home page, onboarding)

> **Status (2026-12-24): remote API backed.** Admin flows use `RemoteAuthRepository`, `RemoteFamilyRepository`, `RemoteHomeConfigRepository` and `RemoteTourRepository` (plus `RemoteAccountsRepository`, `RemotePermissionRepository`); the server is authoritative for permissions, scope and validation. Sections below mentioning mock data, password overrides, `MockFamilyRepository` or **PROPOSED** endpoints are historical. See `API_INTEGRATION_STATUS.md`, `QA_TEST_PLAN.md` and workspace `docs/RELEASE_SCALE_PLAN.md`.

All of this runs on local mock data and is backend-ready: every feature has a repository interface in `domain/` and a mock implementation in `data/`.

## Dialogs and feedback (`lib/core/dialogs/`)
- `AppDialogs.success/error/warning/info/confirm/failure` plus the widgets `AppSuccessDialog`, `AppErrorDialog`, `AppWarningDialog`, `AppInfoDialog`, `AppConfirmationDialog`.
- `DialogThemeManager` (DI singleton) resolves the look. Order: semantic default, then the active season (if "follow season" is on), then the admin's "all seasons" override, then the admin's override for the active season. Error stays red, success green, warning amber, info blue unless the admin overrides the accent.
- Admin page: `/dash/dialogs` (permission `manageAppSettings`). Per kind: accent, background, text, button and button text colors, icon, corner radius, animation (scale, fade, slide, none), haptic, sound. Preview one or all, restore defaults. Saved as `dialog_theme_v1`.
- Reduced motion is respected. Failures are always shown as localized text, never raw errors.

## Authentication
- Login, register and forgot/reset password (`/forgot-password`). When the API runs with demo data or in Development the reset code `123456` is returned and shown; a production API without demo data never reveals it.
- Validation: required fields, Egyptian mobile format, password length, confirm-password match. Wrong password and network failures open the error dialog, a mismatch opens the warning dialog, success opens the success dialog.
- New passwords are kept as overrides (`password_overrides_v1`) so they survive restarts in the mock.

## Families (`/dash/families`)
- Permission `manageFamilyMembers` (admin all, secretary church, assistant own family) opens the page; `manageFamilies` is needed to create, edit, enable or disable; only the widest scope (admin) may delete, and only an empty family.
- Hierarchy rule enforced in `MockFamilyRepository`: you can only assign or change roles strictly below your own, never your own account, never an admin. Giving the secretary role demotes the current secretary to assistant. Students stay students and staff stay staff.
- Add, change role, move and remove members; org chart tab; per-family stats (members, classes, points, attendance).

## Home page (`/dash/home`)
- Sections: verse, next meeting, announcements, shortcuts, banner, promo cards, featured (posts, events, people, families). Add, edit, delete, enable, reorder (drag or arrows), audience by role, schedule window, localized titles, icons and images.
- Edits go to a draft (`home_config_draft_v1`); "Publish" makes it live (`home_config_published_v1`). Preview uses the real renderer. Links may only be presets or internal paths.
- The student home renders from the published config; featured items resolve live data and drop out if the target was deleted.

## Onboarding (`/dash/onboarding`)
- Pages with title, subtitle, image, background, icon, animation, layout and alignment; skip and back visibility; custom button labels (empty = translated default).
- Seasonal onboarding: per season, patch only the fields you want; everything else falls back to the default page; per-page force show or hide; a master switch; preview under any season and language. The official logo is fixed on every page.
- "Show again to everyone" bumps the revision, so devices that saw an older revision see it again after publishing.

## Limits
- People and family changes live in memory for the app run (like the rest of the mock people data); dialog, home and onboarding config persist in local storage.
- The sandbox could not run Flutter, so the code was checked with the analyzer and pure-Dart tests only.
