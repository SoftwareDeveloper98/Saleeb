# Osrety — ASP.NET Core Web API

Production-oriented **single backend monolith** for the **Osrety (أسرتي)** Flutter church-student app (Android, iOS, Web/PWA). .NET 10, EF Core 10, SQL Server for development, tests and production, JWT + rotating refresh tokens, role + permission + family/group scope enforcement on the server.

This solution merges the original **Saleeb Backend 1** (the API contract used by the Flutter app) and the unique modules of **Saleeb Backend 2** (Scripture and Church Management) into one cleanly layered codebase. See section 8. It follows clean-architecture conventions (layering, sealed types, XML-doc rationale, NetArchTest architecture rules, Serilog + OpenTelemetry wiring) while deliberately preserving the existing service-based use cases and the Flutter HTTP contract — see section 9.

```
Saleeb Backend/
├── src/Saleeb.Domain/          entities, PermissionCatalog (223 baseline keys + 3 Extended; 226 enforced via RuntimeAll), pure rules
├── src/Saleeb.Application/     abstractions + use-case services (Features/: one folder per module) + access, points, notifier, branding, auth-state cache
│   └── Features/Scripture/ · Features/ChurchManagement/   merged from Backend 2
├── src/Saleeb.Infrastructure/  EF Core + 39 migrations, seeding, JWT/password/QR, sanitized file storage
├── src/Saleeb.Api/             thin sealed controllers (Features/), Extensions/ObservabilityExtensions.cs, middleware, Program.cs
├── tests/Saleeb.ArchitectureTests/  11 architecture rules (NetArchTest — dependency direction, sealed controllers/services)
├── tests/Saleeb.UnitTests/         100 unit tests (rules, options, audit stamping, storage health check, recovery, outbox logic, JWT error mapping)
├── tests/Saleeb.IntegrationTests/  149 end-to-end tests (SQL Server migrations on LocalDB or `saleeb_TEST_SQLSERVER`)
├── docs/   API_Documentation.md · Architecture_and_Audit.md · SCRIPTURE.md · CHURCH_MANAGEMENT.md ·
│           Flutter_Integration_Guide.md · Deployment_Guide.md · Hostinger_Deployment.md · swagger.json
├── database/Saleeb_idempotent.sql  idempotent SQL Server script (all 39 migrations; 90 application tables, 173 indexes)
├── tools/generate-api-docs.mjs     regenerates docs/API_Documentation.md from docs/swagger.json (`--check` verifies it is in sync)
├── .editorconfig                   formatting defaults for editors / `dotnet format` (no build warnings)
├── deploy/ nginx.conf · Caddyfile · saleeb-api.service · sql/ (db-init + migrate scripts)
├── Dockerfile · docker-compose.yml · .env.example · Saleeb.sln
```

## 1. Prerequisites
.NET SDK 10.0, optionally SQL Server 2019+/Docker, `dotnet-ef` 10.0.x (`dotnet tool install -g dotnet-ef --version 10.0.16`).

## 2. Open / build / test
```bash
cd Saleeb Backend
dotnet build Saleeb.sln -c Release
dotnet test  Saleeb.sln -c Release          # 260 tests (100 unit + 149 integration + 11 architecture)
node tools/generate-api-docs.mjs --check    # fails if docs/API_Documentation.md drifted from docs/swagger.json
```
Full-stack QA (backend build/tests + Flutter analyze/offline tests, with `-Live` / `--live` adding two passes of the 25 live HTTP tests against a dedicated SQL Server database): run `Saleeb App\scripts\run_qa.ps1 -Live` (or `scripts/run_qa.sh --live`) from the workspace; see `Saleeb App/docs/QA_TEST_PLAN.md` for the coverage matrix and results.

Open `Saleeb.sln` in Visual Studio 2022 / Rider / VS Code.

## 3. Run locally (SQL Server `.` → database `OsretSaleeb`)

**Windows local setup**

