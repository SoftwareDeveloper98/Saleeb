# Family Shop (`lib/features/shop`)

> **Status (2026-12-24): remote API backed.** `RemoteShopRepository` (`data/remote_shop_repository.dart`) calls the authenticated API (products, categories, offers, wallet ledger, idempotent atomic purchase, orders, currency distribution, stats); the server enforces stock, balance, idempotency and family scope. Sections below mentioning mock seed files, local storage or **PROPOSED** endpoints are historical. See `Saleeb App/docs/API_INTEGRATION_STATUS.md`, `Saleeb App/docs/QA_TEST_PLAN.md` and `docs/RELEASE_SCALE_PLAN.md`.

An independent shop and virtual currency per family. It replaces the old church-wide points shop (`features/rewards` shop pages, removed). Everything runs on local JSON mock data behind a repository interface, so a real API can replace it later.

## 1. Architecture

```
domain/shop_core.dart          pure Dart: currency, products, offers, pricing, ledger, orders, ShopPerm
domain/family_shop_access.dart per-family permission resolution
domain/shop_repository.dart    ShopRepository interface + view models
data/family_shop_store.dart    seed JSON + local overlay (saved wins, tombstone deletes)
data/mock_shop_repository.dart all rules: guards, purchase, distribution, orders, stats
presentation/student/          shop, product, wallet, orders, dashboard offer banner
presentation/admin/            hub, workspace, section pages, routes
assets/mock/shop/              fshop_*.json seed data
```

Every record carries `familyId`. Nothing about families, products or currency names is hardcoded.

## 2. Wallet = existing points balance

There is one authoritative balance per student: the existing points balance (`MockDatabase.balanceOf/addPoints`). The shop brands it with the family currency. `CurrencyTransaction` is an immutable ledger beside it. No second balance exists, and a balance is never usable in another family's shop (a student only ever sees their own family).

## 3. Products and categories

Ar/En name and description, images, category, price, original price, quantity (`null` = explicit unlimited), status (Draft / Active / Out of Stock / Hidden / Archived), featured, specs, redemption instructions, dates. Students see only Active and Out of Stock. Zero stock is shown as Out of Stock automatically. Categories are per family: create, edit, reorder, delete (blocked while they hold products). A sold product is archived instead of deleted.

## 4. Currency configuration

Per family (`fshop_configs.json`): Ar/En name and plural, icon (library name or image path), color, display format (`amountName`, `nameAmount`, `amountIcon`), descriptions, active flag, plus shop title, accent and order expiry days. The same `CurrencyIcon` / `CurrencyAmount` widgets are used in wallet, prices, purchase confirmation, balance, transactions and dashboards. A family without a config has its shop disabled.

## 5. Offers and scheduling

Product-specific or category-wide; percent or fixed price; banner image; start/end; audience (grades); max per user; total limit. Stored states: Draft, Active, Disabled, Archived. Scheduled / Active / Expired are derived from the time (`statusAt`); a sold-out limit expires early. Times are picked and shown in Africa/Cairo and evaluated on the trusted clock (`TrustedClock`), not the device clock. The cheapest eligible same-family active offer wins. Creating never publishes: a new active offer is saved as a draft unless the user has `offers_publish`.

## 6. Dashboard integration

`ShopOfferBanner` on the student home: product image, name, original and discounted price, percent badge, countdown, start/end and a Shop Now button. Only the user's own family and audience-eligible offers. It reloads when the countdown ends, so the card disappears and the price returns to normal. Glow animation honors reduce-motion.

## 7. Currency distribution and ledger

Distribution dialog: student name and photo, current balance, amount, mandatory reason, then a confirmation (current → new balance, reason, manager). Writes an immutable ledger record: id, family, student, signed amount, type, reason, issuer id and role, timestamp, previous and new balance. Idempotent by key. Corrections are reversal records (reason required, one per transaction, refused if the balance is too low); the original is never edited. Filters: student, manager, date range, type. Scope: admin all; secretary own family; assistant/servant only students in their existing award-points scope; student none.

## 8. Purchase flow

Product → confirm (before/after balance) → the repository re-validates: family match, shop enabled, status, stock, quantity, balance, offer validity, per-user cap. Then, without any await between checks and writes: deduct, decrement stock, count the offer, create order, ledger line, audit. Idempotent by key (duplicate taps), no negative balance, no overselling. The client is never authoritative. In production this must be one server transaction.

## 9. Orders

Pending → Approved → Ready for Collection → Completed; Rejected, Cancelled, Expired. Rejected, cancelled and expired orders refund balance, stock and offer count with a ledger refund line, and notify the student. Open orders expire after `orderExpiryDays`. Students track and cancel their pending orders; managers need `orders_manage`.

## 10. Permissions

Module `shop` in the central catalog (appears in `/dash/permissions` with per-family grants). Actions: `view`, `manage`, `products_view/create/edit/delete`, `categories_manage`, `inventory_manage`, `offers_view/create/edit/delete/publish`, `currency_view`, `currency_manage_settings`, `currency_distribute`, `currency_view_transactions`, `orders_view`, `orders_manage`, `analytics_view`. Resolution (`FamilyShopAccess.can`): admin → in the family → explicit deny → explicit allow → role default. Role defaults: Secretary everything except `currency_manage_settings`; Assistant view, products view/create/edit, inventory, offers view/create/edit, currency view, orders; Servant view, products view, offers view; Student none. Checked in every repository method, not only in the UI. `Permission.manageShop` was added to RBAC (family scope).

