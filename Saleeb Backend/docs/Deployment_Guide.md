# Deployment Guide (Production, VPS)

Two supported paths: **A. Docker Compose** (recommended) and **B. systemd + nginx** without Docker. Both need a Linux VPS (Ubuntu 22.04/24.04, ≥ 2 GB RAM) and a domain pointing at it (e.g. `api.example.com`).

> Nothing in this repository contains a real secret. Every value you must supply is listed in section 3.

## 1. Environments

There are two environments; the former `Testing` environment was removed.

| | Development (this PC) | Production |
|---|---|---|
| `ASPNETCORE_ENVIRONMENT` | `Development` | `Production` |
| Config file | `appsettings.Development.json` | `appsettings.Production.json` |
| Database | SQL Server `.` → `OsretSaleeb` | SQL Server (own database; locally the `production-local` launch profile also uses `.` → `OsretSaleeb`) |
| Migrations | applied on startup | applied by you (`dotnet ef database update` / SQL script) — startup migration is off by default (on in `production-local`) |
| Demo data | yes, synchronised on every start (`Seed__DemoData`, `Seed__DemoDataMode=Sync`) | off by default (on in `production-local`); a public deployment should keep it off |
| Swagger | on | **off** (`Swagger__Enabled=true` to expose) |
| CORS | localhost origins | your production web origin only |
| Log level | Debug | Information |

Use **separate** databases, JWT signing keys, admin credentials and storage folders for your PC and the server.

## 2. Option A — Docker Compose

```bash
# on the VPS
sudo apt update && sudo apt install -y docker.io docker-compose-v2 git
unzip Saleeb_Backend.zip && cd Saleeb_Backend
cp .env.example .env && nano .env            # fill every CHANGE_ME
docker compose up -d --build                 # db -> db-init (restricted login saleeb_app) -> migrate (as sa, idempotent) -> api (as saleeb_app; 127.0.0.1:8080)
docker compose logs -f api                   # wait for "Now listening"
curl -s localhost:8080/health/ready          # -> Healthy
```

HTTPS: either use the bundled proxy profile (`docker compose --profile proxy up -d` after putting `fullchain.pem`/`privkey.pem` in `deploy/certs`) or install host nginx/Caddy (`deploy/nginx.conf`, `deploy/Caddyfile`). Let's Encrypt with nginx: `sudo apt install certbot python3-certbot-nginx && sudo certbot --nginx -d api.example.com`.

Update: `git pull`/unzip the new version → `docker compose up -d --build`. Back up first (section 7).

## 3. Everything you must supply (environment variables)

ASP.NET maps `Section__Key` to `Section:Key`. Arrays use an index (`Cors__AllowedOrigins__0`).

