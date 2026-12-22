# PERFORMANCE — online-first, session-isolated, paginated

Honest status: this repository contains a Flutter client and ASP.NET Core backend.
Some Flutter features still use mock/client-side paging, as described below; that
is not server-side pagination. No representative workload or profile has been
run, so no measured speed-up is claimed. The backend now negotiates Brotli/Gzip
compression for eligible responses, and concurrent student-home reads are
coalesced per user session by `RequestDeduper`.

## What exists (Flutter side)

| Piece | File | What it does |
|---|---|---|
| `SessionScope` | `session_scope.dart` | Single owner of "who is signed in". `begin(user)`, `end()`, `invalidateAll()`. Bumps a *generation* so work started before logout becomes stale. Runs registered cleaners. |
| `ScopedCache` | `scoped_cache.dart` | Memory-only, bounded (LRU), TTL cache. Key = user + family + role + feature + query. A key of another user never hits. `put(token:)` rejects late responses. |
| `RequestDeduper` / `SubmitGuard` / `IdempotencyKeys` | `request_deduper.dart` | Share identical in-flight **reads**; block double-submit of mutations; one key per user intent. Mutations are never auto-retried or shared. |
| `PagedController<T>` | `paging.dart` | First page / load more / refresh / retry / debounced search / filters. No duplicate requests, no duplicate rows, stale-response protection, wipes on logout. |
| `PagedListView<T>`, `PagedSearchField<T>` | `core/widgets/paged_list_view.dart` | Infinite scroll, skeleton, empty, error + retry, bottom loader, inline "retry" for a failed page, pull-to-refresh that keeps rows visible. Needs bounded height. |
| `AppImage` | `core/widgets/app_image.dart` | Decodes at display size (`cacheWidth/Height`), placeholder + fade, error fallback, `ImageVariant` + `AppImage.resolver` hook, bounded `ImageCache` (`configureCache`), `clearCaches()` on logout. |
| `PerfLog` | `perf_log.dart` | Names + durations only. No ids, queries, tokens or bodies. Off in release. |

## Online-only rule
No offline mode. `PagedController` never invents data: a failed first load shows an
error + retry; a failed refresh keeps the old rows and shows a "may be out of date"
banner; a failed page keeps loaded rows and offers retry. Mutations are not queued.
Sign-in tokens live in `TokenStore` (not in any cache here).

## Logout / session switch
`AuthBloc._onLogout` calls `SessionScope.end()` **first**, then clears the stored session:
1. generation bumps → in-flight pages/cache writes become stale and are dropped;
2. cleaners run: `ScopedCache`, `RequestDeduper`, every live `PagedController`,
   `GamiStore` memory, `FamilyContext`, `HomeConfigCubit`, shop currency cache,
   decoded `ImageCache`.
`_bindSession()` (injection_container) also calls `invalidateAll()` when the same
user's role / family / classes change, and `ScopedCache.invalidatePermissions()` when
`AuthorizationService` notifies.
Tested: admin → student → servant on one scope; late response after logout; same user
signing in again (`test/performance/session_paging_test.dart`, 22 pure tests pass).

## Pagination
Applied so far: **Accounts list** (`AccountsRepository.page`, `facets`).
Everything else still loads full lists — see "Not done".
* Mock: `MockPager` slices an in-memory list and flags results `PageSource.mock`.
  **This is not server pagination.** It lets UI and tests behave as they will online.
* Cursor for feeds, page/offset for admin tables; both fields exist on `PageRequest`.
* Search is debounced (350 ms) and restarts at page 1; older responses are dropped.
* "Copy all filtered" still resolves ids through the full `list` (needs a
  query-based export endpoint).

### API contract (backend must provide)
```
GET /<resource>?limit=20&cursor=<opaque>|page=1&q=&sort=&<filters>&from=&to=
-> { items:[...], nextCursor:"…"|null, hasMore:bool, total?:int }
```
* Scope (role, family, group) derived **server-side from the session**; a `familyId`
  param is validated, never trusted.
* `GET /accounts/facets`, `GET /dashboard/summary` (counts only), detail endpoints on demand.
* Indexes: (familyId, role, active, fullName), (familyId, groupId), trigram/FTS on name/phone.
* `Idempotency-Key` header on POST/PUT/DELETE; `ETag`/`If-None-Match` and gzip on GET.
* Image variants (e.g. `?w=`) from a CDN/resizer — **none exists yet**; set `AppImage.resolver` when it does.

