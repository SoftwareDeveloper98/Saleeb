# Hot Campaigns: scheduled Lucky Wheel campaigns and the floating Home widget

> **Status (2026-12-24): remote API backed.** `RemoteHotCampaignRepository` (`data/remote_hot_campaign_repository.dart`) calls the authenticated API (campaigns, wheel spins, lives, stats, notifications); the server enforces timing, permissions and family scope. Sections below mentioning mock JSON, local storage, `MockDatabase` or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

> **Family model (current):** a campaign belongs to exactly one family and is a *mode* of the family Lucky Wheel; its permissions are the `lucky_wheel` actions of that family. See [../lucky_wheel/LUCKY_WHEEL_FAMILY.md](../lucky_wheel/LUCKY_WHEEL_FAMILY.md); where this file differs (`hot_campaigns` module, `spinsPerRun`/`extraSpins`, family audience) the family document wins.


Status legend: ✅ implemented in the app (mock) · 🧭 PROPOSED, not built, no backend exists.

## 1. Overview

A **Hot Campaign** is a time-boxed Lucky Wheel run ("Hot Hour" is only a name: any duration from 1 minute up to 30 days). While a campaign is active, eligible students see a floating wheel widget on the Home screen. Tapping it opens the Lucky Wheel page for that campaign, with its info, a live countdown, its prizes and the spins left.

Nothing parallel was built. A campaign **plays on the existing wheel engine**: `HotCampaignEngine.effectiveWheel` builds a normal `LuckyWheel` with id `hot:<campaignId>`, so `WheelEngine` (validate / draw / eligibility / angle), `WheelRepository`, spin storage, idempotency and the wheel page are reused. Because the id differs, spin history, limits and stock are independent from the normal wheel.

| Layer | Files |
|---|---|
| Time | `lib/core/time/schedule_zone.dart`, `lib/core/time/trusted_clock.dart` |
| Domain (pure Dart) | `domain/hot_campaign_models.dart`, `domain/hot_campaign_engine.dart`, `domain/hot_campaign_repository.dart` |
| Data (mock) | `data/mock_hot_campaign_repository.dart`, `assets/mock/hot_campaigns/hot_campaigns.json` |
| State | `presentation/hot_campaign_cubit.dart` (Home observes it), `hot_campaign_scheduler.dart` |
| UI | `hot_wheel_widget.dart` (`HotWheelBadge`, `HotWheelFloatingHost`), `hot_campaign_banner.dart`, `hot_countdown.dart`, `hot_look.dart`, `hot_campaigns_management_page.dart` |
| Reused | `lucky_wheel/*` (engine, repository, page), `seasons/*` (themes), `core/permissions/*`, `AppDialogs`, `ManagementFrame` |

## 2. User flows

1. **Student, active campaign**: Home shows the floating widget (HOT badge, promo label, countdown) → tap → `/shared/spin?hot=<id>` → banner (title, subtitle, countdown, rules, instructions) + the campaign wheel → spin.
2. **Student, campaign ends while the page is open**: the countdown reaches zero, the page locks the spin button, shows the "ended" dialog, and the repository would refuse a spin anyway (`hot.err.expired`).
3. **Student, teaser** (`showTeaser`): a dimmed "SOON" widget with a countdown to the start.
4. **After the end** (`endBehavior: normal`): a plain Lucky Wheel shortcut stays for 30 minutes, then hides.
5. **Admin / delegated staff**: Dashboard → Hot Campaigns (web) or Staff Tools → Hot Campaigns (mobile): list, filter, create / edit, publish, pause / resume, archive / restore, delete, preview widget, preview page, analytics.

## 3. Durations

`HotDuration(value, unit)` with unit `minutes | hours`. Valid when `> 0` and `<= 30 days`. Presets in the editor: 1, 2, 5, 10, 15, 30, 45 min, 1, 2, 3 h, plus any custom value. A run lasts exactly `duration` of real time (a 1-minute campaign = 60 s). An explicit end time can be used instead (`useDuration: false`).

Windows are half-open `[start, end)` in UTC: active at `start`, not active at `end`.

## 4. Time zone

