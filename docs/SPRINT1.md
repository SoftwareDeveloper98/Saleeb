# Sprint 1 report

> **Historical snapshot (initial sprint).** The mock layer described below has been retired; every repository is now a `Remote*Repository` over the ASP.NET Core API. See `docs/RELEASE_SCALE_PLAN.md` section 0 and `docs/API_INTEGRATION_STATUS.md` for current status and verification (2026-12-24).

## Repository audit (starting point)
A Threads clone: Flutter 3.50 / Dart 3.14, `material_ui`, BLoC, get_it, **plain `Navigator` named routes, no GoRouter, no Dio**, feed/search/password-reset features, Threads assets and platform labels, tests for those features.
**Kept**: `Result`/`Failure`/`UseCase` core, BLoC observer, `FormStatus`, the BLoC + get_it + `material_ui` stack, MIT license.
**Replaced**: every Threads feature, asset, string, launcher icon, native splash, Android/iOS identifiers (`com.saleeb.app`), tests, docs.
Added: go_router, dio, shared_preferences, mobile_scanner, qr_flutter, confetti.

## Implemented (works on mock data)
Splash · onboarding · login/registration (validation, session persistence, logout, role routing) · student home (verse, next meeting, QR shortcut, announcement, shortcuts, content cards, unread badge, Stavro) · servant dashboard · notifications (categories/tabs, read/unread, mark all, details, empty/error/skeleton) · **student QR** (auto-refreshing, countdown) · **camera QR scanner** (mobile_scanner: frame, animated line, torch, permission/unavailable handling, validating state) · attendance sessions (open/close, roster, search, manual Present/Late/Absent/Excused, counts, summary) · scan result screens (success w/ confetti, duplicate, invalid, expired, not found, session not found/not open, unauthorized) · student attendance history · student profile + edit (persisted across restarts) + servant profile · competition (weekly/monthly) · shop + redeem (balance deducted) · reels feed · community ("إفيهات") · Bible/Agpeya structure · "what did you miss".

## Placeholders / not implemented (honest list)
* **Video playback** in Reels: thumbnails and like/save only.
* **Bible and Agpeya text**: book list, chapter picker and prayer hours exist; reading text shows a "content phase" message.
* **Family trip** screen: "قريباً" page.
* **Movie stickers** from the community reference: not included (licensing); only approved text phrases.
* **Reference screen 05** shows the student scanning a meeting QR. This sprint follows the specification instead: student shows QR, servant scans. A meeting-QR flow can be added later.
* Material date picker shows English labels (no localization delegates; `material_ui` split). Text-selection menus likewise.
* Images are screenshot crops (see DESIGN_SYSTEM.md). Logo launcher icons were generated from the supplied logo file.
* Mock security: plain-text passwords in JSON, unsigned QR payload, session = user id. **Not production authentication.**
* Mock state (attendance, points, notifications read state) resets on restart; profile edits and registered accounts persist.

## Verification performed
No Flutter SDK was available in the authoring environment, so the app could **not be built or run on a device**. Instead:
* `dart analyze` of the whole `lib/` against the real `flutter`, `material_ui`, `go_router`, `flutter_bloc`, `bloc`, `get_it`, `equatable` sources: **0 errors, 0 warnings** (5 `prefer_const` infos). `mobile_scanner`, `qr_flutter`, `confetti`, `google_fonts`, `dio` were checked against hand-written stubs of the APIs used.
* The test logic (28 tests: QR payload, validators, attendance rules, auth, notifications BLoC, role redirects) was **executed** in a pure-Dart harness against the real mock JSON: all pass.
* Not verified: rendering/layout, animations, camera on a device, google_fonts download, Gradle/Xcode builds. Please run `flutter pub get && flutter analyze && flutter test && flutter run` and report anything unexpected. Package versions for new dependencies were chosen from pub.dev at authoring time; run `flutter pub upgrade` if resolution complains.

## Next
Real video, Bible/Agpeya content, trip & events module, meeting-QR scanning for students, FCM, secure token storage, remote repositories.
