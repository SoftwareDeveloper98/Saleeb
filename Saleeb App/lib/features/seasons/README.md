# Liturgical seasons and automatic theming

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Coptic-calendar-driven season engine: resolves the active season from the calendar or a manual override and applies theme, decorations, banner and content. Admin pages for settings, calendar, themes and content. See `docs/SEASONS.md`.

**Implemented:** Coptic calendar, resolver, themes, effects/decorations/banner, admin (settings, calendar, themes editor, content), granular guards `seasonal_theme.*`.  
**Planned / not implemented:** server-delivered calendar updates for movable feasts (🧭).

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
    "descriptionAr": "الشكل الأصلي لأسرة صليب.",
    "descriptionEn": "The original Saleeb look.",
    "enabled": true,
    "builtIn": true,
    "palette": {
      "primary": "#7A1650",
      "primaryLight": "#93205F",
      "primaryDark": "#5E0F3E",
      "accent": "#E8B04D",
      "accentLight": "#FFE9B0",
      "accentSoft": "#FFF3D6",
      "background": "#F5F0EA",
      "surface": "#FFF8F1",
      "tint": "#F9E3EA",
      "card": "#FFF6EC",
      "lavender": "#E8D9E6",
      "textDark": "#3B0D3A",
      "textMuted": "#8A6A87",
      "screenTop": "#FFF6EF",
      "screenMid": "#FBE9EE",
      "screenBottom": "#F6DDE8",
      "cardTop": "#FFFBF6",
      "cardBottom": "#FCEBDD",
      "accentGradTop": "#FFF0C2",
      "accentGradBottom": "#FBD98A"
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
    "bannerTitleAr": "أسرة صليب",
    "bannerTitleEn": "Osret Saleeb",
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

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/seasons/catalog` | seasons + themes + content + settings | signed-in |
| PUT | `/admin/seasons/settings` | manual override/automation | `seasonal_theme.activate` |
| POST/PUT/DELETE | `/admin/seasons[/{id}]` | calendar | `seasonal_theme.manage_calendar` |
| POST/PUT/DELETE | `/admin/seasons/themes[/{id}]` | themes | `seasonal_theme.edit_themes` |
| PUT | `/admin/seasons/{id}/content` | texts/images | `seasonal_theme.edit_content` |
| POST | `/admin/seasons/reset` | reset | `seasonal_theme.edit_themes` |

## 7. Backend implementation guide

Serve one catalog document with an ETag; the client resolves the active season locally so it works offline.

## 8. Current mock implementation

Repository contract (from source):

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

`MockSeasonRepository` (`seasons_edits_v1`, `seasons_settings_v1`).

Local-storage keys used: `seasons_edits_v1`, `seasons_settings_v1`.

## 9. Production integration guide

1. Add `data/remote_<name>_repository.dart` implementing the same interface (`Result<T>` in, `Result<T>` out; map HTTP 401→`UnauthorizedFailure`, 404→`NotFoundFailure`, 422→`ValidationFailure(messageKey)`, others→`UnexpectedFailure`).
2. In `injection_container.dart` register the remote class instead of the mock one (keep the mock behind `AppFlavor.testing` if demo data is still wanted).
3. Keep the checks that exist in the mock as UI hints only; the server must enforce them (see `lib/core/permissions/README.md`).

## 10. Testing

`test/seasons/season_calendar_test.dart`, `test/seasons/season_data_test.dart`.