Default `Africa/Cairo`, configurable per campaign (`ScheduleZones.all`: Cairo, UTC). Recurring times are wall-clock times in that zone, so "20:00" stays 20:00 across daylight saving; the **duration is real elapsed time**. `CairoZone`: UTC+2, UTC+3 in DST (from 00:00 on the last Friday of April to 24:00 on the last Thursday of October, rule used since 2023). A wall time that occurs twice resolves to its first occurrence; one that does not exist resolves just after the jump.

Limitation: years before 2023 use a fixed +2 offset. To support more regions add a `ScheduleZone` or replace it with the `timezone` package.

## 5. Recurrence

`HotRecurrence.kind`: `none` (once), `daily`, `weekdays` (1=Mon..7=Sun), `dates` (specific `yyyy-MM-dd`). Each takes `times` (`HH:mm`, several per day), optional `from` / `to` bounds, `skipDates`, and `paused`. A run that began before midnight and crosses it is still found. Overlapping windows of one campaign are rejected (`hot.v.overlap`).

## 6. Visibility (no hardcoded timers)

Visibility is **computed**, never stored: `HotCampaignEngine.view(campaign, now)` → `HotPhase`. The widget shows when all of these hold: lifecycle `published`, `enabled`, now inside a window, user in the audience, the user is a student, the spin rules are not blocked.

- `HotCampaignCubit` asks the repository for `HotFloating{active, teaser, lingering, nextChange}` and schedules **one** wake-up at the exact next boundary (+30 ms, max 6 h). A 90 s safety refresh and a refresh when the repository changes (admin edit, publish, pause) cover config updates.
- `HotWheelFloatingHost` observes app lifecycle and refreshes on resume, and re-checks `activeAt(now)` on every build, so the widget hides at the exact end even before a refresh.
- State is recomputed from the clock on every call, so restart, backgrounding, tab changes and session refresh give the same answer (covered by tests).
- **Clock manipulation**: `TrustedClock` = last server time + a monotonic stopwatch. Changing the device clock does not move it (`deviceClockSuspicious` flags a skew above 2 minutes). In the mock, `syncFromDevice()` seeds it; in production call `sync(serverTime)` from a time endpoint (🧭 `GET /api/v1/time`) and on every API response `Date` header.
- **Countdown** is `HotCountdown(target, now)`: it renders `mm:ss` or `hh:mm:ss` from the trusted clock against the real end timestamp and re-arms at whole-second boundaries. It is never the source of truth; `onDone` only triggers a refresh.

## 7. State transitions

Stored `HotLifecycle`: `draft → published ⇄ paused → archived`, `archived → draft` (restore). `enabled` is a separate kill switch. The displayed `HotPhase` is derived:

| Phase | When |
|---|---|
| draft | lifecycle draft |
| scheduled | published, enabled, next window in the future |
| active | published, enabled, now inside a window |
| paused | lifecycle paused |
| ended | published, no window now or later |
| archived | lifecycle archived |
| disabled | `enabled == false` |

"Not Eligible" is per user and shown to students as "not available" (the campaign is simply not returned for them).

## 8. Models (`hot_campaign_models.dart`)

`HotCampaign` (name, description, title, subtitle, CTA, image, lifecycle, enabled, priority) composed of: `HotSchedule` (zone, start/end or start+duration, `HotRecurrence`), `HotDuration`, `HotAudience`, `HotEligibility`, `HotPrizeConfig`, `HotAppearance`, `List<HotNotification>`. Derived: `HotCampaignView`, `HotFloating`, `HotAnalytics`. All have `toJson` / `fromJson` (the same shapes the proposed API returns).

### Mock JSON (`assets/mock/hot_campaigns/hot_campaigns.json`, real seed data)

