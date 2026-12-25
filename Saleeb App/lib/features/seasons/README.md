# Liturgical seasons and automatic theming

> **Status (2026-12-24): remote API backed.** `RemoteSeasonRepository` (`data/remote_season_repository.dart`) calls the authenticated API for seasons, themes, scheduled ranges and content; the server serves built-in season palettes and applies family scope. Sections below mentioning `assets/mock/seasons/`, `MockSeasonRepository`, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status:** the season catalog, administration API, and remote Flutter repository are implemented. The backend serves built-in season palettes and overlays administrator edits; the client resolves the active date locally.

## 1. Overview

Coptic-calendar-driven season engine: resolves the active season from the calendar or a manual override and applies theme, decorations, banner and content. Admin pages for settings, calendar, themes and content. See `docs/SEASONS.md`.

**Implemented:** Coptic calendar, resolver, themes, effects/decorations/banner, admin (settings, calendar, themes editor, content), server-delivered catalog, and administrator-only writes. The season engine resolves movable feasts locally from the bundled calendar rules.

## 1.1 Theme extras (Phase 5 + 6)

- **Shape tokens** (`shape` in a theme JSON): `card` = `rounded` (default) | `sharp` | `glass` | `paper`; `header` = `gradient` (default) | `solid` | `image` (uses the theme `bannerImage`) | `glass`. They map to `SaleebLook` (`cardRadius`, `cardBorder`, `cardShadow`, `headerStyle`) in `core/theme/app_look.dart`; no pixel values come from JSON, so text sizes and touch targets stay the same. `SaleebCard` and `SaleebHeader` follow them.
- **Effects** (`seasonEffectTypes`): `none`, `snow`, `lights`, `sparkles`, `petals`, `dust`, `stars`, `confetti`, `rain`, `leaves`, `lanterns`, `doves`, `bokeh`, `icons` (glyph name in `value` from `seasonIcons`). All are drawn by one painter; the total particle budget is shared across effects (`SeasonEffectsOverlay.normalBudget`, 90) and drops to `lowPowerBudget` (32) when frame timings show slow frames. The ticker stops in the background and when the OS reduces motion.
- **Decorations** (`seasonDecorationKinds`): `icon`, `cross`, `image`, `pattern`, `border`, `ribbon`; `seasonIcons` is the glyph whitelist.
- **Occasions**: five built-in `kind: "occasion"` seasons and themes (`occasion_ramadan`, `occasion_back_to_school`, `occasion_summer`, `occasion_mothers_day`, `occasion_exams`). They ship `enabled: false` with a low priority; an admin enables one and may raise its priority. Ramadan and exams week use one-off `range` dates that the admin updates each year.
- **Season sticker**: `SeasonSticker` shows the active feast/fast name on the profile header; the home bento tile and season banner also show it.
- **Season change chime**: `TouchFeedback.chime()` plays a soft platform sound when the real season changes, controlled by `LocalStorage.seasonChimeEnabled` (Settings switch) and the touch sounds switch.
- **Web icon**: when a theme sets `platformAssets.webIcon`, the app calls `saleebSetFavicon` (defined in `web/index.html`) to update the browser tab icon. Android/iOS launcher icon switching needs native icon assets and platform builds; the official logo stays the in-app brand.
- **Palette blending**: `SeasonPalette.lerp` blends colours, so `SaleebPalette.lerp` animates between themes instead of switching at 50%.

## 2. User flow

App start → `SeasonCubit` loads the catalog → resolves the season → UI re-themes. Admin changes apply live via the repository.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/seasons/
  data/mock_season_repository.dart
  domain/coptic_calendar.dart
  domain/season_content.dart
  domain/season_models.dart
  domain/season_repository.dart
  domain/season_resolver.dart
  domain/season_theme.dart
  presentation/admin/admin_common.dart
  presentation/admin/season_content_page.dart
  presentation/admin/season_theme_editor_page.dart
  presentation/admin/season_themes_page.dart
  presentation/admin/seasons_admin_page.dart
  presentation/admin/seasons_calendar_page.dart
  presentation/season_banner.dart
  presentation/season_cubit.dart
  presentation/season_decorations.dart
  presentation/season_effects.dart
  presentation/season_palette_builder.dart