| Variable | Required | Meaning |
|---|---|---|
| `ConnectionStrings__Default` | **yes** | SQL Server connection string, e.g. `Server=HOST;Database=Saleeb;User Id=saleeb_app;Password=…;TrustServerCertificate=True` (use a least-privilege SQL login, not `sa`, in production) |
| `Database__Provider` | no (`SqlServer`) | `SqlServer` only |
| `Database__ApplyMigrationsOnStartup` | no | `true` in Development; `false` in Production (apply migrations yourself) |
| `Jwt__SigningKey` | **yes** | ≥ 32 random chars (`openssl rand -base64 48`). The app refuses to start without it. Rotating it logs everyone out |
| `Jwt__Issuer`, `Jwt__Audience` | no | differ per environment |
| `Jwt__AccessMinutes`, `Jwt__RefreshDays` | no | 15 / 30 |
| `Qr__Secret` | no | separate secret for attendance QR codes (defaults to a value derived from the JWT key) |
| `Cors__AllowedOrigins__N` | for web | exact origins of the Flutter Web/PWA build, no trailing slash |
| `Storage__Path` | no | folder for uploads (mount a persistent volume) |
| `Storage__PublicBaseUrl` | **yes in Production** | public base URL used in returned media links (`https://api.example.com`); startup validation fails without it |
| `Storage__MaxImageBytes`, `Storage__MaxVideoBytes` | no | 5 MB / 50 MB |
| `Storage__MaxFilesPerUser`, `Storage__MaxBytesPerUser` | no | per-user upload quota: 500 files / 512 MB (`Catalog` returns 409 `storage_quota_exceeded`) |
| `Seed__AdminPhone`, `Seed__AdminNationalId`, `Seed__AdminPassword`, `Seed__AdminName` | first run | creates the first admin if no admin exists; the National ID must be unique and exactly 14 digits. Login uses National ID + password only; phone is contact data. Change the password after first login and remove the variables afterwards if you like |
| `Seed__DemoData`, `Seed__DemoPassword`, `Seed__DemoDataMode` | no | demo families/users. Runs on every start: missing seed rows are inserted; `Sync` (default) also resets existing seed rows to the seed files, `InsertMissing` leaves them as edited. Passwords changed in the app are kept. Keep it off on a public server |
| `RateLimit__AuthPerMinute`, `RateLimit__WritePerMinute` | no | 20 / 120 (`auth` per client IP, `write` per authenticated user subject; applied after authentication) |
| `ReverseProxy__KnownProxies__N`, `ReverseProxy__KnownNetworks__N`, `ReverseProxy__ForwardLimit` | behind a proxy | forwarded headers are accepted only from loopback plus these proxies/networks (`ForwardLimit` 1..5); configure when nginx/LB is not on loopback |
| `RecoveryDelivery__Provider` | no (`none`) | password-recovery delivery: `none`, `webhook` or `smtp`; plus `WebhookUrl`/`WebhookToken`, `SmtpHost`/`SmtpPort`/`SmtpUseSsl`/`SmtpUsername`/`SmtpPassword`, `FromAddress`/`FromName`, `TimeoutSeconds` (5), `MaxAttempts` (3), `CooldownSeconds` (60). Demo/development/testing still returns `123456`; other environments return `code: null` |
| `PushOutbox__Enabled`, `PollSeconds`, `BatchSize`, `MaxAttempts` | no | durable push outbox poller (defaults `true`/5/200/5; disabled in Development `appsettings.Development.json`, enable in Production). Missing Firebase config marks rows sent as a logged no-op |
| `Legal__RequireConsent`, `Legal__Version` | no | consent requirement default false in Dev/Testing and **forced true in Production**; version default `2026-12-23` |
| `Deployment__ReplicaCount`, `Deployment__AllowLocalPreview` | no | must remain `1` in Production (startup fails at >1 because auth-state cache, rate limits and wheel locks are process-local); `AllowLocalPreview=true` only for local Production previews |
| `Swagger__Enabled` | no | `true` exposes `/swagger` (startup validation rejects it in Production unless local preview) |
| `Serilog__MinimumLevel__Default` | no | `Information` |
| `Scripture__DefaultEdition` | no | Edition served by the Bible "current edition" endpoints (empty → earliest imported edition). See `docs/SCRIPTURE.md` |
| `Scripture__ImporterUserId` | no | GUID of the only account allowed to import Bible chapters (empty → administrators) |
| `Scripture__Books__{CODE}__*` | no | Optional book display metadata (`NameAr`, `NameEn`, `Order`, `IsOldTestament`) |
| `Agpeya__Hours__{hourId}__*` | no | Agpeya prayer text (`Source`, `Sections__N__Title`, `Sections__N__Paragraphs__M`). Nothing is bundled; unconfigured hours return `hasText=false` / `404` |
| `Firebase__ProjectId` | for FCM | Firebase project matching the registered Android/iOS clients |
| `Firebase__ServiceAccountJson` | outside Google Cloud | Service-account JSON injected through a secret manager. Omit on Google Cloud when using the runtime identity / Application Default Credentials |