```json
{
  "id": "HOT-HOUR",
  "demo": true,
  "nameAr": "ساعة الحظ",
  "nameEn": "Lucky Hour",
  "descriptionAr": "ساعة كاملة من الحظ كل خميس وجمعة.",
  "descriptionEn": "A full hour of luck every Thursday and Friday.",
  "titleAr": "ساعة الحظ",
  "titleEn": "Lucky Hour",
  "subtitleAr": "جوايز مميزة لمدة ساعة",
  "subtitleEn": "Special prizes for one hour",
  "ctaAr": "ادخل العجلة",
  "ctaEn": "Open the wheel",
  "lifecycle": "published",
  "enabled": true,
  "priority": 2,
  "schedule": {
    "zone": "Africa/Cairo",
    "useDuration": true,
    "duration": {
      "value": 1,
      "unit": "hours"
    },
    "recurrence": {
      "kind": "weekdays",
      "times": [
        "20:00"
      ],
      "weekdays": [
        4,
        5
      ],
      "dates": [],
      "skipDates": [],
      "paused": false
    }
  },
  "audience": {
    "gradeIds": [],
    "familyIds": [],
    "userIds": [],
    "excludeUserIds": []
  },
  "eligibility": {
    "minPoints": 0,
    "spinsPerRun": 2,
    "extraSpins": 1,
    "maxWinsPerUser": null,
    "cooldownMinutes": 1
  },
  "prizes": {
    "source": "campaign",
    "baseWheelId": "WHL-WEEKLY",
    "instructionsAr": "استلم الجايزة من أمين الخدمة.",
    "instructionsEn": "Collect your prize from the secretary.",
    "prizes": [
      {
        "id": "H-200",
        "nameAr": "٢٠٠ نقطة",
        "nameEn": "200 points",
        "icon": "stars",
        "category": "points",
        "value": 200,
        "weight": 3
      },
      {
        "id": "H-50",
        "nameAr": "٥٠ نقطة",
        "nameEn": "50 points",
        "icon": "stars",
        "category": "points",
        "value": 50,
        "weight": 30
      },
      {
        "id": "H-GIFT",
        "nameAr": "هدية مفاجأة",
        "nameEn": "Surprise gift",
        "icon": "card_giftcard",
        "category": "gift",
        "value": 0,
        "quantity": 2,
        "weight": 5
      },
      {
        "id": "H-AGAIN",
        "nameAr": "جرّب تاني",
        "nameEn": "Try again",
        "icon": "replay",
        "category": "none",
        "value": 0,
        "weight": 40
      }
    ]
  },
  "appearance": {
    "size": 92,
    "position": "bottomEnd",
    "offsetX": 12,
    "offsetY": 18,
    "badgeText": "HOT",
    "animation": "glow",
    "speed": 1.2,
    "elevation": 12,
    "showCountdown": true,
    "seasonMode": "auto",
    "endBehavior": "normal",
    "showTeaser": false
  },
  "notifications": [
    {
      "id": "n1",
      "event": "start",
      "offsetMinutes": 0,
      "titleAr": "ساعة الحظ بدأت",
      "titleEn": "Lucky Hour has started",
      "bodyAr": "لفّتين + لفّة هدية لمدة ساعة.",
      "bodyEn": "Two spins plus a bonus spin for an hour.",
      "enabled": true
    }
  ]
}
```

Three demo campaigns ship (`demo: true`, empty in the production flavor): `HOT-FLASH` (daily, 5 min, normal wheel), `HOT-HOUR` (Thu/Fri 20:00, 1 h, own prizes) and `HOT-WEEKEND` (a draft).

## 9. Audience and eligibility

`HotAudience`: grades, families, specific users, and `excludeUserIds`. Empty = everyone; the lists are a **union**; exclusion always wins. A student only ever receives campaigns they belong to (others return not-found, not a hint). Family/user scopes of staff follow `AuthorizationService`.

`HotEligibility`: `minPoints`, `spinsPerRun` + `extraSpins` (= `spinsAllowed`), `maxWinsPerUser`, `cooldownMinutes`. Managers cannot play (`wheel.err.studentsOnly`) but can preview.

## 10. Prizes and the wheel

`HotPrizeConfig.source`:
- `normal`: use an existing wheel's prizes, odds and look. Stock is **shared** with that wheel (a win decrements it).
- `campaign`: its own prizes, weights and stock, fully independent of the normal wheel. Instructions (redemption text) apply to both.

The prize is chosen by the existing `WheelEngine.draw` (the backend must do this in production; the mock simulates it) and the animation lands on the selected prize through `targetAngle`. Out-of-stock and disabled prizes are excluded by the engine. A campaign with no valid prize cannot be published (`hot.v.prizes`).

**Priority rule** when several campaigns are active: highest `priority`, then the one ending soonest, then the lowest id. Publishing is blocked when two campaigns with the same priority, intersecting audiences and overlapping windows (within 14 days) would collide (`hot.v.conflict`).

## 11. Seasonal themes