## Not done (be explicit)
* Pagination is **not** applied yet to: shop products, community feed, notifications,
  competitions/challenges/submissions, events, audit, media. `PagedController` +
  `PagedListView` are ready for them.
* ETag/conditional GET and request cancellation are not implemented. Dio has a
  safe-request retry policy; the server also negotiates Brotli/Gzip for eligible
  API responses (`Accept-Encoding`). Compression reduces response bytes at the
  cost of CPU and has not been benchmarked with production payloads.
* `RemoteHomeRepository` coalesces identical concurrent reads within one
  `SessionScope`; the server still authorizes every actual request and remains
  the source of truth. No response cache or stale data is introduced by this.
* Images: no disk cache (no `cached_network_image` dependency was added); no CDN.
* No measurements. Nothing here is claimed to be faster until profiled.
* Reels/video lifecycle, isolates for heavy JSON, and widget-rebuild audit of each
  dashboard are not done.
* `test/` widget/flow tests need `flutter test`; only pure logic was run here.

## Measuring
`flutter run --profile`, DevTools → Performance (frame times), Memory (long scroll,
open/close pages), Network. Use `PerfLog.snapshot()` for `page.<name>` timings.
Load scenario: 10 000 synthetic accounts via `MockPager` (see test) — then repeat
against a real endpoint.

## Pagination coverage (dash42)

| List | Status |
|---|---|
| Accounts | Paged (40/page), debounced search — mock source |
| Community feed | Paged (20/page) via `PagedAsyncCubit` + `FeedRepository.getFeedPage` — **mock source** (`MockListSource` slices the full list) |
| Shop: student orders | Paged (20/page) via `PagedController` + `ShopRepository.myOrdersPage` — **mock source** |
| Shop: admin orders and inventory | **Render windowing only** (`WindowedListView`, 25 rows at a time) — the full list is still fetched |
| Notifications | Render windowing only (25 at a time) — full list still fetched by the bloc |
| Gamification: student competitions and challenges | Render windowing only (12 at a time) |
| Gamification admin tables | Already use `PagedTable` (client-side) |
| Shop student catalog (grid) | Render windowing (24 at a time, resets on search/filter) |
| Shop admin ledger and audit | Render windowing (30 / 40) |
| Wheel: my history, audit log | Render windowing (25 / 40) |
| Attendance: student history | Render windowing (30) |
| Wheel participation table, wheel points table, org/accounts audit, reels, leaderboards | **Not done** (the wheel tables are `DataTable`s capped at 150 rows) |

`PagedAsyncCubit` (lib/core/async/paged_async_cubit.dart) is the drop-in for any `AsyncCubit<List<T>>`: implement `fetchPage` + `idOf`, wrap the list in `LoadMoreOnScroll`, add `PagedFooter` as last item. Mutations refetch up to the depth already scrolled (cap 200).

Server contract for feed: `GET /feed?limit=20&cursor=<opaque>` -> `{items,nextCursor,hasMore}`.
Mock pagination does not reduce data transferred; no speed-up has been measured. `test/performance/paged_async_cubit_test.dart` was written but could not be executed in the offline harness; run `flutter test` on it.

`WindowedListView` only limits how many rows are built; it does not reduce what is fetched. Only the feed, accounts and student shop orders have a page-shaped repository contract.

### Management and audit screens (dash45)

Render windowing (30–40 rows at a time): accounts history, org audit log, family-member candidate picker.
Already lazy or capped, left as is: permissions audit (`ListView.separated`), content publishing audit (capped at 30), gamification and shop audit tables.
Not changed: families/org cards (a handful of families), the org tree's nested student lists, and the permission catalog screens (fixed list defined in code).

### Reels, comments, profile media (dash46)

* Reels: `ReelsCubit` is a `PagedAsyncCubit` (8 per page, next page requested when the viewer is 3 reels from the end) via `ReelsRepository.feedPage` — **mock source**. Video was already created only for the visible reel (`PageView.builder` + `active`), unchanged.
* Post comments: render windowing (20 root comments at a time, replies grouped with their root).
* Profile photo/video grid: render windowing (30 at a time).
* Dashboard users: `PagedTable` already paginates client-side; left as is.
* `shrinkWrap: true` audit (16 uses): forms and dialogs, config reorder lists (small) and logs capped at 40–80 were left. The two that could grow (profile media grid) was fixed. The event registrations dialog (`events_management_page.dart`) still builds every registration.