```

## 4. Data models

`SeasonCatalog`, `SeasonDefinition`, `SeasonSettings`, `SeasonTheme`, `SeasonContent` (`domain/`).

## 5. JSON examples

Real seed record from `assets/mock/seasons/seasons.json`:

```json
[
  {
    "id": "regular",
    "nameAr": "الأيام العادية",
    "nameEn": "Regular days",
    "descriptionAr": "خارج الأصوام والأعياد.",
    "descriptionEn": "Outside fasts and feasts.",
    "kind": "regular",
    "priority": 0,
    "enabled": true,
    "rule": {
      "type": "none"
    },
    "themeId": "default",
    "builtIn": true
  }
]
```

Real seed record from `assets/mock/seasons/themes.json`:

```json
[
  {
    "id": "default",
    "nameAr": "الأيام العادية",
    "nameEn": "Regular days",
    "descriptionAr": "الشكل الأصلي لعلامة أسرتي.",
    "descriptionEn": "The vibrant everyday look.",
    "enabled": true,
    "builtIn": true,
    "palette": {
      "primary": "#6046F5",
      "primaryLight": "#745DF6",
      "primaryDark": "#3E2DBB",
      "accent": "#C8336D",
      "accentLight": "#FF8EAD",
      "accentSoft": "#FFE6EF",
      "background": "#F5F3FF",
      "surface": "#FFFFFF",
      "tint": "#EEEAFE",
      "card": "#FFFFFF",
      "lavender": "#E2DDFF",
      "textDark": "#211A3C",
      "textMuted": "#706A89",
      "screenTop": "#F8F7FF",
      "screenMid": "#F0EDFF",
      "screenBottom": "#FFF0F5",
      "cardTop": "#FFFFFF",
      "cardBottom": "#F7F5FF",
      "accentGradTop": "#FFF0C2",
      "accentGradBottom": "#FFD36E"
    },
    "typography": {
  …
```

Real seed record from `assets/mock/seasons/season_content.json`:

```json
[
  {
    "seasonId": "regular",
    "greetingAr": "سلام ونعمة",
    "greetingEn": "Grace and peace",
    "bannerTitleAr": "أسرتي",
    "bannerTitleEn": "Osrety",
    "bannerBodyAr": "نصلي لكم ونفرح بوجودكم معنا.",
    "bannerBodyEn": "We pray for you and are glad you are with us.",
    "bannerImage": null,
    "announcements": [],
    "readings": [
      {
        "refAr": "مزمور ٢٣",
        "refEn": "Psalm 23",
        "noteAr": "",
        "noteEn": "",
        "route": "/shared/bible/OT-19/23"
      }
    ],
    "prayers": [
      {
        "titleAr": "صلاة باكر",
        "titleEn": "Prime",
        "route": "/shared/agpeya"
      }
    ],
    "activities": [
      {
        "titleAr": "اتفرج على فعاليات الأسرة",
        "titleEn": "See the family events",
        "route": "/shared/events"
      }
    ],
    "featured": [],
    "events": [
      {
  …
```

## 6. Implemented backend API

Base path `/api/v1/seasons`. `GET` is anonymous so the look can load before sign-in; all writes require an authenticated administrator. The server merges its embedded defaults with administrator overrides stored in app settings.

| Method | Path | Purpose |
|---|---|---|
| GET | `/api/v1/seasons` | seasons, themes, content, and settings |
| PUT | `/api/v1/seasons/settings` | season schedule and overrides |
| PUT / DELETE | `/api/v1/seasons/seasons/{id}` | create/update or delete a season |
| PUT / DELETE | `/api/v1/seasons/themes/{id}` | create/update or delete a theme |
| PUT | `/api/v1/seasons/content/{seasonId}` | update seasonal content |
| POST | `/api/v1/seasons/reset` | clear administrator overrides |

Built-in feast palettes are part of `Saleeb Backend/src/Saleeb.Application/Features/Defaults/seasons_default.json`. Each retains a recognizable liturgical hue while using the modern brand's brighter surfaces, coordinated accents, and readable foreground contrast. The app-side JSON fixture mirrors this catalog.

## 7. Client repository

`RemoteSeasonRepository` implements `SeasonRepository` and is registered in `injection_container.dart`. The app caches the last catalog locally, resolves calendar dates on-device, and applies the selected palette through `SeasonCubit`.

The repository contract is:

```dart
abstract interface class SeasonRepository {
  Future<Result<SeasonCatalog>> load();
  Future<Result<void>> saveSettings(AppUser actor, SeasonSettings settings);
  Future<Result<void>> saveSeason(AppUser actor, SeasonDefinition season);
  Future<Result<void>> deleteSeason(AppUser actor, String id);
  Future<Result<void>> saveTheme(AppUser actor, SeasonTheme theme);
  Future<Result<void>> deleteTheme(AppUser actor, String id);
  Future<Result<void>> saveContent(AppUser actor, SeasonContent content);
  Future<Result<void>> resetAll(AppUser actor);
}
```

`MockSeasonRepository` remains available for tests and local demonstrations; it stores `seasons_edits_v1` and `seasons_settings_v1` locally. The server remains authoritative for writes and permissions.

## 10. Testing

`test/seasons/season_calendar_test.dart`, `test/seasons/season_data_test.dart`.
