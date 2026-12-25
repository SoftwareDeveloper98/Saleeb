# Phase B – Osrety transformation

> **Historical snapshot (mock-era delivery).** The limitations below describe the state before backend integration; the app is now wired to the ASP.NET Core API with no mock layer. See `docs/RELEASE_SCALE_PLAN.md` section 0 and `docs/API_INTEGRATION_STATUS.md` for current status and verification (2026-12-24).

## Delivered (all on mock data)
* **Foundation:** flavors (`lib/main_testing.dart`, `lib/main_production.dart`), `bootstrap()`, centralized RBAC (`core/auth/rbac.dart`), child-safety rules (`core/auth/child_safety.dart`), generic async states (loading, empty, error, offline, unauthorized, not-found, retry) in `core/async`.
* **Roles:** Admin, Secretary, Assistant secretary, Servant, Student. Rules live in repositories, in the route guard, and only then in the UI.
* **Localization:** `core/l10n` (ar + en, 208 keys, placeholder parity tested), runtime language switch in Settings, RTL/LTR, localized dates and numbers.
* **Community:** posts, comments, replies, 4 reactions, edit/delete, report, block, moderation queue, text filter, photo attach (demo images).
* **Chat:** private and group, bubbles, read status, reactions, search, child-safety restrictions (students only talk to in-scope staff; groups with students need staff).
* **Reels:** full-screen vertical feed with `video_player`, like/save/share-link, comments, simulated upload with progress.
* **Bible / Agpeya:** readers, search (diacritics-insensitive), bookmarks, progress, honest missing-content states. Text not bundled (see README).
* **Engagement:** achievements, challenges, daily spin (once per day, animated wheel + confetti), events with RSVP and staff management, offers, product detail, redemption history, QR coupon.
* **Staff:** tools hub, students, families, classes, award points, events, moderation, all permission-checked.
* **Platform:** adaptive navigation (rail >= 720 px), PWA manifest + icons + Flutter service worker, Android App Links / scheme, iOS URL scheme + entitlements, in-context camera rationale.

## Honest limitations
* **No backend.** Mock "security" is not security. The Production flavor has no data source until the .NET API exists.
* **Sprint 1 screens** (home, login, attendance, shop list, profile) still contain hardcoded Arabic text; new screens, navigation, settings and errors use the translation tables.
* **Video:** demo URLs from Flutter's public sample assets; real uploads need storage/transcoding. Upload is simulated.
* **Push:** Android/iOS FCM client lifecycle and .NET Firebase Admin sender are integrated. Delivery still requires project/app registration, APNs credentials, and secret-managed server credentials; see `docs/FCM_SETUP.md`. Web push and durable delivery retries are not implemented.
* **Share:** copies the link (no share plugin).
* **Bible/Agpeya text:** not bundled; see README and `assets/content/LICENSES.md`.
* **Reference art** in `assets/images/saleeb` was cropped from the supplied screenshots; replace with original artwork before release.
* **Not run here:** `flutter build`, device/web runs and the Flutter widget tests were not executed in the authoring environment (no Flutter SDK). Static analysis passed with 0 errors; RBAC, child-safety and translation checks were run in pure Dart. Please run `flutter test` and report anything that fails.
* iOS flavors need Xcode schemes; Android flavor ids are selected through `--dart-define=APP_FLAVOR=testing` (see `android/app/build.gradle.kts`).