From the backend directory, run `dotnet run --project src/Saleeb.Api --launch-profile sqlserver-local`. Configure the JWT signing key in API user secrets first. Open http://localhost:5299/swagger and check http://localhost:5299/health/ready. In SSMS connect to `(localdb)\MSSQLLocalDB` with Windows authentication and inspect `SaleebOsroty_Dev.dbo.__EFMigrationsHistory`. Restarting applies pending EF migrations. Each developer has their own data. Existing .db files stay untouched and are not imported. Remove any old file-based connection override from your launch command. Keep local demo accounts out of production.

**Visual Studio:** open `Saleeb.sln` and pick a launch profile, then press F5. The `http` and `production-local` profiles use the local default SQL Server instance (`Server=.`, Windows authentication) and database **`OsretSaleeb`**. For Windows LocalDB select `sqlserver-local`.

| Profile | Environment | Database | Use it for |
|---|---|---|---|
| `http` | Development | SQL Server `.` | everyday work: Swagger at `/swagger`, debug logging |
| `sqlserver-local` | Development | `(localdb)\MSSQLLocalDB` / `SaleebOsroty_Dev` | SQL Server Express LocalDB, Windows authentication, migrations and demo seed |
| `production-local` | Production | SQL Server `.` | the app's production flavor end-to-end: Swagger off, production JWT issuer, plain HTTP on localhost (`Https__Redirect=false`), CORS `http://localhost:8080` |

The launch profiles set development/demo passwords as environment variables (they win over user secrets): demo accounts `Demo12345`, admins (`01000000000`, `ADM-1001`) `Admin@123`, re-applied on every start (`Seed__ResetPasswords=true`; set it to `false` to keep passwords changed in the app). The JWT key comes from the `saleeb-api` user-secrets store (`production-local` sets `UseUserSecrets=true`); nothing is stored in the repository. It is already set up on this PC — see `../Saleeb App/env/README.md` section 1 for the one-time values on another PC.

**Terminal:**
```bash
cd src/Saleeb.Api
dotnet run --launch-profile http               # Development + SQL Server
dotnet run --launch-profile sqlserver-local    # Windows SQL Server Express LocalDB
dotnet run --launch-profile production-local   # Production environment on this PC
```
Without user secrets, set the values as environment variables instead: `Jwt__SigningKey` (32+ chars), `Seed__AdminPhone`, `Seed__AdminNationalId` (14 digits), `Seed__AdminPassword`, `Seed__DemoPassword`. Swagger UI (Development): **`http://localhost:5299/swagger`**. Health: `http://localhost:5299/health/live`, `/health/ready`. For a real phone start the API on all interfaces (`--urls http://0.0.0.0:5299`) and allow port 5299 in Windows Firewall.

**Local production preview without Visual Studio:** `.\scripts\run_local_production.ps1` runs the Release build in the Production environment against `.` → `OsretSaleeb` with the same demo synchronisation (`-DemoData:$false` to turn it off, `-DemoDataMode InsertMissing` to keep in-app edits, `-ServerInstance` / `-DatabaseName` / `-ConnectionString` for another SQL Server). It keeps its JWT key and uploads under `%LOCALAPPDATA%\Saleeb\local-production` and uses the passwords `Demo12345` (demo accounts) and `Admin@123` (bootstrap admin `01000000000` and demo admin `ADM-1001`), re-applied on every start (`-ResetPasswords:$false` keeps in-app changes; override with `-DemoPassword` / `-AdminPassword`).

