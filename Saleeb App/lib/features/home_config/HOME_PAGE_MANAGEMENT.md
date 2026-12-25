# Dynamic Home Page Management

> **Status (2026-12-24): remote API backed.** `RemoteHomeConfigRepository` (`data/remote_home_config_repository.dart`) calls the authenticated API for drafts, publishing, history and restore; the server enforces admin-only edits and family ownership. Sections below mentioning mock data, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

Status legend: ✅ implemented (mock) · 🧭 PROPOSED backend (nothing below the line "Future backend" exists yet).

## 1. Architecture

The Home Page is **data**, not code: a per-family `HomeConfig` (ordered list of `HomeSection`) that `HomeSectionsView` renders. This feature extends the existing `home_config` module (no parallel system).

```
domain/home_config.dart        HomeConfig, HomeSection (+settings), HomeItem (banner/campaign fields), HomeSectionType
domain/home_diff.dart          which permission a change needs (derived from the change itself)
domain/carousel_math.dart      pure carousel helpers
domain/home_config_repository.dart  interface (+ history/restore)
data/mock_home_config_repository.dart  rules: family guard, validation, publish/schedule, history
presentation/home_sections_view.dart  renders sections (trusted clock, 30 s refresh)
presentation/promo_carousel.dart      banner carousel + BannerCard
../shop/presentation/student/offer_banner.dart  the Shop offers section
../dashboard/presentation/pages/dash_home_page.dart  management UI
```

Reused as-is: draft/publish/schedule, approval workflow and audit (`family_content`), `CairoTime`, `TrustedClock`, `FamilyContentAccess`, the central permission editor, seasonal themes (`SeasonRepository`).

## 2. Sections and rendering

Section types: verse, nextMeeting, announcements, shortcuts, banner (carousel), promoCards, featured, custom, **offers**, and module cards **events, competitions, wheel, bibleReading, agpeya, community, products**. Order = list order. Per section: enabled, audience (roles), start/end window, Ar/En title and description, icon, `settings` (free-form per type, see `HomeSettings`).

Rendering (`HomeSectionsView`): `visibleFor(role, now)` → enabled, in window, audience → each section is built by type. `now` is the trusted Cairo clock, re-judged every 30 s, and the live page also re-reads the published layout every 30 s, so publishes, go-lives and expiries show up without a restart. A banner section with no active banner renders nothing (no gap). Sections fade/slide in.

## 3. Banner carousel (`banner` section)

Items are `HomeItem`: Ar/En title, subtitle, description, image, optional CTA (label + destination), start/end, audience, priority, occasion tag, optional seasonal theme tint, family. Only active, in-window, audience-eligible items show, highest priority first (stable). Settings: `autoSlide`, `intervalSec` (2–30), `arrows`, `dots`, `aspect` (`wide` 16:7, `banner` 3:1, `card` 4:3). One banner = a plain card, no controls. Phones show one page with a peek of the next; ≥640 px 72 %; ≥1000 px several side by side. Arrows only ≥700 px, RTL-aware. Auto slide pauses while touching and when the OS asks to reduce motion.

## 4. Limited-time Shop offers (`offers` section)

The section only *presents* what the Shop returns (`ShopRepository.dashboardOffers`): the student's own family, published, active, eligible, not expired, with the Shop's own price quote and countdown. Settings: `maxItems` (1–12), `layout` (`carousel`|`list`), `countdown`, `viewAll`, `featuredIds` (empty = all eligible). Featured ids are validated against the family's own offers when the layout is saved. Tapping opens the Shop product. No offer logic is duplicated; an offer ending reloads the list and the card disappears.

## 4b. Seasonal (themes) banner (`seasonBanner` section)

The running season's greeting/title/text/image/links card is now a normal section: show/hide (toggle or schedule), position, audience, and which parts appear (`showName`, `showGreeting`, `showTitle`, `showBody`, `showImage`, `showLinks`, which link groups, max links). The section's title/description override the season's greeting/text. What each season *contains* is still managed in the Seasons screen. It still renders nothing on regular days. Servant home keeps its own fixed banner.

## 5. Seasonal campaigns

A campaign is a banner with an **occasion** tag (`christmasFast`, `christmas`, `epiphany`, `resurrection`, `greatLent`, `nayrouz`, `event`, `anniversary`, `spiritual`), a window, audience, priority and optional `themeId`. The theme only tints that banner (primary color of the seasonal theme); it never changes the app theme. Changing an occasion banner needs `manage_campaigns`.

## 6. Family isolation

- Layouts, drafts, schedules, history are keyed by family id.
- The repository **stamps** `familyId` on every section and item on save; a client-supplied family is overwritten.
- Reads drop anything stamped with another family. Students always get their own family (the admin alone may name one).
- A manager must be in the family (own family or an extra family the admin granted).
- Featured offers must exist in the family's own shop.

## 7. Permissions (module `home_page`, per family, per role or per user)

`view`, `add` (add section), `edit` (edit section), `delete`, `manage_layout` (reset / restore), `reorder`, `toggle` (enable/disable), `manage_banners`, `publish_banners`, `manage_campaigns`, `manage_offers`, `schedule`, `preview`, `publish`, `view_analytics`, plus the verse/approval actions that already existed. They are independent: editing never implies publishing. What a save needs is computed from the *difference* (`HomeDiff`), not from the UI. `publish_banners` publishes only a draft whose changes are all banner changes.

Role defaults: Secretary all of the above; Assistant view, add, edit, toggle, preview (+ verse/submit/review); Servant view, add, preview (+ verse/submit); Student none; Admin everything in every family. Explicit grants/denies from the permission editor override defaults.

## 8. Draft → publish

Edits go to the draft (students unaffected). Preview shows the draft for any role. Publish now or at a Cairo date/time; approval policy per family may require review. The last 10 published layouts are kept; "Published history" restores one **into the draft** (needs `edit` + `manage_layout`).

## 9. Mock data

`assets/mock/home/family_home_configs.json`: FAM-001 (verse → 5-banner carousel [active Christmas Fast, active trip, future Epiphany, expired Nayrouz, staff-only] → shortcuts → offers (featured SF-S-01) → …) and FAM-002 (single spiritual banner first → meeting → offers as a list → verse → …). `home_config.json` is the default for any other family and now includes an offers section. Local storage keys: `home_config_{published,draft,scheduled,history}_v2_<familyId>`.

## 10. Add a new section type

1. Add the value to `HomeSectionType` (and to `homeModuleTypes` if it is just a module card, with its default route in `homeModuleRoute`).
2. Render it in `HomeSectionsView.build` (one `switch` arm).
3. Add translations `home.type.<name>` / `home.typeHint.<name>` and an icon in `dash_home_page.dart` `_typeIcons`.
4. If it has settings, read them with `section.flag/num_/str/list(HomeSettings.x)`, validate them in `MockHomeConfigRepository._validate`, and add a `HomeDiff` case if it needs its own permission.

## 11. Future backend (🧭 PROPOSED; none of this exists)

`GET /families/{id}/home` (published, filtered server-side by audience and server time), `GET|PUT /admin/families/{id}/home/draft`, `POST …/publish` (optional `at`), `POST …/schedule/cancel`, `GET …/home/history`, `POST …/home/history/{id}/restore`. The server must re-derive required permissions from the diff, stamp the family, validate offer ids against that family's shop and use its own clock.

## 12. Tests

`test/home_config/home_page_pure_test.dart` (schedule, priority, audience, diff → permission, defaults, grants) and `test/home_config/home_page_flow_test.dart` (two families, roles, isolation, scheduling, history; needs `flutter test`).
