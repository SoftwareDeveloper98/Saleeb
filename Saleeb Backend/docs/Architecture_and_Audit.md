# Architecture & Audit — Saleeb backend (.NET 10)

## 1. Solution structure (one deployable monolith)

This repository is the merge of **Saleeb Backend 1** (the API contract the Flutter app targets) and the unique modules of **Saleeb Backend 2** (Scripture and Church Management). It is a single monolith — one API process, one database, one permission model — not two services. Backend 2's ASP.NET Identity auth, integer-id church hierarchy, duplicate engagement/shop/wheel/gamification endpoints, MediatR pipeline and Aspire AppHost were deliberately not ported.

```
Saleeb.sln
src/Saleeb.Domain          entities, PermissionCatalog (223 keys: 220 Flutter keys + 3 church_management.* keys),
                           pure rules (AttendanceRules, OrderRules, ScheduleRules)            – no packages
src/Saleeb.Application     abstractions (IAppDbContext, ICurrentUser, IFileStorage, ITokenService…), cross-cutting services
                           (Points, Notifier, Access scoping, Branding, AuthStateCache), paging/query helpers, options, and
                           Features/: use-case services + DTOs per module (Accounts, Attendance, Auth, Community, Content/DailyVerse,
                           Events, Notifications, Home, About, Dashboard, Permissions, Students, Media, Branding, Chat, SocialProfile,
                           Interaction, Wheel, HotCampaign, Seasons, Onboarding, Tour, PasswordReset;
                           Shop → Catalog/Wallet/Orders; Gamification → Catalog/Competitions/Challenges/Submissions/Points;
                           Org → Families/Structure/Membership/Admin;
                           merged from Backend 2: Scripture/ and ChurchManagement/)
src/Saleeb.Domain          …plus OrderRules (order state machine) and ScheduleRules (competition/challenge status) with unit tests
src/Saleeb.Infrastructure  EF Core (SqlServer/Sqlite) + 25 migrations, Seeder, JWT/password/QR services, local file storage,
                           options binding (Jwt, Storage, Scripture, Agpeya)
src/Saleeb.Api             ASP.NET Core host: 34 source files / 25 thin sealed controllers (Features/), Extensions/ObservabilityExtensions.cs
                           (Serilog + OpenTelemetry), middleware + ProblemResponse, StorageWritableHealthCheck, Program.cs
tests/Saleeb.ArchitectureTests (11)  NetArchTest rules: dependency direction, Domain framework-free, controllers only in Api,
                             controllers/services sealed, interfaces prefixed I
tests/Saleeb.UnitTests (84)  tests/Saleeb.IntegrationTests (132, in-process API; SQLite by default, **or real SQL Server** with
                             `saleeb_TEST_SQLSERVER="Server=…;User Id=sa;Password=…;TrustServerCertificate=True"`)
```

Dependencies point inward: Api → Infrastructure → Application → Domain, enforced mechanically by `tests/Saleeb.ArchitectureTests` (clean-architecture conventions: layered projects, sealed types, XML-doc rationale, executable architecture rules, Serilog + OpenTelemetry). Controllers are thin HTTP adapters (attributes, binding, status mapping via `ApiResult.ToActionResult()` or explicit status codes for the merged modules); every use case lives in an `I<Module>Service` in Application/Features and talks to `IAppDbContext`, never to EF's concrete context. Services return DTOs / `ApiResult` (Created, NoContent, `Ok(new CreatedDto(id))`) and throw `ApiException`; they do not know about HTTP. The template's MediatR/AutoMapper/FluentValidation per-use-case handlers, `ApiResponse<T>` envelope and separate Persistence project were intentionally not adopted because they would break the Flutter contract or rewrite 428 working operations; Application is also allowed to reference EF Core (through `IAppDbContext`) but never ASP.NET Core.

