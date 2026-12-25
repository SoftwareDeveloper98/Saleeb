# Liturgical seasons and automatic theming

> **Status (2026-12-24): remote API backed.** `RemoteSeasonRepository` (`lib/features/seasons/data/remote_season_repository.dart`) calls the authenticated API; the server serves built-in season palettes and season content with family scope. Sections below mentioning `assets/mock/seasons/`, `MockSeasonRepository`, local storage or **PROPOSED** endpoints are historical. See `API_INTEGRATION_STATUS.md`, `QA_TEST_PLAN.md` and workspace `docs/RELEASE_SCALE_PLAN.md`.

## How it works
`SeasonResolver` (pure Dart, `lib/features/seasons/domain/`) picks the active season for a date:

1. Manual override (until its optional last day)
2. Admin schedule (shortest range wins)
3. Coptic calendar, only when automatic switching is on (highest priority, then shortest span, then id)
4. `regular` (default look)

`SeasonCubit` resolves today, applies the theme's palette to `AppColors`, and re-evaluates at the next local midnight (one timer, no polling) and when the app resumes. The tree rebuilds only when the look actually changed (`SeasonState.revision`).

## Calendar rules
- Coptic <-> Gregorian conversion: `CopticCalendar` (epoch RD 103605, leap year when `y % 4 == 3`).
- Orthodox Easter: Meeus Julian computus + Julian-to-Gregorian offset.
- Movable seasons are offsets from Easter: Nineveh fast (-69..-67) and feast (-66), Great Lent (-55..-9), Palm week (-8..-7), Holy Week (-6..-1), Easter week (0..+7), Resurrection season (+8..+48), Ascension (+39), Pentecost (+49), Apostles' Fast (day after Pentecost to 4 Abib).
- Fixed feasts: Hathor-Amshir feasts (Nativity Fast, Nativity, Epiphany, Presentation, Annunciation, ...) are Julian-anchored: they keep their Gregorian date in every Coptic year (`julianAnchored: true`). Nayrouz and the Feast of the Cross use the true Coptic conversion (`julianAnchored: false`).
- Overlaps: a feast outranks a fast (e.g. 24 Bashans beats the Apostles' Fast; the Annunciation beats Great Lent outside Holy Week). Holy Week and Easter outrank everything.
- Dates use the device's local day (date-only values, no time-of-day), so midnight and timezone changes land on the correct day.
- Admins can correct Easter for a year, or set exact dates for any season in a given year. Nothing is invented: every date comes from these rules or from the admin.

## Data model (`assets/mock/seasons/`)
- `seasons.json`: id, names, kind, priority, enabled, rule (`easter`, `easterToCoptic`, `coptic`, `gregorian`, `range`), `themeId`, `yearOverrides`.
- `themes.json`: id, names, 20-slot palette, `typography` (heading weight, font scale), `backgroundImage`, `bannerImage`, `decorations`, `effects`, `platformAssets` (androidIcon, iosIcon, webIcon, splashImage).
- `season_content.json`: per season: greeting, banner, announcements, readings, prayers, activities, featured posts, events. Independent of the theme.

Admin edits are stored on the device (`seasons_edits_v1`, `seasons_settings_v1`). `MockSeasonRepository` implements `SeasonRepository`; a backend implementation can replace it in `injection_container.dart` without touching the engine or UI. Sample announcements and links are removed in the production flavor.

## Admin (Settings > Staff tools > Seasons & themes, admin only: `Permission.manageSeasons`)
- Automatic switching on/off; effects on/off for everyone.
- Manual override with optional expiry; "Restore automatic".
- Schedules (season + date range).
- Easter date correction.
- Calendar page: date simulation (test mode), 12-month timeline, season list (enable, priority, theme, per-year dates, custom seasons, preview).
- Themes: duplicate, edit (palette with contrast warnings, typography, effects, decorations, images), enable/disable, delete (custom only, not while in use).
- Content editor per season.
- Preview and date simulation change only the admin's own session; users keep seeing the real season. "Restore factory seasons" removes all admin edits.

## Effects and accessibility
Snow, lights, sparkles, petals, dust: one ticker + one painter, capped particle count, no touch handling, stopped when the app is in the background. Off when the OS disables animations, when the admin turns them off, or when the user turns them off in Settings.

## Platform limits
- Home-screen icon: Android and iOS do not allow arbitrary automatic icon switching without extra native setup (alternate icons on iOS, activity aliases on Android). Seasonal icon files can be stored per theme (`platformAssets`) but the installed icon is not changed automatically. The official logo is never redrawn or altered.
- Web: the theme updates without a reinstall; the page favicon/manifest icon is static.
- Splash screen: native splash cannot change per season; the in-app splash uses the season's colors with the unchanged logo.

## Tests
`test/seasons/` (run `flutter test test/seasons`): Easter 2023-2030, conversions and 3000-day round trip, Julian-anchored feasts, resolver for 2026-2028, override/schedule/auto-off/Easter correction, data integrity (themes, contrast, content).
