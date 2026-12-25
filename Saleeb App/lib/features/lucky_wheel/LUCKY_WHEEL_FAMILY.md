# Family Lucky Wheel & Hot Wheel Campaigns

> **Status (2026-12-24): remote API backed.** `RemoteWheelRepository` (`data/remote_wheel_repository.dart`) serves family wheels and spins; hot campaigns use `RemoteHotCampaignRepository`; the server performs the draw, stock and eligibility checks. Sections below mentioning mock data, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

Status legend: ✅ implemented in the app (mock data on the device) · 🧭 PROPOSED backend behaviour (not built; no endpoint is invented here, only the operations a backend must provide).

## 1. One feature, one engine ✅

"Lucky Wheel — عجلة الحظ" is **one** feature with **two operating modes** of the **same** engine:

| | Regular wheel | Hot Wheel Campaign |
|---|---|---|
| Wheel id | `WHL-…` | `hot:<campaignId>` |
| Model | `LuckyWheel` | the same `LuckyWheel`, built by `HotCampaignEngine.effectiveWheel` |
| Window | optional start/end dates | exact start/end instant (any duration, e.g. 3 or 4 minutes; future start allowed) |
| Limits | family `regular` limit | family `hot` limit (separate) |
| Spin, draw, stock, history, redemption, extra spins | `MockWheelRepository.spin` | **the same method** |

There is no second wheel engine. `MockWheelRepository` is the only place that draws a prize, takes stock, records a spin and charges points. `HotCampaignRepository` only decides *when and for whom* a campaign is open (`HotWheelGateway.access`).

Code map (all under `lib/features/`):

- `lucky_wheel/domain/family_wheel_core.dart` — pure rules (no Flutter): `ResetPolicy`, `ModeLimit`, `PointsSpinRules`, `FamilyWheelConfig`, `WheelLimits`, `ExtraSpin`, `RedemptionFlow`, `WheelPerm`, `CampaignOverlap`, `SpinAcceptance`.
- `lucky_wheel/domain/family_wheel_access.dart` — the single family-scoped permission check.
- `lucky_wheel/data/family_wheel_store.dart` — per-family config, extra-spin (points) ledger, redemptions, audit log.
- `lucky_wheel/data/mock_wheel_repository.dart` — the engine. `hot_campaigns/data/mock_hot_campaign_repository.dart` — campaign schedule, audience, family gate, overlap rule.
- `lucky_wheel/presentation/admin/` — family hub, workspace, section pages, prize editor. `lucky_wheel/presentation/lucky_wheel_page.dart` — student screen. `hot_campaigns/presentation/hot_wheel_widget.dart` — floating widget.

## 2. Independent wheel per family ✅

- Every wheel (`LuckyWheel.familyId`), campaign (`HotCampaign.familyId`), spin (`WheelSpin.familyId`), extra spin, redemption, audit entry and config carries an explicit `familyId`. A campaign belongs to exactly one family; the family of an existing wheel or campaign cannot be changed (`lw.v.familyLocked`).
- A family has its own `FamilyWheelConfig`: enabled flag, title, regular and hot free spins per day, reset policy, points rules, low-stock threshold. Nothing is hardcoded: family names, durations, prize counts and limits all come from data.
- Wheels have a dynamic number of segments (the enabled prizes). A wheel borrowed by a campaign must be of the same family (`lw.v.baseFamily`).
- The family of the **signed-in student** is read from the account record, never from the screen. For a student, another family's wheel or campaign is "not found" by id.

## 3. Admin navigation ✅

Dashboard → **Lucky Wheel** → Select Family → Manage Wheel. Routes: `/dash/wheel` (hub), `/dash/wheel/<familyId>[/<section>]`, `/dash/wheel-editor/<wheelId>`. `/dash/hot-campaigns` and `/staff/hot-campaigns` open the same hub.