**Design patterns / SOLID in practice**
* **Single responsibility / interface segregation:** one service interface per cohesive capability (`IChurchClassService`, `IStudentRegistryService`, `IBibleService`, `IAgpeyaService`, and the per-area Backend 1 services); controllers only translate HTTP.
* **Open/closed via composition:** `FeatureServices.AddFeatureServices()` registers each module; `AddInfrastructure(cfg)` binds feature options (`Configure<ScriptureOptions>`, `Configure<AgpeyaOptions>`). New modules are added beside existing ones without modifying them.
* **Dependency inversion:** Application depends on `IAppDbContext`, `IAccessService`, `IClock` and options abstractions; Infrastructure supplies EF Core and security implementations. Domain has no package references.
* **Template method / shared base:** Backend 1 services derive from `ServiceBase`; the merged Church Management services share validation, overlap, end-date and save/conflict helpers in `ChurchManagementService`.
* **Strategy/adapter & converters:** `ReadChaptersConverter` preserves Backend 2's exact book-code casing despite the global camelCase dictionary policy; `IAgpeyaService` is a pure configuration-backed catalog; `IPushSender` is a pluggable delivery adapter.
* **Consistent data conventions:** `BaseEntity` gives GUID v7 ids, audit columns and soft delete with global query filters; filtered unique indexes (`[IsDeleted] = 0`) allow safe soft-delete + name reuse; CHECK constraints back stop date/relationship invariants; `AppDbContext.Stamp()` fills `CreatedBy` on insert and `UpdatedAt`/`UpdatedBy` on update from the authenticated `ICurrentUser` (explicit service-assigned values win; anonymous/background saves are untouched); `ApiException`, JWT failures and rate-limit rejections all map through `ProblemResponse` to RFC 7807 with `code`, `errors`, `traceId` (the active OpenTelemetry trace id, falling back to ASP.NET Core's request id) plus a matching `X-Correlation-Id` header.
* **Self-enforcing architecture:** `tests/Saleeb.ArchitectureTests` (NetArchTest) verifies the compiled assemblies on every test run — Domain has no project/framework dependency and zero NuGet packages, Application never references Infrastructure/Api/ASP.NET Core, Infrastructure never references Api, controllers exist only in `Saleeb.Api/Features` and are `sealed`, concrete `*Service` classes are `sealed`, and interfaces start with `I`.
* **Date-range semantics shared across modules:** half-open `[FromDate, ToDate)` assignment periods with overlap checks in the service and unique filtered indexes as the database-level backstop (`[ToDate] IS NULL` = open).

## 2. Platform & packages
Target framework `net10.0` (built here with .NET SDK 11.0.101; the earlier release line was SDK 10.0.116 / ASP.NET Core 10.0.16). Microsoft.* packages pinned to **10.0.16** (EF Core SqlServer/Sqlite/Design, JwtBearer, Identity.Core, HealthChecks.EFCore, Bcl.Cryptography). Serilog.AspNetCore 10.0.0 + Serilog.Enrichers.Environment 3.0.1 + Serilog.Enrichers.Span 3.1.0, OpenTelemetry 1.10.0/1.17.0 (Extensions.Hosting, Instrumentation.AspNetCore/Http, Instrumentation.Runtime 1.17.0, Instrumentation.SqlClient 1.15.0, Exporter.OpenTelemetryProtocol 1.17.0), System.IdentityModel.Tokens.Jwt 8.25.0, Swashbuckle 6.9.0 (kept on 6.x to avoid an OpenApi 2.x rewrite). Test-only: xunit 2.4.2, NetArchTest.Rules 1.3.2. Build has **0 errors / 0 warnings**.

## 3. Database
* Provider: SQL Server (Production/Testing), SQLite only for automated tests. **85 tables, 151 indexes** (49 unique), soft-delete query filters, CHECK constraints. Unique **filtered** indexes cover Phone/Email/Username, attendance pair, the merged modules' natural keys (e.g. grade name, `(FamilyId, GradeId, Name)` class name, student code, linked student/servant user, one open assignment per pair, one Father/Mother link per student) and the legacy engagement rows (one challenge progress per student/challenge, one daily spin per student/Cairo day).
* **Migrations (25 total):** `InitialCreate` plus incremental migrations; `20261217230051_ScriptureAndChurchManagement` added the 15 tables of the merged modules (4 Scripture, 11 Church Management) with their filtered unique indexes and CHECK constraints, followed by `WidenContentAuditFromTo`, `ReelMetadata` (`Posts.DurationSeconds`/`ThumbnailUrl`), `LegacyEngagement` (`LegacyChallengeProgresses`, `LegacySpins`) and `20261221120000_ContentShareContentLookup` (share count lookup index). The latest migration has not yet been validated with `dotnet ef migrations has-pending-model-changes` in this environment.
* Entity ids default to `Guid.CreateVersion7()` (time-ordered) → far less clustered-index fragmentation.
* `database/Saleeb_idempotent.sql` – idempotent SQL Server script covering all 25 migrations; safe to run on a new **or** already-migrated database (when using `sqlcmd` pass `-I`). `docker compose` runs it through the `migrate` service as `sa`; the API itself connects with the least-privilege login `saleeb_app`.
* Production never auto-migrates (`ApplyMigrationsOnStartup=false`); apply the script / `dotnet ef database update` after a backup.

## 4. Security & performance
| Area | Design |
|---|---|
| Config | No secrets in repo; `Jwt__SigningKey` ≥ 32 chars enforced at startup; bootstrap admin seeded only from `Seed__*` env; demo accounts (all five roles incl. demo admin `ADM-1001`) only when `Seed__DemoData=true` in Development/Testing or local preview `-DemoData` |
| Hosting | Linux-friendly (ICU present; no `InvariantGlobalization`); Docker image runs as non-root `saleeb`, Kestrel bound to `127.0.0.1` behind the proxy |
| Headers | `SecurityHeadersMiddleware`: nosniff, X-Frame-Options DENY, Referrer-Policy, CSP `default-src 'none'` (not on `/swagger`); `CorrelationIdMiddleware` adds `X-Correlation-Id` to every response (same value as error `traceId`); CORS exposes `X-Total-Count`, `X-Correlation-Id`, `Retry-After` |
| Swagger | off by default (on in Development/Testing only, or `Swagger__Enabled=true`); title "Saleeb API" |
| JWT validation | `IAuthStateCache` keeps (credentialVersion, status) per user for 30 s; invalidated immediately on password change, admin reset and (de)activation. Challenge/forbidden events write the common problem body (`unauthorized` / `token_expired` / `invalid_token` with `WWW-Authenticate`; `forbidden` on policy failure) |
| Rate limiting | fixed-window policies (`auth`, `write`); rejections are `429` problem+json with `code: rate_limited` and `Retry-After` seconds |
| Branding | logic in `IBrandingService` with 5-min `IMemoryCache`, invalidated on write; public GET sends `Cache-Control: max-age=60`; writes admin-only |
| Shop stock | `ShopProduct.RowVersion` (SQL Server `rowversion`, additive migration): conflicting product edits return **409 `concurrency_conflict`** if the row changed since read. Purchases are atomic conditional updates inside a serializable transaction |
| DB login | compose creates `saleeb_app` (db_datareader + db_datawriter only); `migrate` applies schema changes as `sa`; the API runs with `Database__ApplyMigrationsOnStartup=false` |
| SQL | retry-on-failure (3) + 30 s command timeout |
| Scripture | all Bible/Agpeya endpoints require authentication; reading endpoints only accept the caller's own user id; import is restricted to `Scripture:ImporterUserId` or admins; no text bundled |
| Church Management | three new keys `church_management.view`, `.manage`, `.view_private` (admin-only defaults `10000`, delegatable, `global` scope); `view_private` is flagged sensitive/requires-approval so only the Admin can grant it; private information lives in a separate table and is never returned by registry reads; writes append audit rows |
| Observability | `ObservabilityExtensions.AddObservability()`: Serilog console (template with `TraceId`) + rolling file `logs/saleeb-.log` (14 days, from `Serilog:WriteTo`); request logging skips `/health` and `/media`; OpenTelemetry traces (ASP.NET Core, HttpClient, SqlClient; `/health` filtered out) and metrics (ASP.NET Core, HttpClient, runtime). OTLP export activates only when `Otel:Endpoint` is non-empty, so Development/Testing need no collector |
| Health | `/health/live` is a pure liveness probe; `/health/ready` checks the database **and** upload-storage writability (`StorageWritableHealthCheck` writes/deletes a probe file). A bad storage path (e.g. a file, denied permissions) no longer crashes startup: `/media` is disabled, the error is logged and readiness returns 503 |

Already in place and kept: JWT + refresh rotation/reuse detection, credential-version revocation, PBKDF2 hashing, RBAC + permission + scope checks (out-of-scope → 404), rate limiting, magic-byte upload validation, RFC 7807 errors (including JWT 401/403 and 429), correlation ids, CORS allow-list, HSTS, parameterised queries, pagination, centralized audit stamping.

## 5. API surface
**428 operations across 36 areas** in `docs/swagger.json` and `docs/API_Documentation.md` (regenerate both after API changes: start the API in Testing/SQLite and copy `/swagger/v1/swagger.json` to `docs/swagger.json`, then run `node tools/generate-api-docs.mjs`).

| Area | Ops | Area | Ops | Area | Ops |
|---|---|---|---|---|---|
| About | 3 | Accounts | 11 | Agpeya | 2 |
| Attendance | 12 | Auth | 9 | Bible | 11 |
| Branding | 4 | Chat | 8 | ChurchManagement | 35 |
| Community | 20 | CommunityBlocks | 2 | CommunityComments | 2 |
| ContentPolicy | 3 | DailyVerse | 17 | Dashboard | 1 |
| Engagement | 10 | Events | 16 | Gamification | 36 |
| GamificationGlobal | 9 | Home | 15 | HomeResolve | 2 |
| HotCampaign | 10 | Interaction | 25 | Media | 3 |
| Notifications | 7 | Onboarding | 6 | Org | 27 |
| PasswordReset | 12 | Permissions | 10 | Profile | 8 |
| Seasons | 8 | Shop | 33 | Social | 8 |
| Students | 2 | Tour | 20 | Wheel | 21 |
| **Total** | **428** | | | | |

**No existing Backend 1 endpoint contract was changed** (extensions are additive: new trailing fields, optional query filters and new routes). Additive surface includes:
* `/api/v1/bible/*` (11) and `/api/v1/agpeya/*` (2) — Backend 2 route shapes with GUID user ids; see `docs/SCRIPTURE.md`.
* `/api/v1/church-management/*` (35) — Backend 2 Church Management with the per-church segment removed and GUID ids; see `docs/CHURCH_MANAGEMENT.md`.
* Branding endpoints: `GET /api/v1/branding` (public), `PUT /api/v1/branding`, `PUT /api/v1/branding/logo`, `DELETE /api/v1/branding` (admin).
* Permission workspace and custom staff roles (`/api/v1/permissions/workspace`, `/workspace/reset`, `/custom-roles`, `/users/{id}/custom-role`), recovery-code password reset (`/api/v1/auth/password-reset/request|confirm`), per-family gamification config and enforced `servantMaxPoints`, multi-group/cross-family competitions with a global leaderboard (`/api/v1/gamification/...`), the legacy engagement API (`/api/v1/engagement/...`), community reel metadata and `authorRole`, social `canChat`/rejected/cancelled relation states, and account breakdown fields plus `customRoleId`.

## 6. Flutter app status (read-only, nothing changed)
* **No mock layer.** `lib/app/injection_container.dart` registers a `Remote*Repository` for every feature; `AppConfig` reads only `--dart-define=API_BASE_URL` (the `USE_MOCK_DATA=false` entries left in `Saleeb App/env/*.env` are ignored).
* `DioClient` + `ApiRefreshHandler` implement bearer auth, single-flight 401→`auth/refresh`→retry and store **both** rotated tokens.
* `ApiError` parses `status`, `code`, `title`/`detail` and `errors`; `apiFailure` maps 400/422 → `ValidationFailure`, 401/403 → `UnauthorizedFailure`, 404 → `NotFoundFailure`, 409 → `ValidationFailure(message)`; feature repositories map business codes (e.g. auth maps 423 `locked` → locked failure, 429 → `TooManyAttemptsFailure`, refresh-token refusal → session expired).
* A few operations with no server endpoint deliberately return `ApiUnsupportedFailure` (never faked data), listed in `Saleeb App/docs/API_INTEGRATION_STATUS.md`. Bible and Agpeya readers use bundled/imported asset packs (`AssetBibleRepository`, `AssetAgpeyaRepository`), while onboarding falls back to shipped pages only when nothing is published or the server is unreachable.
* Client-side password policy mirrors the server (`AppConfig.minPasswordLength = 8` and `Validators.passwordIssue` require ≥ 8 characters with a letter and a digit, Unicode-aware, so Arabic passwords work); new-password fields also show a strength indicator (`PasswordStrengthMeter`).

## 7. Verification
`dotnet build Saleeb.sln -c Release`: **0 errors / 0 warnings** · `dotnet test Saleeb.sln -c Release`: **227/227 tests pass — 11/11 architecture + 84/84 unit + 132/132 integration** (SQLite in-process real API), including `ScriptureTests` (2), `ChurchManagementTests` (2), the parity suites (`PermissionWorkspaceTests`, `AccountBreakdownTests`, `RecoveryCodeTests`, `GamificationNewRulesTests`, `CommunityNewFieldsTests`, `SocialProfileRelationTests`, `LegacyEngagementTests`) and `DemoSeedTests` (boots the seeded demo set with `Seed__DemoData=true` and exercises the new APIs), plus the ops-hardening suites (`OpsHardeningTests` in unit + integration: audit stamping, storage health check, JWT error mapping, `X-Correlation-Id` on success/error/validation responses, 401 `unauthorized`/`invalid_token`/`token_expired`, 403 `forbidden`, 429 `rate_limited` + `Retry-After`, `/health/ready` 503 when storage is unusable, API-created rows stamped with `CreatedBy`/`UpdatedBy`) · navigation properties/API routes unchanged by the template alignment (controllers only gained `sealed`) · EF migrations from `ScriptureAndChurchManagement` through `LegacyEngagement` are included in the rebuilt idempotent SQL script (24 migrations, 85 tables, 150 indexes) · `docs/swagger.json` regenerated from the running API (428 operations across 36 areas) and `docs/API_Documentation.md` regenerated from it; `node tools/generate-api-docs.mjs --check` passes · permission catalogue: 223 entries with unique keys (`PermissionCatalogTests`) · `.editorconfig` + `.github/workflows/ci.yml` added (Release build/test, docs drift check, optional SQL Server 2022 integration job via `saleeb_TEST_SQLSERVER`). SQL Server schema verification ran against LocalDB (2025): `dotnet ef database update`, the plain migrations script and `database/Saleeb_idempotent.sql` (fresh + repeated run) all applied the 24 migrations / 85 application tables with no errors (data back-fills that reference a column added in the same migration are wrapped in `EXEC(N'...')` so batch-bound scripts compile). **Not run here:** the integration test suite against a standalone SQL Server 2022/Testing instance, building the Docker image, or executing the GitHub Actions workflow — verify on the Testing server / first CI run.

## 8. Remaining issues (honest list)
1. Services still call EF directly through `IAppDbContext` (no repository layer) and some entity rules remain inside use cases (only attendance, order and schedule rules live in Domain). Next candidates: points/leaderboard rules.
2. `Dockerfile` itself was not built inside this environment; verify `docker compose up -d --build` on the VPS.
3. `Role`/`Status` are strings (CHECK constraint only on Role).
4. FCM sender/client integration exists, but delivery is not live until Firebase client apps, APNs credentials, and backend service credentials are configured and verified; SMS/email remain unconfigured. Push delivery is best-effort without a durable retry outbox. Media uses local disk (back it up or move to object storage).
5. The JWT state cache is per-instance (30 s TTL); with several API instances a deactivation can take up to 30 s to reach the others.
6. The merged Church Management endpoints follow Backend 2's slightly different response conventions (e.g. `200 { "id": … }` when creating an assignment, `204` on updates) while the rest of the API mostly returns `201` with a `Location` header; this is intentional contract preservation.
7. Scripture and Agpeya content must be imported/configured by the operator; empty by design.
8. Domain entities are still plain `BaseEntity` subclasses with public setters (not rich aggregates with private setters/factories as in the reference template); converting 80+ entities would require rewriting services and is intentionally out of scope. Template conventions adopted incrementally: sealed types, XML-doc rationale, architecture tests, observability wiring, csproj rationale comments.
9. OpenTelemetry OTLP export was verified to start with no collector (Development/Testing); exporting to a real collector (Jaeger/Tempo/Grafana Alloy) has not been exercised here.
10. The GitHub Actions workflow (`.github/workflows/ci.yml`) was added but not executed here (the workspace is not a git repository); the SQL Server service job in particular is unverified until the first CI run. The SQL Server integration suite still requires `saleeb_TEST_SQLSERVER` to point at a server where the login may create databases.
11. Model-state validation responses keep the common error body (`code: validation`, `errors`, `traceId`) but controllers annotated `[Produces("application/json")]` return them with `Content-Type: application/json` rather than `application/problem+json` (existing behaviour, preserved to avoid changing the Flutter contract). Exception/JWT/429 responses are `application/problem+json`.
12. The permission workspace/custom roles (`AppSetting` JSON) and per-family gamification config (`ContentSetting` JSON) are stored as JSON documents to stay additive without schema churn. Writes are guarded server-side and audited, but the documents are not normalized for ad-hoc SQL reporting and concurrent admin edits follow last-write-wins within the request transaction.
13. Password-recovery codes are only echoed in the API response in demo/development/testing mode (`code: "123456"`); production returns `code: null` until an SMS/email provider is registered. Codes are stored salted/hashed with a 10-minute TTL and five-attempt cap.