`HotLook.resolve(appearance, SeasonState)`: `seasonMode: auto` follows the current season palette; `override` uses the chosen season's theme. Explicit colors in the appearance always win. Schedule, audience, prizes and look remain independent of the season.

## 12. Notifications

Per campaign, any number of `HotNotification`: event (`beforeStart`, `start`, `beforeEnd`, `end`), `offsetMinutes`, ar/en title and body, image, enabled. In the mock, `HotCampaignScheduler` (30 s) calls `dispatchDue()`, which writes an `announcement` notification (link `/shared/spin?hot=<id>`) for every audience student, de-duplicated by `campaignId|windowStart|notificationId`, with a 10-minute grace. 🧭 In production a backend job and push provider do this.

## 13. Permissions

Module `hot_campaigns`, gate `Permission.manageHotCampaigns` (admin by default; students never). Actions: `view`, `create`, `edit`, `delete`, `publish`, `pause`, `manage_schedule`, `manage_audience`, `manage_prizes`, `manage_appearance`, `manage_notifications`, `view_analytics`. Enforced in: navigation (`ManagementNavigationBuilder`), route guards (`/dash/hot-campaigns`, `/staff/hot-campaigns` in `Rbac`), UI (buttons and tabs read only when granted) and the repository (`AuthorizationService.deny`). `save` computes the needed actions from what changed (e.g. changing only the look needs `manage_appearance`).

## 14. Admin UI

One page for web (`embedded: true`) and mobile. Filters All / Draft / Scheduled / Active / Paused / Ended / Archived, a card per campaign (phase, priority, duration, recurrence, audience, zone, current/next window, remaining time for active ones), actions, widget preview, page preview, analytics. The editor has tabs Info · Schedule · Audience · Prizes · Look (with a live `HotWheelBadge` preview) · Notifications and shows validation as a dialog. Success, failure and destructive confirmations all use `AppDialogs`.

Validation keys (`HotCampaignEngine.validate`, plus repository checks): `hot.v.name|zone|duration|start|endMissing|endBeforeStart|times|timeFormat|weekdays|dates|recRange|overlap|spins|limits|prizes|baseWheel|badge|notifText|notifOffset|audience|conflict`.

## 15. Analytics (mock)

Spins and prize distribution come from the wheel spin store; impressions, clicks and page visits from `hot_campaign_stats_v1`. Clearly labelled as mock data in the UI. Participation = unique spinners / unique viewers.

## 16. Mock implementation

Storage keys: `hot_campaigns_v1` (admin edits and deletions over the seed), `hot_campaign_stats_v1`, `hot_campaign_sent_v1`. Deleting a campaign that has spins is refused (`hot.err.hasSpins`); archive it. All mock logic sits behind `HotCampaignRepository` / `HotWheelGateway`; replace `MockHotCampaignRepository` in `injection_container.dart` with a remote one.

## 17. PROPOSED backend API 🧭 (none of this exists)

Auth: bearer token (`Authorization: Bearer <jwt>`); the server derives the user, role and scope from the token and **never trusts** a client-sent role. Errors: `401` unauthenticated, `403 {"error":"forbidden","action":"hot_campaigns.publish"}`, `404`, `409` (conflict / has spins), `422 {"errors":["hot.v.start", ...]}`, `429` spin rate limit.

| Method | Endpoint | Purpose | Request | Response |
|---|---|---|---|---|
| GET | `/api/v1/time` | server time for `TrustedClock` | – | `{"now":"2026-12-12T16:57:00.123Z"}` |
| GET | `/api/v1/hot-campaigns/floating` | what Home should show | – | `{"active":View?,"teaser":View?,"lingering":View?,"nextChange":"ISO"}` |
| GET | `/api/v1/hot-campaigns/{id}` | campaign page data (eligible users only) | – | `HotCampaignView` JSON |
| POST | `/api/v1/hot-campaigns/{id}/events` | impression / click / visit | `{"event":"click"}` | `204` |
| POST | `/api/v1/hot-campaigns/{id}/spin` | authoritative spin | `{"idempotencyKey":"…"}` | `{"prizeId":"…","angle":…,"spinsLeft":n}` or `409/422` with `hot.err.*` |
| GET | `/api/v1/admin/hot-campaigns?phase=` | list | – | `[HotCampaignView]` |
| POST | `/api/v1/admin/hot-campaigns` | create | `HotCampaign` | `201 HotCampaign` |
| PUT | `/api/v1/admin/hot-campaigns/{id}` | update | `HotCampaign` | `HotCampaign` |
| POST | `/api/v1/admin/hot-campaigns/{id}/lifecycle` | publish / pause / archive / restore | `{"to":"published"}` | `HotCampaign` |
| POST | `/api/v1/admin/hot-campaigns/{id}/enabled` | kill switch | `{"enabled":false}` | `204` |
| DELETE | `/api/v1/admin/hot-campaigns/{id}` | delete (no spins) | – | `204` / `409` |
| GET | `/api/v1/admin/hot-campaigns/{id}/analytics` | analytics | – | `HotAnalytics` |