**Demo data (seeding).** With `Seed__DemoData=true` and `Seed__DemoPassword` set, the seeder loads three families from the embedded `Seed/Data/*.json` files on **every start**, not only on an empty database: seed rows that are missing are inserted, and with `Seed__DemoDataMode=Sync` (default) seed rows that already exist are updated to the values in the files, so editing a seed file and restarting updates the tables. `InsertMissing` inserts new seed rows only and keeps rows edited in the app. Rows created in the app are never touched and nothing is deleted; a row deleted in the app stays deleted; a demo account keeps a password changed in the app. Every seed row has a stable id (its legacy id, or its natural key such as family + user for link rows), which is what makes the repeat runs safe. The whole sync is one transaction: on a conflict nothing is written, the error is logged and the API still starts. The seed covers everything the former Flutter mock data held (accounts, organisation, attendance, community posts and reels, chat, friendships, profile layouts, gamification incl. joined challenges, shop, wheel, hot campaigns, home layouts, tours, daily verses, notifications, onboarding). All five user types are seeded, including the demo administrator `ADM-1001` (phone `01000000500`); demo accounts sign in with their 14-digit National ID plus the configured demo password. National IDs are in `Seed/Data/users.json` (for example, `STU-0001` has National ID `32000000000001`). Phone numbers, email addresses, usernames, and account IDs are not accepted for login. No passwords live in the seed files. `Seed__AdminPhone`/`Seed__AdminPassword` additionally create the separate bootstrap administrator when it does not exist yet. Two demo staff accounts carry custom roles: `SVT-1003` (servant, `role-group-leader`) and `AST-1002` (assistant secretary, `role-content-editor`). See `src/Saleeb.Infrastructure/Persistence/DemoSeed.cs`.

## 4. Database & migrations (SQL Server)
Set `ConnectionStrings__Default` and `Database__Provider=SqlServer`, then either start the app with `Database__ApplyMigrationsOnStartup=true` (Development and `production-local` do this), or run `dotnet ef database update --project src/Saleeb.Infrastructure --startup-project src/Saleeb.Infrastructure`, or execute `database/Saleeb_idempotent.sql`. The model has **39 migrations (90 application tables, 173 indexes, 55 unique indexes)**; `ScriptureAndChurchManagement` added the 15 tables of the two merged modules, and the latest migration `20261223140000_AddPushOutboxAndWorkerLease` adds `PushOutboxMessages` and `WorkerLeases`. `dotnet ef migrations has-pending-model-changes` (Release) is clean. Details and new-migration steps: `docs/Deployment_Guide.md` §4. Hostinger: `docs/Hostinger_Deployment.md`.

## 5. Configuration (Development / Production)
Files: `appsettings.json` (defaults, empty secrets) → `appsettings.{Environment}.json` → **environment variables** (win). Select the environment with `ASPNETCORE_ENVIRONMENT=Development|Production`.

| | Development (this PC) | Production |
|---|---|---|
| connection string | `appsettings.Development.json`: `Server=.;Database=OsretSaleeb` (Windows auth) | `ConnectionStrings__Default` (env) |
| JWT | `Jwt:SigningKey` (user secrets `saleeb-api`), issuer `Saleeb` | `Jwt__SigningKey` (env), issuer `Saleeb` |
| CORS | `Cors:AllowedOrigins` in `appsettings.Development.json` | in `appsettings.Production.json` (replace `app.example.com`) |
| storage | `Storage:Path`, `Storage:PublicBaseUrl` | same keys |
| Swagger / demo data | on / on (synchronised every start) | off / off (`production-local` profile: off / on) |
| observability | Serilog console + rolling file; OpenTelemetry OTLP only when `Otel__Endpoint` is set | same keys |
| Scripture / Agpeya | `Scripture__*`, `Agpeya__Hours__*` (see `docs/SCRIPTURE.md`) | same keys |

**No secret is stored in the repository**; the example hosts (`*.example.com`) are placeholders you must replace. Full variable list: `docs/Deployment_Guide.md` §3. Hardening and operations keys include `RecoveryDelivery__*` (`none`/`webhook`/`smtp`, timeout/retries/cooldown), `PushOutbox__Enabled`/`PollSeconds`/`BatchSize`/`MaxAttempts`, `Legal__RequireConsent`/`Version` (consent is always required in Production), `ReverseProxy__KnownProxies`/`KnownNetworks`/`ForwardLimit`, `Storage__MaxFilesPerUser`/`MaxBytesPerUser`, and `Deployment__ReplicaCount` (must stay 1 in Production until shared cache, rate-limit and lock stores exist).

## 6. Publish & deploy
`dotnet publish src/Saleeb.Api -c Release -o publish` · Docker: `cp .env.example .env && docker compose up -d --build` · VPS guide with nginx/Caddy, HTTPS, systemd, backups: `docs/Deployment_Guide.md`.