Push delivery is durable: `Notifier` persists each inbox notification with a `PushOutboxMessages` row in the same transaction, and `PushOutboxWorker` claims rows, retries with exponential backoff, dead-letters after `PushOutbox:MaxAttempts` and emits metrics; missing Firebase project/sender credentials is a safe logged no-op that marks rows sent. Provider failures are logged and isolated from the committed notification inbox. The birthday, football-results and hot-campaign workers coordinate through database `WorkerLeases` rows. See [`../../Saleeb App/docs/FCM_SETUP.md`](../../Saleeb%20App/docs/FCM_SETUP.md) for client app setup and end-to-end release checks. The birthday worker creates one bilingual inbox greeting per active account on its birthday (using the `User.BirthDate` calendar date in `Africa/Cairo`, with February 29 birthdays observed on February 28 in non-leap years). Legal documents/consents (`2026-12-23`) are seeded in code and consent is required in Production. **Keep `Deployment:ReplicaCount=1`** until shared cache, rate-limit and lock stores (Redis etc.) plus object storage/CDN are provisioned — startup validation is fail-closed for >1 replica; push-outbox claims and worker leases are already database-backed. Media uses local disk with magic-byte/reference validation, EXIF/GPS stripping/re-encoding and per-user quotas (`Storage:MaxFilesPerUser=500`, `MaxBytesPerUser=512 MB`, `409 storage_quota_exceeded`); mount a volume or put nginx/CDN in front of `/media` (served with `nosniff`).

## 4. Database & migrations

The model is shipped as **39 EF Core migrations** (`src/Saleeb.Infrastructure/Persistence/Migrations`, latest `20261223140000_AddPushOutboxAndWorkerLease`) plus an idempotent script (`database/Saleeb_idempotent.sql`, all migrations: 90 application tables, 173 indexes, 55 unique indexes). The latest migration adds the durable push outbox (`PushOutboxMessages`) and coordinated worker leases (`WorkerLeases`). `database/001_InitialCreate.sql` is kept only as the original baseline. `dotnet ef migrations has-pending-model-changes` (Release) is clean.

* **Auto (Development / local production preview):** `Database__ApplyMigrationsOnStartup=true`.
* **Manual with the EF tool (Production):**
  ```bash
  dotnet tool install --global dotnet-ef --version 10.0.16
  export ConnectionStrings__Default="Server=…;Database=Saleeb;User Id=…;Password=…;TrustServerCertificate=True"
  dotnet ef database update --project src/Saleeb.Infrastructure --startup-project src/Saleeb.Infrastructure
  ```
* **Manual with SQL:** run `database/Saleeb_idempotent.sql` in SSMS/Azure Data Studio/`sqlcmd -C -I -S host -U user -P … -d Saleeb -i database/Saleeb_idempotent.sql`. Create the empty database first (`CREATE DATABASE Saleeb;`). The script is idempotent: it creates what is missing (tracked by `__EFMigrationsHistory`) and is safe to run repeatedly.
* **New migration after changing entities:**
  ```bash
  dotnet ef migrations add <Name> --project src/Saleeb.Infrastructure --startup-project src/Saleeb.Infrastructure --output-dir Persistence/Migrations
  dotnet ef migrations script --idempotent --project src/Saleeb.Infrastructure --startup-project src/Saleeb.Infrastructure -o database/Saleeb_idempotent.sql
  ```
  Then refresh `docs/swagger.json` and run `node tools/generate-api-docs.mjs` if the API surface changed.
  If a migration calls `migrationBuilder.Sql(...)` with SQL that references a column added in that same migration, wrap it as `EXEC(N'...')` (as `ShopOffersRich` and `InteractionModule` do): EF scripts keep one migration per batch, and SQL Server binds names before the `ALTER TABLE` in that batch runs.

Data model notes: every table has `Id` (GUID v7), audit columns and soft delete (`IsDeleted`, filtered out globally); foreign keys are `RESTRICT` except notification/device-token/permission rows that belong to a user; uniqueness (phone, email, username, one attendance record per student per session, one order per idempotency key, one vote/like per user, one Father/one Mother per student, one open assignment per pair, one legacy challenge progress per student/challenge, one legacy daily spin per student/Cairo day, outbox dedup keys…) is enforced by filtered unique indexes; date-range assignments are stored as half-open `[FromDate, ToDate)` with CHECK constraints (`[ToDate] IS NULL OR [ToDate] > [FromDate]`); points and currency are append-only ledgers (balance = `SUM`). Current size: **90 application tables, 173 indexes (55 unique)**. Recent migrations add reel metadata, legacy engagement tables, student-registration details, hierarchical approvals, user consents, performance indexes, and the latest `PushOutboxAndWorkerLease` (`PushOutboxMessages`, `WorkerLeases`).