The backend must: re-run the same validation as `HotCampaignEngine.validate`, enforce each `hot_campaigns.*` action from the changed fields, evaluate windows with a real tz database, draw the prize server-side with row-level locking on stock, and enforce spin limits/cooldown transactionally.

### Proposed database entities 🧭

`hot_campaigns` (id, names, texts, image, lifecycle, enabled, priority, schedule JSON, audience JSON, eligibility JSON, prize_config JSON, appearance JSON, created/updated by/at) · `hot_campaign_prizes` (campaign_id, prize fields, stock) · `hot_campaign_notifications` (campaign_id, event, offset, texts, enabled) · `hot_campaign_runs` (campaign_id, window_start, window_end) · `hot_campaign_spins` (id, campaign_id, run_start, user_id, prize_id, idempotency_key, at; unique key) · `hot_campaign_events` (campaign_id, user_id, event, at) · `hot_campaign_notification_log` (unique campaign_id, window_start, notification_id, user_id).

## 18. Production integration steps

1. Implement `HotCampaignRepository` against the API; register it instead of the mock in `injection_container.dart`.
2. Implement the spin on the server and have `WheelRepository` call it for `hot:` ids (the mock gateway in `mock_wheel_repository.dart` shows the seam).
3. Call `TrustedClock.sync(serverTime)` at startup, on resume and from API responses.
4. Move notification dispatch to a server job + push provider; stop `HotCampaignScheduler`.
5. Add authorization middleware per endpoint using the action table in section 13.
6. Move the seed JSON to a seeder; production builds start empty.

## 19. Tests

`test/hot_campaigns/hot_campaign_engine_test.dart` (19): 1-minute exactness, 5/15/60/custom durations, explicit end, lifecycle phases, daily with several times, weekdays, dates/bounds/skip/pause, run crossing midnight, Cairo DST, priority and conflicts, countdown text and JSON round trip, validation, effective wheel isolation, audience, trusted clock, restart/background/tab recomputation, exact boundary wake-up, performance (500 campaigns). `test/permissions/authorization_test.dart`: `hot_campaigns` admin-only default, granular grants, navigation, students never. Run `flutter test`.

Not covered by automated tests: widget/golden tests of the floating widget and the repository against the real `MockDatabase` (see "Remaining work" in the release report).

## Edge-docked floating widget ✅

The Home widget (`HotWheelFloatingHost` → `HotWheelDock`) is docked to the left or right screen edge.

- **Collapsed (default on every dashboard open):** about 45% of the wheel peeks in from the edge with a slow purple/gold/orange pulse, a few twinkling sparkles and a chevron. Only the visible wheel is tappable; the rest of the dashboard receives touches normally. No dimming.
- **Expanded:** one tap slides the whole wheel in (slide + scale + fade + short glow burst, `AnimationController`, ~0.55 s) with label, countdown and a close button; the close button slides it back (~0.34 s). Tapping the expanded wheel opens the existing spin page: the spin itself is still the one wheel engine.
- **Move:** drag up/down along the edge; release past the middle of the screen to switch edge. Edge and height are remembered per user (`LocalStorage`, key `hot_wheel_dock_<userId>`). The first position comes from the admin's campaign appearance (corner, offsets).
- **Show/hide:** `PromoPresenter` fades/scales the dock in when a campaign becomes visible and out (then removes it) when it ends; "reduce motion" turns all animation off.
- Campaign logic, eligibility, countdown, limits and points are unchanged. Limitation: the wheel spins on the spin page, not inside the floating widget; while expanded it moves vertically only.