## 7. Flutter API base URL
Pass it at build time: `--dart-define=API_BASE_URL=https://api.example.com/api/v1/` or use one of the app's `--dart-define-from-file=env/*.env` files. The Flutter app has **no mock mode**: `AppConfig` reads `API_BASE_URL` only and every repository in `Saleeb App/lib/app/injection_container.dart` calls this API (a few legacy `env/*.env` files still carry an ignored `USE_MOCK_DATA=false`). See `docs/Flutter_Integration_Guide.md`.

## 8. What is implemented (458 operations, 38 areas)

Everything listed below is live in this solution and documented in `docs/API_Documentation.md` (generated from `docs/swagger.json`: **360 paths, 458 operations, 38 areas**) with interactive docs at `/swagger` when enabled.

* **Core (Backend 1 contract, extended additively):** Auth (National ID + password login for every role, refresh/logout/register/change password, grades lookup, me, personal signed QR `GET auth/me/qr` (120 s) for every role, password recovery under `auth/password-reset/request|confirm` with `none`/`webhook`/`smtp` delivery, retries, cooldown and audit outcomes) · families, stages, groups, memberships, org tree · accounts (create with one-time temporary password, status, reset, history; breakdown fields — confession father/church, deacon, bio, guardian/parent phones — and admin-assigned `customRoleId`) · students · permission catalogue (**226 runtime keys** — `PermissionCatalog.All` keeps the tested 223-key baseline (220 Flutter keys + 3 merged `church_management.*`); `Extended` adds 3 account-import keys and `RuntimeAll` = 226 is enforced by the catalog, grants and workspace), per-user delegation, plus the server-backed permission workspace (family policies, audit, delegation templates) and custom staff roles (`permissions/workspace`, `permissions/workspace/reset`, `permissions/custom-roles`, `permissions/users/{id}/custom-role`) enforced together with role defaults · attendance (sessions, signed short-lived QR, manual marking, policy, summary) · gamification (competitions including multi-group and cross-family competitions under `api/v1/gamification/cross-family-competitions` + global leaderboard, challenges with extra metadata and enforced `servantMaxPoints`, submissions, points ledger, leaderboards, achievements, per-family config, audit, stats) · legacy engagement API (`api/v1/engagement`: achievements, offered challenges with join/complete, daily spin, offers, rewards, redemptions) backed by gamification, wheel and shop tables · shop (products, categories, offers, wallet ledger, idempotent atomic purchase, orders with refund/restock, currency distribution, stats) · community (posts/comments with author role, reel metadata — kind, duration, thumbnail — likes, reports/moderation including chat-message reports, blocks, publish grants, content policy, daily-verse workflow) · events & registrations · notifications & device tokens with a transactional durable push outbox · dynamic home (draft → publish → history → restore, student aggregate, resolve) · about · media upload with magic-byte/reference validation, metadata stripping/re-encoding and per-user quotas (`409 storage_quota_exceeded`) · legal documents and consent records (`/api/v1/legal/documents`, `/api/v1/legal/consents`) · in-app account deletion (`/api/v1/me/account-deletion`) · public compliance pages and deletion requests (`/privacy`, `/terms`, `/community-standards`, `/account-deletion`, `/legal/{key}`, `POST /api/v1/public/account-deletion-requests`) · branding · staff dashboard · chat · social profile, friends and `canChat`/rejected/cancelled relation states (follow, reactions, comments, shares) · lucky wheel · hot campaigns · seasons · onboarding & tours · password-reset requests.
* **Scripture (merged from Backend 2):** Bible catalog, current-edition reading home, chapter reading, search, bookmarks, read marks, chapter import, and the seven Agpeya hours/prayers. All under `/api/v1/bible` and `/api/v1/agpeya`; no scripture text is bundled — see [`docs/SCRIPTURE.md`](docs/SCRIPTURE.md).
* **Church Management (merged from Backend 2):** grades, classes, guardians, servants, student registry, parent links, permission-gated private information and time-bounded assignments (class servants, family, responsible servant, class enrollment) under `/api/v1/church-management` — see [`docs/CHURCH_MANAGEMENT.md`](docs/CHURCH_MANAGEMENT.md).

