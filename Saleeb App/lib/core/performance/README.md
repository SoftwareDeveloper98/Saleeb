# PERFORMANCE — online-first, session-isolated, paginated

Status (2026-12-24): the Flutter app has no mock data layer; every feature
repository is a `Remote*Repository` calling the ASP.NET Core API. The backend
enables Brotli/Gzip response compression (`UseResponseCompression`) for eligible
responses. Concurrent identical reads (e.g. student home) are coalesced per
session by `RequestDeduper` in the remote repositories. Server-side paging
(`page`/`pageSize`, `PagedResult`) is used for accounts, community feed, reels,
shop student orders and post comments; other list endpoints are paged on the
server and the remote repositories loop pages (`hasNext`) to load the full list
before UI render windowing. `MockPager` and `MockListSource` remain only inside
`paging.dart` as pure-test helpers; production repositories do not use them. No
representative production workload or profile has been benchmarked here, so no
measured speed-up is claimed.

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
signing in again (`test/performance/session_paging_test.dart`).

## Pagination
Server paging is implemented in the remote repositories and backend controllers
(`page`/`pageSize` with `PagedResult`, max page size 100):
* Accounts list (`RemoteAccountsRepository.page`, `PageRequest(size: 40)` with
  debounced search), community feed (`getFeedPage`, page size 20), reels feed
  (page size 8), shop student orders (`myOrdersPage` via `PagedController`, 20/page)
  and post comments fetch paged slices incrementally.
* Notifications and other list endpoints are paged by the API; their remote
  repositories currently loop pages (100/page) until `hasNext` is false, then the
  UI applies render windowing.
* `PagedController` / `PagedAsyncCubit` drive infinite scroll and debounced search
  (older responses are dropped; search restarts at page 1).
* `MockPager` / `MockListSource` are retained only as in-memory helpers in
  `paging.dart` for unit tests; production repositories do not use them.
* "Copy all filtered" resolves ids through the full list/API pages where no
  query-based export endpoint exists.

### Backend contract
```
GET /<resource>?page=1&pageSize=20&q=&sort=&<filters>
-> { items:[...], page, pageSize, totalCount, totalPages, hasNext, hasPrevious }
```
* Scope (role, family, group) is derived **server-side from the session**; a
  `familyId` param is validated, never trusted.
* `GET /accounts/facets` and summary endpoints return counts only; detail endpoints
  load on demand.
* Indexes exist for scope/paging queries (see `Saleeb Backend/docs/Architecture_and_Audit.md`).
* `Idempotency-Key` header on mutating purchase/order routes; gzip/Brotli response
  compression is enabled on the server.
* Image variants (e.g. `?w=`) from a CDN/resizer do not exist yet; set
  `AppImage.resolver` when they do.

## Not done (be explicit)
* ETag/conditional GET and request cancellation are not implemented. Dio has a
  safe-request retry policy; the server also negotiates Brotli/Gzip for eligible
  API responses (`Accept-Encoding`).
* `RemoteHomeRepository` coalesces identical concurrent reads within one
  `SessionScope` (via `RequestDeduper`); the server still authorizes every actual
  request and remains the source of truth. No stale data is introduced by this.
* Images: no disk cache (no `cached_network_image` dependency was added); no CDN.
  Bundled Cairo font avoids runtime font downloads.
* No production measurements. Nothing here is claimed to be faster until profiled.
* Reels/video lifecycle, isolates for heavy JSON, and widget-rebuild audit of each
  dashboard are not done.
* Widget/flow tests run in the offline suite (`flutter test --no-pub`); live tests
  require `LIVE_*` defines.

## Measuring
`flutter run --profile`, DevTools → Performance (frame times), Memory (long scroll,
open/close pages), Network. Use `PerfLog.snapshot()` for `page.<name>` timings.
Load scenario: profile against a seeded API with realistic list sizes; pure paging
tests cover `MockPager` behavior.

## Pagination coverage (dash42)

| List | Status |
|---|---|
| Accounts | Paged (server `page`/`pageSize`, 40/page) via `RemoteAccountsRepository.page`, debounced search, manual load-more |
| Community feed | Paged (server page 20) via `PagedAsyncCubit` + `RemoteFeedRepository.getFeedPage` |
| Reels feed | Paged (server page 8) via `ReelsCubit`/`PagedAsyncCubit` + `RemoteReelsRepository` |
| Shop: student orders | Paged (server page 20) via `PagedController` + `RemoteShopRepository.myOrdersPage` |
| Post comments | Server `page`/`pageSize` in `RemoteInteractionRepository` + render windowing (20 root comments) |
| Notifications | Remote repository loops API pages (100/page) until `hasNext` is false; UI render windowing (25 at a time) |
| Shop admin orders/inventory, student catalog, ledgers/audit | Remote repositories loop API pages (100/page) to fetch the full list; render windowing (24–40 rows at a time) |
| Gamification admin tables | `PagedTable` client-side paging over API list (API returns paged results) |
| Wheel history/audit, attendance history, leaderboards | Render windowing / capped DataTables; endpoints are paged where available |

`PagedAsyncCubit` (lib/core/async/paged_async_cubit.dart) is the drop-in for any
`AsyncCubit<List<T>>`: implement `fetchPage` + `idOf`, wrap the list in
`LoadMoreOnScroll`, add `PagedFooter` as last item. Mutations refetch up to the depth
already scrolled (cap 200).

Server contract for feed-shaped lists: `GET /feed?page=1&pageSize=20` ->
`{items,page,pageSize,totalCount,totalPages,hasNext,hasPrevious}`.

`WindowedListView` limits how many rows are built; combined with server paging it
avoids loading full lists. Screens that still fetch full small lists (audit caps,
family cards, permission catalog) are intentional.

### Management and audit screens (dash45)

Render windowing (30–40 rows at a time): accounts history, org audit log,
family-member candidate picker. Already lazy or capped: permissions audit,
content publishing audit (capped at 30), gamification and shop audit tables.
Not changed: families/org cards (a handful of families), the org tree's nested
student lists, and the permission catalog screens (fixed list defined in code).

### Reels, comments, profile media (dash46)

* Reels: `ReelsCubit` is a `PagedAsyncCubit` (8 per page, next page requested when
  the viewer is 3 reels from the end) via `ReelsRepository.feedPage` (remote API
  paging). Video is created only for the visible reel (`PageView.builder` + `active`).
* Post comments: render windowing (20 root comments at a time, replies grouped with
  their root).
* Profile photo/video grid: render windowing (30 at a time).
* Dashboard users: `PagedTable` client-side; API is paged.
* `shrinkWrap: true` audit (16 uses): forms and dialogs, config reorder lists (small)
  and logs capped at 40–80 were left. The profile media grid was fixed; the event
  registrations dialog still builds every registration for that event.