## 5. Option B — systemd + nginx (no Docker)

```bash
# 1. runtime
sudo apt install -y aspnetcore-runtime-10.0 nginx        # or install from packages.microsoft.com
# 2. publish on any machine with the SDK
dotnet publish src/Saleeb.Api/Saleeb.Api.csproj -c Release -o publish
# 3. copy
sudo useradd -r -s /usr/sbin/nologin saleeb
sudo mkdir -p /opt/saleeb/api /var/saleeb/storage /etc/saleeb
sudo cp -r publish/* /opt/saleeb/api/ && sudo chown -R saleeb /opt/saleeb /var/saleeb
# 4. secrets file (root-readable only)
sudo tee /etc/saleeb/api.env >/dev/null <<'ENV'
ConnectionStrings__Default=Server=...;Database=Saleeb;User Id=...;Password=...;TrustServerCertificate=True
Jwt__SigningKey=PUT_48_RANDOM_CHARS_HERE
Cors__AllowedOrigins__0=https://app.example.com
Storage__Path=/var/saleeb/storage
Storage__PublicBaseUrl=https://api.example.com
Seed__AdminPhone=01000000000
Seed__AdminPassword=PUT_A_STRONG_PASSWORD
ENV
sudo chmod 600 /etc/saleeb/api.env
# 5. service
sudo cp deploy/saleeb-api.service /etc/systemd/system/ && sudo systemctl daemon-reload
sudo systemctl enable --now saleeb-api && sudo journalctl -u saleeb-api -f
# 6. nginx + HTTPS
sudo cp deploy/nginx.conf /etc/nginx/conf.d/saleeb.conf   # change proxy_pass to http://127.0.0.1:8080 and the certificate paths
sudo certbot --nginx -d api.example.com && sudo nginx -t && sudo systemctl reload nginx
```

## 6. HTTPS, proxy, health, logs, media

* **HTTPS:** terminate TLS at nginx/Caddy; forwarded headers (`X-Forwarded-For/Proto`) are accepted only from loopback plus explicitly configured `ReverseProxy:KnownProxies`/`KnownNetworks` (configure when the proxy is not on loopback; `ForwardLimit` 1..5), and the API sends HSTS + redirects to HTTPS outside Development. Keep Kestrel bound to `127.0.0.1`/the Docker network only; do not publish port 8080 to the internet.
* **Firewall:** `ufw allow OpenSSH && ufw allow 80,443/tcp && ufw enable`; never expose SQL Server (1433).
* **Health checks:** `GET /health/live` (process up) and `GET /health/ready` (database reachable and the upload storage folder writable) - use them for Docker/uptime monitors/load balancers. A broken storage path returns 503 instead of crashing startup, and `/media` stays disabled until it is fixed.
* **Logs:** Serilog writes to the console (docker logs / journald) and to rolling files `logs/saleeb-YYYYMMDD.log` (14 days). Each error response carries a `traceId` that appears in the log line and matches `X-Correlation-Id`.
* **Media:** uploads land in `Storage__Path` and are served from `/media/<random-name>` with `nosniff`. Only images (jpg/png/webp/gif) and videos (mp4/mov/webm) pass size, extension, content-type, magic-byte and media-reference checks; original names are never used on disk. Image containers (JPEG/PNG/WebP) are stripped of embedded EXIF/XMP/text metadata without re-encoding (GIF and unparseable files pass unchanged). Per-user quotas are enforced (`Storage:MaxFilesPerUser=500`, `MaxBytesPerUser=512 MB`, `409 storage_quota_exceeded`). Mount `Storage__Path` on a persistent volume and back it up. For scale, serve `/media/` directly from nginx (see the commented block in `deploy/nginx.conf`) or move files behind a CDN/object storage.
* **Rate limits:** fixed-window limits are applied after authentication: `auth` per client IP, `write` per authenticated user subject (`429 rate_limited` + `Retry-After`). Behind a proxy configure `ReverseProxy__KnownProxies`/`KnownNetworks` so the real client IP is used.
* **Legal & compliance:** `/privacy`, `/terms`, `/community-standards`, `/account-deletion`, `/legal/{key}`, `GET /api/v1/legal/documents` and `/api/v1/legal/consents` are live in code; `Legal__RequireConsent=true` (forced in Production) requires `acceptedLegalVersion` on registration. Legal-text approval and store review remain external release gates.