Security highlights: role + permission + scope checks on every endpoint; out-of-scope IDs return 404; JWT with credential-version check, refresh rotation with reuse detection, lockout, rate limits (429 + `Retry-After`; auth partition per IP, write partition per authenticated user subject) applied after authentication; forwarded headers accepted only from loopback plus explicitly configured `ReverseProxy` proxies/networks; PBKDF2 password hashing; parameterised queries only; whitelisted sorting; LIKE-wildcard escaping; media magic-byte + reference validation, EXIF/GPS stripping/re-encoding and per-user quotas; upload validation; account deletion clears PII, revokes tokens and soft-deletes relations; RFC 7807 errors without stack traces for exceptions, JWT 401/403, validation and 429; `X-Correlation-Id` on every response matching the error `traceId`; CORS allow-list; HSTS/HTTPS redirect; `/health/ready` verifies database + upload-storage writability; relational/media docs include legal headers (`nosniff`).

## 9. Key design decisions worth knowing before extending this

The layering, sealed types, XML-doc rationale, architecture tests and observability wiring follow the reference Clean Architecture template. Three template choices were intentionally **not** adopted because they would break the existing Flutter contract or the merged codebase's consistency: MediatR/AutoMapper/FluentValidation per-use-case handlers (Saleeb keeps one `I<Module>Service` per cohesive capability across all 458 operations), the `ApiResponse<T>` envelope (Saleeb returns the raw DTOs the app already parses), and a separate Persistence project + per-entity `IEntityTypeConfiguration` split (EF Core stays in `Saleeb.Infrastructure` with the existing migrations untouched).

1. **GUID v7 identifiers everywhere.** `BaseEntity.Id` defaults to `Guid.CreateVersion7()` so new rows append to the clustered index instead of splitting random pages. Backend 2's integer ids (and its per-church segment) were converted to GUIDs when Scripture and Church Management were merged.
2. **The Flutter HTTP contract is frozen.** Keep existing paths, status codes, raw response bodies, camelCase JSON and ISO-8601 UTC dates (`UtcDateTimeConverter`). Add fields compatibly; never wrap existing responses in a new envelope or rename a route.
3. **One error format: RFC 7807 + `code` + `errors` + `traceId`.** Services throw `ApiException` (`NotFound`, `Forbidden`, `Validation`, `Conflict`); `ProblemResponse` (used by `ExceptionMiddleware`, the JWT `OnChallenge`/`OnForbidden` events and the rate limiter's `OnRejected`) writes `application/problem+json`. `traceId` is the active OpenTelemetry trace id (falling back to ASP.NET Core's request id), the same value Serilog writes on each log line and the value returned in the `X-Correlation-Id` header on every response. JWT failures map to `unauthorized` (no token), `token_expired` (expired token) or `invalid_token`; policy denials to `forbidden`; rejections to `rate_limited` + `Retry-After`.
4. **Permissions are a catalogue plus scope.** `PermissionCatalog.All` is the tested 223-key baseline (the 220 Flutter keys are mirrored exactly; `church_management.*` defaults to admin-only `"10000"`); `Extended` adds 3 account-import keys and `RuntimeAll` (226 keys) is the enforced runtime set used by catalog lookup, permission grants and workspace. Every use case calls `IAccessService.RequirePermissionAsync` and filters by family/group/student scope; out-of-scope ids return **404, never 403**, so existence is not leaked.
5. **Services are the use-case boundary; there is no repository layer.** An `I<Module>Service` in `Application/Features` receives `IAppDbContext` and `IAccessService`, returns DTOs or `ApiResult` and never touches `HttpContext`. Controllers are thin sealed HTTP adapters.
6. **Soft delete via EF Core global query filters.** Every `BaseEntity` is filtered by `!IsDeleted`; delete means setting `IsDeleted = true` (never `Remove`). Natural keys use filtered unique indexes (`[IsDeleted] = 0`) so a value is reusable after deletion; delete guards return 409 while dependents still exist.
7. **UTC everywhere, audit where it matters.** `AppDbContext.Stamp()` centrally stamps audit columns from `ICurrentUser` when the caller is authenticated: `CreatedBy` on insert and `UpdatedAt`/`UpdatedBy` on update. Explicit service-assigned values win, and anonymous/background saves (seeding, workers) are left untouched instead of failing on a missing user. Sensitive operations (account admin, permission changes, Church Management writes) append explicit `AuditLog` rows in the same transaction.
8. **Merged Backend 2 modules keep their own contracts.** `/api/v1/bible` (11 ops), `/api/v1/agpeya` (2 ops) and `/api/v1/church-management` (35 ops) are separate route areas. Assignment periods are half-open `[FromDate, ToDate)` with overlap checks in the service and filtered indexes in the database.
9. **Architecture rules are executable tests.** `tests/Saleeb.ArchitectureTests` (NetArchTest) fails the build if Domain gains a project/framework dependency, Application references Infrastructure/Api/AspNetCore, controllers appear outside `Saleeb.Api`, or controllers/services stop being sealed. Run it on every change.
10. **Observability is opt-in.** Serilog writes console + rolling file logs; OpenTelemetry traces/metrics export over OTLP only when `Otel:Endpoint` is configured, so Development and testing need no collector. `Otel:ServiceName` defaults to `saleeb-api`. Serilog request logging skips `/health` and `/media`; every response echoes `X-Correlation-Id` (same value as error `traceId`), and CORS exposes `X-Total-Count`, `X-Correlation-Id` and `Retry-After`. `/health/ready` runs the database check and a storage-writability probe; a broken storage path degrades readiness (503) instead of crashing startup.
11. **Generated docs are checked in.** After an API change, regenerate `docs/swagger.json` from the running Testing API and run `node tools/generate-api-docs.mjs` to rebuild `docs/API_Documentation.md`; `node tools/generate-api-docs.mjs --check` (run in CI) fails on drift. Swashbuckle is pinned to 6.x until that tooling is migrated to OpenApi 2.x.