- A family manager (one family) goes straight to their family. The admin can use cards or an "all families" table.
- The selected family is shown in the header ("Managing the wheel of …") and in the breadcrumb; the switcher keeps the current section and rebuilds every page from scratch (keyed by family), so one family's state never survives a switch. The route is re-validated: a manipulated URL shows "unauthorized".
- Sections: Wheels · Prizes & stock · Hot campaigns · Spin limits · Points spins · Participation · Redemptions · Analytics · Audit log. Each appears only if the user holds a matching permission in that family. Preview: the editor's Preview tab and the campaign widget preview.

## 4. Roles and permissions ✅

Order: Admin → Secretary → Assistant → Servant → Student. Module id `lucky_wheel`; actions are separate and never imply each other:

`view`, `manage_appearance`, `manage_settings`, `add_prize`, `edit_prize`, `delete_prize`, `manage_inventory`, `edit_probabilities`, `create_campaign`, `edit_campaign`, `delete_campaign`, `publish_campaign`, `schedule_campaign`, `manage_daily_limits`, `manage_points_spins`, `view_history`, `view_analytics`, `manage_redemptions`.

| Role | Default |
|---|---|
| Admin | everything, every family |
| Secretary | everything, **own family only** |
| Assistant | view, add/edit prizes, inventory, create/edit campaigns, history, redemptions — **no** publish, schedule, limits, points, probabilities |
| Servant | view, history |
| Student | nothing (spins by eligibility) |

The admin's explicit allow/deny (permission editor) overrides these defaults; deny beats allow. A non-admin must be in the family (their own, or one the admin granted). `FamilyWheelAccess.can` is called by the repositories (the UI hides buttons only as a convenience). Saves derive the needed actions from what changed: new prize = `add_prize`, removed = `delete_prize`, changed stock = `manage_inventory`, changed weight = `edit_probabilities`, changed look = `manage_appearance`, other fields = `manage_settings`; for campaigns, schedule = `schedule_campaign`, prizes = `edit_prize`, lifecycle publish/pause = `publish_campaign`.

## 5. Hot Wheel Campaigns ✅