## 7. Backups & upgrades

* **Database:** nightly `BACKUP DATABASE Saleeb TO DISK='/var/opt/mssql/backup/saleeb.bak' WITH COMPRESSION` (Docker: `docker exec` + copy out) and keep 7–30 days off-server.
* **Media:** `rsync -a /var/saleeb/storage/ backup-host:/backups/saleeb-media/` (or a volume snapshot).
* **Upgrade:** back up → deploy new build → run new migrations (section 4) → check `/health/ready` → smoke-test login. Roll back by restoring the backup and the previous build.

## 8. Release publish

```bash
dotnet publish src/Saleeb.Api/Saleeb.Api.csproj -c Release -o publish
cd publish && ASPNETCORE_ENVIRONMENT=Production \
  ConnectionStrings__Default="…" Jwt__SigningKey="…" dotnet Saleeb.Api.dll
```

The publish output includes `appsettings*.json` (placeholders only) and `Saleeb.Api.xml` (Swagger descriptions).

## 9. Go-live checklist

- [ ] Unique, random `Jwt__SigningKey` and SQL password per environment
- [ ] `Swagger__Enabled=false`, `Seed__DemoData=false` in Production, `Deployment__ReplicaCount=1` (startup validation enforces these unless local preview)
- [ ] `Cors__AllowedOrigins` = only your real web origin(s); `Storage__PublicBaseUrl` set
- [ ] `ReverseProxy__KnownProxies`/`KnownNetworks` configured if the proxy is not on loopback
- [ ] `RecoveryDelivery__Provider` and credentials configured (or consciously left `none`); `PushOutbox__Enabled=true` with Firebase credentials if pushes are expected
- [ ] HTTPS certificate valid and auto-renewing; port 8080/1433 not public
- [ ] First admin logged in, password changed, `Seed__Admin*` removed from the environment
- [ ] Legal documents/consent version and store compliance reviewed and approved (external gate)
- [ ] Backups scheduled and a restore tested
- [ ] Flutter built with the right `API_BASE_URL` (the app has no mock mode; see `Flutter_Integration_Guide.md`) §8

## Team match-result notifications

The Flutter app never calls API-Football directly. The backend-owned `FootballTeams` catalog remains the registration source; the result worker (coordinated by a database worker lease) learns API-Football team IDs from fixture responses when provider team names match catalog entries. It requests the global Cairo-date fixtures feed every 30 minutes from 07:00 until 03:00 Cairo time (exclusive), processes final (`FT`, `AET`, `PEN`) scores, and creates one bilingual in-app notification plus a durable outbox push for every active account that selected either side. Draws are notified too. A per-user deduplication key prevents repeat notifications when the same final fixture appears in later polls.

Configure the provider key as a backend-only secret, for example `SportsResults__ApiFootball__ApiKey`; never put it in Flutter configuration or commit it. Without the key, the worker stays disabled and makes no provider requests. Configure Firebase Admin credentials separately for push delivery; inbox notifications are still persisted if Firebase is not configured.

The worker uses one bulk date request per poll and follows at most one additional response page. The 30-minute schedule spans 20 hours (about 40 polls/day, or at most 80 requests when every poll has two pages), leaving headroom under a 100-request daily plan. API-Football reports pagination and may return more than two pages for a busy date; in that case the backend logs the incomplete-page condition rather than spending unbounded free-tier quota. Coverage also depends on API-Football having the competition/fixture in its feed and the provider team name resolving to a catalog team.
