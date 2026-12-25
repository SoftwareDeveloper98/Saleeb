# Agpeya (prayer hours)

> **Status (2026-12-24): bundled asset packs.** `AssetAgpeyaRepository` (`data/asset_agpeya_repository.dart`) reads shipped/imported asset packs; the backend `/api/v1/agpeya` endpoints exist for server-managed content but are not used by the app screens (no text is bundled server-side). Sections below mentioning mock seed files or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Time-aware home (bilingual "time for the X prayer" header + a card per hour), and a reader with an hour switcher strip, previous/next hour buttons and, for the midnight prayer, its three services. No progress tracking of any kind.

**Prayer text:** all 8 hours are bundled from agpeya.org (`assets/content/agpeya/*.json`) with the owner's stated permission. Arabic only; some Midnight passages exist only in English at the source and are shown in English as they are. See `assets/content/agpeya/README.md`.

**Language:** follows the app language only (no switch inside the Agpeya): Arabic app = Arabic text and labels, English app = the source's English text and labels. Fragments the source has no English for (a few untitled Arabic doxology lines in Midnight) are hidden in the English app; passages the source publishes only in English stay English in the Arabic app.

**Reader navigation:** ONE dropdown under a pinned bar listing every prayer of the hour in its own order (`buildAgpeyaMenu`); runs of neighbouring prayers of one kind (the psalms...) get a heading and are indented. Picking one scrolls smoothly to it; scrolling by hand moves the selection. Prayer text size is adjustable and saved locally, independently of Bible reading settings. Layout: 2 columns on phones, 3 on tablets/web, content width capped (760 reader / 880 home). No commentary/tafsir content is included.

**Implemented:** home, smart header, configurable day plan (`assets/mock/agpeya/agpeya_schedule.json`), Africa/Cairo clock (summer time included), reader, services selector, hour switching.  
**Not implemented:** "Other Prayers" (English only at the source), Arabic for the English-only Midnight passages, notifications for prayer times (🧭).

## 2. User flow

Agpeya (suggested hour highlighted) → any hour → read → previous/next or pick any other hour from the strip.

## 3. Architecture

Clean-architecture slice: `domain/` (entities, `AgpeyaSchedule`, Cairo clock helper) → `data/` (asset repository) → `presentation/` (cubits/pages). Wired in `lib/app/injection_container.dart`.

```
lib/features/agpeya/
  data/asset_agpeya_repository.dart
  domain/agpeya_domain.dart
  presentation/pages/agpeya_pages.dart
assets/mock/agpeya/agpeya_hours.json      (hours, titles, traditional times, services)
assets/mock/agpeya/agpeya_schedule.json   (day plan used for the suggestion)
```

## 4. Data models

`AgpeyaHour`, `AgpeyaPrayer`, `AgpeyaSection` (optional `service` 1..3), `AgpeyaSchedule`/`PrayerSlot` (`agpeya_domain.dart`).

## 5. JSON examples

Real seed record from `assets/mock/agpeya/agpeya_hours.json`:

```json
[
  {
    "id": "prime",
    "order": 1,
    "nameAr": "باكر",
    "nameEn": "Prime",
    "time": "06:00",
    "icon": "sunrise"
  }
]
```

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| GET | `/agpeya/hours`  `/agpeya/hours/{id}` | content (optional; assets work offline) | public |

## 7. Backend implementation guide

Only needed if content is managed centrally.

## 8. Current mock implementation

Repository contract (from source):

```dart
abstract interface class AgpeyaRepository {
  Future<Result<List<AgpeyaHour>>> hours();
  Future<Result<AgpeyaPrayer>> prayer(String hourId);
}
```

`AssetAgpeyaRepository`.

## 9. Production integration guide

Add `assets/content/agpeya/<hourId>.json` once rights are cleared; no code change.

## 10. Testing

No dedicated test.