Fields: name, description, family, start instant + duration (or end), prizes (own or the family wheel's), audience (grades/users **inside** the family), priority, appearance, optional notifications, optional price per extra spin. Recurrence (daily/weekdays/dates) is supported; the mock seeds use a 3-minute campaign (family 1) and a 4-minute one (family 2) that repeat every 10/15 minutes so the demo always has one close.

- **Overlap rule:** two campaigns of the same family with the same priority that would run together cannot both be published (`hot.v.conflict`); a different priority is the explicit rule that allows it (higher wins). Other families never conflict.
- **Expiry:** a campaign stops accepting *new* spins at its end instant. A spin accepted before the end keeps its result: the prize is stored with the spin, the screen animates to that stored segment, and replaying the same idempotency key after the end returns the same prize (`SpinAcceptance`).
- **Floating widget:** shown only when the campaign belongs to the user's family, the family wheel and hot mode are on, the run is active (or a teaser before it), and the user is in the audience. The countdown uses the run's real start/end instants and the trusted clock; the widget disappears at the exact end.

## 6. Daily spin limits ✅

Per family and per mode (regular / hot) there is a free-spins-per-day number. Spins are tracked per user, family, wheel or campaign. The reset policy is one explicit choice per family:

- `calendarDay` — free spins return at 00:00 **Africa/Cairo** (DST handled by `CairoTime`).
- `rolling24h` — each free spin returns exactly 24 hours after use; with N per day the oldest spin frees a slot first.

The student sees spins left (free / extra), and the next free-spin time. The authoritative count is computed from stored spins, not from local counters (🧭 backend: the same calculation server-side so every device agrees).

## 7. Points-based extra spins (استافرو) ✅

Per family: enabled, points per spin, max extra per day, allowed in regular and/or hot mode; a campaign can override the price. `buyExtraSpin` validates mode, cost, daily cap and balance, deducts, grants one spin and records an `ExtraSpin` (user, family, wheel, campaign, points, spins, time, status, idempotency key). Retrying the same key returns the first purchase and never deducts twice; a failed save refunds the deduction; the balance never goes below zero; a granted extra spin is marked used by exactly one spin. Free spins are consumed before extra spins. The ledger doubles as the PointsTransaction record. 🧭 Backend: deduct + grant + record in one transaction.

## 8. Prize selection, inventory, redemption ✅

- The prize is chosen in the repository from the weights of prizes that can be won now (enabled, weight > 0, in stock, not expired). A "no prize" category is a configurable outcome. The screen animates to the segment index the repository returns, so the animation always ends on the drawn prize. Validation refuses misconfigured wheels (`wheel.err.misconfigured`).
- Prize fields: names, description, icon/image, category (reward type: points, stafro, voucher, coupon, badge, achievement, gift, custom, none), value, quantity (empty = explicit **unlimited**), weight, enabled, validity date, redemption instructions. Stock is decremented under a lock, never below zero; sold-out prizes are skipped; low-stock warnings use the family threshold.
- Prizes that need a hand-over create a redemption (`pending → approved → redeemed`, or `rejected`/`expired`), handled by managers with `manage_redemptions` in the winner's family. A user is notified when a prize is won and when it is approved.

## 9. History and analytics ✅

A user sees only their own history (date, wheel, campaign, prize, free/points, redemption status). Managers see their family; the admin sees every family (hub table). Per family: total spins, unique participants, free vs points spins, points spent, prize distribution, campaign participation, redemption counts, remaining inventory and low stock.

## 10. Appearance ✅

Each wheel keeps its own style (colors, segment colors, animation, decorations, seasonal skins); each campaign its own widget look; the family config holds a title shown on the student screen. The official logo is never redrawn: family logos are the existing assets.

## 11. Time ✅ / 🧭

All decisions use `TrustedClock` (monotonic, not the device clock) and Africa/Cairo day boundaries. Mock: the clock anchors to the device once. 🧭 Backend: server time, returned with every response.

## 12. Security and isolation ✅

Enforced in repositories (every read and write checks the family), state (pages are keyed by family) and navigation (routes re-validate). Not trusted: a `familyId` from the UI. Cross-family access is blocked for routes, wheel/campaign/prize ids, history, points transactions, redemptions and analytics. Wheel state holds no cache outside the cubits of the open page; sign-out clears the selected family (`FamilyContext`). Notifications go only to students of the campaign's family.

## 13. Mock data ✅

`assets/mock/wheel/wheels.json`, `family_wheel_configs.json`, `wheel_redemptions.json`, `spins.json`; `assets/mock/hot_campaigns/hot_campaigns.json`.

| | أسرتي (FAM-001) | أسرة العذراء (FAM-002) |
|---|---|---|
| Regular free spins | 1/day, calendar-day reset | 2/day, rolling 24 h |
| Hot free spins | 1 | 2 |
| Points spins | 10 points, max 3/day, regular + hot | 15 points, max 2/day, regular only |
| Campaign | 3 min, every 10 min, price 5 points | 4 min, every 15 min, own prizes |
| Wheel | 5 prizes (gift stock 3) | 6 prizes (icon stock 4, vouchers 10) |

Demo flow: sign in as admin (`SRV-0005`) and switch families; as a secretary (`SRV-0003` / `SRV-0030`) to configure; as `STU-0001` / `STU-0012` to spin, use the free spin, buy an extra one, and watch the floating widget appear and expire.

## 14. PROPOSED backend (not built)

Operations a backend must provide with the same rules: read a family's wheel and the user's allowance; spin (server draws, stores, returns segment; idempotent by key); buy extra spin (atomic, idempotent); manage config/prizes/campaigns/redemptions with the permission model above; list history/analytics scoped by family; push notifications. Server time must be returned with each response. No URLs or payloads are fixed here.

## 15. Tests

- Pure (no Flutter): `test/lucky_wheel/family_wheel_core_test.dart` (reset policies in Cairo time incl. DST, allowance, purchase validation, redemption flow, overlap, expiry, config, role defaults), `test/hot_campaigns/hot_campaign_engine_test.dart`, `test/permissions/authorization_test.dart`.
- Flow (needs `flutter test`): `test/lucky_wheel/family_wheel_flow_test.dart` (isolation, free-spin consumption, extra spins and idempotency, inventory, redemptions, hot expiry, overlap, permissions). These have not been run in this environment.