## 10. Extending with a new module

1. **Entities** in `src/Saleeb.Domain/` (derive `BaseEntity`, add XML docs; no framework dependencies — Domain has zero package references).
2. **EF mapping** in `AppDbContext.OnModelCreating` (max lengths, relationships, filtered unique indexes, CHECK constraints). Add `DbSet<T>` properties to `AppDbContext` and `IAppDbContext`. Then generate a migration:
   `dotnet ef migrations add <Name> --project src/Saleeb.Infrastructure --startup-project src/Saleeb.Infrastructure --output-dir Persistence/Migrations`; verify `has-pending-model-changes` is clean, regenerate `database/Saleeb_idempotent.sql`, and test against SQL Server before deploying (see `docs/Deployment_Guide.md` §4).
3. **Permissions** (if the module needs new ones): append entries to `PermissionCatalog.Extended` (leaving the tested 223-key `All` baseline untouched; runtime code resolves against `RuntimeAll`); never rename or remove a key.
4. **Contracts + use cases** in `src/Saleeb.Application/Features/<Module>/`: `sealed record` DTOs/inputs, an `I<Module>Service` interface, and a `sealed class <Module>Service : ServiceBase` using `IAppDbContext` + `IAccessService`. Register the service in `FeatureServices.AddFeatureServices()`.
5. **Controller** in `src/Saleeb.Api/Features/`: a `sealed` `ControllerBase` with `[ApiController, Route("api/v1/..."), Authorize, Produces("application/json")]`, XML docs on actions for Swagger, delegating to the service and mapping `ApiResult` through `.ToActionResult()`.
6. **Tests**: pure rules/options in `tests/Saleeb.UnitTests`; real-pipeline end-to-end tests in `tests/Saleeb.IntegrationTests` (SQL Server) covering permissions/scope, validation, uniqueness, delete guards and soft-delete reuse. The architecture tests will automatically include the new types.
7. **Docs**: update the module document + `README.md` + `docs/Architecture_and_Audit.md`; regenerate `docs/swagger.json` and `docs/API_Documentation.md`.
8. Run `dotnet test Saleeb.sln -c Release` (unit + integration + architecture) and `node tools/generate-api-docs.mjs --check` before committing; CI runs the same checks plus the SQL Server integration job.