## 11. Isolation

- Manager calls check `can(user, action, familyId)`; the family id from the UI is never trusted.
- A student's family comes from the account; another family's product id looks like Not Found.
- Product ids cannot overwrite another family's record; offer targets must belong to the family.
- The workspace re-validates the family in the route; the switcher keeps the section; bodies are keyed by family; `FamilyContext` is cleared on family change; the currency chip cache is invalidated on save.

## 12. Admin UI

Dashboard → Shop Management: all-families cards, totals, and a comparison table. Select a family to open its workspace (the family name is always shown, with a switcher for admins). Sections, hidden when not permitted: Overview, Products, Categories, Offers, Inventory, Orders, Currency Settings, Currency Distribution, Transactions, Analytics, Permissions, Audit. A manager of a single family goes straight to it. Routes: `/dash/shop`, `/dash/shop/:id`, `/dash/shop/:id/:section`.

## 13. Mock data (`assets/mock/shop/`)

- FAM-001: currency استافرو / Stavro (stars, gold), 6 products (one hidden, one unlimited), offers: active 25% (max 2 per user), scheduled category 10%, expired, draft.
- FAM-002: علامة / Mark (verified, blue, name-before-amount), 5 products (one at zero stock), a fixed-price offer with a limit of 5.
- FAM-003: no config → shop disabled.
- Orders and ledger for both families. Seed times are relative and resolved against a session anchor so offers really start and end.

## 14. Future backend (PROPOSED, none exist yet)

`GET /families/{id}/shop/config`, `PUT …/config`, `GET|POST|PUT|DELETE …/products`, `…/categories`, `…/offers`, `POST …/offers/{id}/publish`, `POST …/products/{id}/stock`, `POST …/purchases` (idempotency key, one DB transaction), `GET …/orders`, `POST …/orders/{id}/status`, `POST …/currency/distributions`, `POST …/currency/transactions/{id}/reverse`, `GET …/currency/ledger`, `GET /me/wallet`, `GET /me/offers/active`, `GET …/analytics`. The server must re-check permission, family, balance, stock and offer validity and use its own clock.

## 15. Tests

`test/shop/shop_core_test.dart` (pure) and `test/shop/shop_flow_test.dart` (repository: isolation, purchase, offers, distribution, ledger, orders, permissions, analytics).

## 16. Category promo banners (carousel on the Shop home)

**What:** management creates banners tied to ONE category of the family. Each shows a carousel of that category's eligible products above the catalog on the student Shop home. Banners are an extension of the existing Shop: they store ids and rules only (`CategoryBanner` in `shop_core.dart`); products, prices and offers are always read from the catalog and `ShopPricing`.

**Rules (all in `BannerResolver`, pure and unit-tested):**
- Only products of the banner's own family AND category, visible to students (active / sold-out), never hidden, draft or archived. A manual pick is still limited to that category (the editor clears picks when the category changes; the repository rejects others).
- Filters: featured only, active-discount only (uses `PriceQuote.discounted`, so expired or other-family offers never count), available only (default on), manual product list.
- Sorting: featured first, highest discount, newest, lowest price, highest price, custom (manual order). Max 1–20 items.
- No eligible product = the banner is not drawn. Nothing unrelated is ever used as a fallback.
- Live = published AND inside `start`/`end` (Cairo-trusted clock). Order = `priority`, set with the up/down buttons.

**Carousel (`student/category_banner_carousel.dart`):** auto-switch every 2–30 s (configurable, can be off); slide or fade; manual swipe can be disabled; arrows on screens ≥ 600 px; page dots; pauses while a finger or the mouse is on it and resumes 2 s later; system reduce-motion turns off auto-switching and the animations; offer countdown (optional) reloads the home when it ends; tapping a card opens `ShopRoutes.product(id)` (the existing product page). CTA: none, view category, all products, all offers, featured (opens the category). While the student searches or filters, the banners are hidden.

**Management:** Shop workspace → Banners (`ShopBannersAdminPage`): create, edit, publish/disable, delete, reorder, schedule, category, product picks, filters, sorting, carousel settings, CTA text, artwork picker (media library), and a preview of what would show right now.

**Permissions (`ShopPerm`, module `shop`):** `banners_view`, `banners_create`, `banners_edit`, `banners_delete`, `banners_publish`, `banners_schedule`, `banners_manage_categories`, `banners_manage_products`, `banners_manage_carousel`, `banners_reorder`. Defaults: admin all; secretary all; assistant view/create/edit/products/carousel/reorder (no publish, delete, schedule or category change); servant view; student none. The repository checks each part separately (a person who can edit the text cannot change the product rules, schedule or carousel settings, or publish, without the matching right).

**Family isolation:** every banner has a `familyId`; reads and writes go through the same family check as products. A manager of one family cannot read, edit, publish, delete or reorder another family's banners.

**Mock data:** `assets/mock/shop/fshop_banners.json` (FAM-001: Devices, Headphones, a Gifts draft; FAM-002: Special rewards, Stationery deals with the discounted-only filter). Local edits overlay it like the other shop data.

**Not done / honest limits:** the artwork is stored and picked but the carousel does not draw it; there is no crop or aspect enforcement; the preview does not apply a student's grade audience (the live home does); previews and flow tests were not run on a device; `category_banner_flow_test.dart` needs `flutter test` (asset bundle), `category_banner_test.dart` is pure.