## 11. Not included / external
* No Bible or Agpeya text is bundled; the endpoints return empty/`hasText:false`/`404` until data is imported or configured (`docs/SCRIPTURE.md`).
* FCM push delivery is implemented through a durable outbox (`PushOutboxMessages` written with the inbox notification) and `PushOutboxWorker` (row claims, exponential backoff, dead-letter after `PushOutbox:MaxAttempts`, metrics, localized `TitleEn`/`BodyEn` data). It requires a Firebase project/app configuration and secret-managed sender credentials; without them pushes are a safe logged no-op. SMS/email delivery for recovery is configurable via `RecoveryDelivery` (`none`/`webhook`/`smtp`); temporary passwords are shown once to the admin.
* Media is stored on local disk (`Storage:Path`) and served from `/media`; per-user quotas are enforced (`Storage:MaxFilesPerUser=500`, `MaxBytesPerUser=512 MB`, `409 storage_quota_exceeded`), and image uploads are sanitized (embedded metadata stripped; no re-encode). Mount a persistent volume and back it up or move to object storage/CDN.
* Flutter: `saleeb_app` is wired to this API with **no mock layer** (`API_BASE_URL` only; old `USE_MOCK_DATA` keys in its env files are ignored). Operations with no server counterpart return `ApiUnsupportedFailure` and are listed in `Saleeb App/docs/API_INTEGRATION_STATUS.md`; the app's Bible/Agpeya readers use bundled/imported asset packs rather than the `/api/v1/bible` + `/api/v1/agpeya` endpoints. National ID login, per-user personal QR (`GET auth/me/qr`), legal documents/consents, in-app account deletion and media uploads (`POST media`) are wired in the Flutter repositories. See `docs/Flutter_Integration_Guide.md`.

## 12. Honest limits of this build
* Database tests need SQL Server. On Windows the default is SQL Server Express LocalDB. For another instance set `saleeb_TEST_SQLSERVER` to a dedicated test server connection string without a database name or attached file. The login needs permission to create test databases. Each fixture owns a random `saleebTest_*` catalog and removes it on disposal. Live QA scripts leave a separate `SaleebQA_*` database for inspection. Previous integration test results predate this change. Run `dotnet test Saleeb.sln` against a test instance before deploying.
* Password-recovery codes are returned in the API response only in demo/development/testing mode (`123456`); other environments return `code: null` and deliver via the configured `RecoveryDelivery` provider (`webhook`/`smtp`, with timeout, retries, per-account cooldown and audit outcomes) or record `not_configured`/failure without exposing the code.
* Horizontal multi-replica production deployment is intentionally fail-closed (`Deployment:ReplicaCount` must be 1): push outbox claims and birthday/football/hot-campaign worker leases are database-backed, but auth-state cache, rate limiters and wheel locks remain process-local until shared stores (Redis etc.) and object storage are provisioned.
* Server password rule (≥ 8, letters + digits) matches the Flutter policy (`AppConfig.minPasswordLength = 8`, `Validators.passwordIssue`).
* Role defaults for modules whose permission matrix was not explicit in the Flutter code were derived from the catalogue and should be reviewed by the product owner. The merged `church_management.*` keys default to admin-only (`10000`) and can be delegated; the 3 `Extended` account-import keys are additive to the 223-key baseline and enforced through `RuntimeAll` (226 runtime keys).
* Legal documents and consent versioning (`2026-12-23`) are implemented in code; legal/privacy approval and store compliance review remain external launch gates.
* Scripture and Church Management follow Backend 2's contracts and status codes (e.g. `200 {id}` for new assignments, `201` on some read endpoints, `POST` for some list endpoints); see the module docs for the exact table.
