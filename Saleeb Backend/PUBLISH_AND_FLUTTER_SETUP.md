# Publish on Hostinger and connect Flutter

Short version of `docs/Hostinger_Deployment.md`. Replace `api.yourdomain.com` with your real domain everywhere.

---

## Part 1 - Publish the backend on Hostinger

### 1. What to buy
- A **Hostinger VPS (Linux)** with at least 2 GB RAM (4 GB recommended). Shared hosting cannot run ASP.NET Core or SQL Server.
- OS template: **Ubuntu 24.04 with Docker**.
- SQL Server is not provided by Hostinger. It runs in Docker on the same VPS (SQL Server 2022 Express, free, 10 GB limit).

### 2. Domain
hPanel -> Domains -> DNS -> add an **A record**: name `api`, value = VPS IP.
Wait until `ping api.yourdomain.com` returns the VPS IP.

### 3. Server setup
```bash
ssh root@VPS_IP
ufw allow OpenSSH && ufw allow 80 && ufw allow 443 && ufw enable
apt update && apt install -y git nginx certbot python3-certbot-nginx
```
Never open ports 1433 or 8080.

### 4. Get the code
```bash
git clone https://github.com/Saleeb-Dev-Team/saleeb-backend.git saleeb
cd saleeb
```

### 5. Secrets
```bash
cp .env.example .env
openssl rand -base64 48        # paste the output as JWT_SIGNING_KEY
nano .env
chmod 600 .env
```
Set these values in `.env`:

| Variable | Value |
|---|---|
| `SQL_SA_PASSWORD` | strong admin password (used only by the one-shot setup containers) |
| `SQL_APP_PASSWORD` | strong password for the restricted login `saleeb_app` (no single quote) |
| `JWT_SIGNING_KEY` | output of `openssl rand -base64 48` |
| `ADMIN_PHONE` | contact phone for the first admin account (not a login identifier) |
| `ADMIN_NATIONAL_ID` | unique 14-digit National ID used with `ADMIN_PASSWORD` to sign in |
| `PUBLIC_BASE_URL` | `https://api.yourdomain.com` |
| `CORS_ORIGIN_0` | exact web origin, no trailing slash |
| `SWAGGER_ENABLED` | `false` |
| `MIGRATE_ON_UP` | `true` |

Never commit `.env`. Optional merged-module and hardening settings (`Scripture__DefaultEdition`, `Scripture__ImporterUserId`, `Agpeya__Hours__*`, `RecoveryDelivery__*`, `PushOutbox__*`, `Legal__*`, `ReverseProxy__*`, `Storage__MaxFilesPerUser`/`MaxBytesPerUser`, `Deployment__ReplicaCount`, …) are listed in `docs/SCRIPTURE.md` and `docs/Deployment_Guide.md` §3; add them to the `api` service environment or `appsettings.Production.json`. Consent is forced on in Production, and `REPLICA_COUNT`/`Deployment__ReplicaCount` must stay 1.

### 6. Start
```bash
docker compose up -d --build
docker compose logs -f api
curl -s localhost:8080/health/ready      # must return Healthy
```
`docker compose up` runs in order: `db-init` (creates the database and the login `saleeb_app`, data read/write only), `migrate` (applies pending migrations from the 39-migration script as `sa`), then `api` (connects as `saleeb_app`, not `sa`). Production config is validated at startup and fails closed on unsafe settings (non-SQL Server provider, startup migrations, demo seeding, Swagger, missing storage base URL, `Deployment__ReplicaCount != 1`).

### 7. HTTPS (nginx + Let's Encrypt)
```bash
sudo tee /etc/nginx/sites-available/saleeb >/dev/null <<'CONF'
server {
  listen 80;
  server_name api.yourdomain.com;
  client_max_body_size 60m;
  location / {
    proxy_pass http://127.0.0.1:8080;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
  }
}
CONF
sudo ln -s /etc/nginx/sites-available/saleeb /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t && sudo systemctl reload nginx
sudo certbot --nginx -d api.yourdomain.com
curl -s https://api.yourdomain.com/health/ready
curl -s https://api.yourdomain.com/api/v1/branding
```

### 8. Next releases (no data loss)
```bash
# backup first
docker compose exec db /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P "$SQL_SA_PASSWORD" \
  -Q "BACKUP DATABASE Saleeb TO DISK='/var/opt/mssql/backup-$(date +%F).bak'"
# update
git pull && docker compose up -d --build
```
Pending migrations are applied by the `migrate` container. With `MIGRATE_ON_UP=false`, run `docker compose run --rm migrate` yourself after the backup.
Also enable Hostinger weekly VPS backups.

### 9. Operations
- Logs: `docker compose logs -f api`
- Health: `/health/live` (process up), `/health/ready` (database reachable **and** the upload storage folder writable; returns 503 with a failure entry otherwise)
- Request tracing: every response has an `X-Correlation-Id` header equal to the `traceId` in error bodies; search the API logs for that value.
- Restart: `docker compose restart api`
- Change the admin password after the first login.
- Rotating `JWT_SIGNING_KEY` logs everybody out.

---

## Part 2 - Flutter setup

The Flutter project is `Saleeb App` (package `saleeb_app`). **The app has no mock mode.** `lib/core/config/app_config.dart` reads one compile-time value, `API_BASE_URL` (the only other define is an optional web deep-link base); every repository registered in `lib/app/injection_container.dart` calls this API. The `USE_MOCK_DATA=false` entries still present in `env/*.env` are historical and ignored.

### Run against the deployed API
Edit `env/production.release.json` (replace `api.yourdomain.com`) and run or build:
```cmd
flutter run -t lib/main_production.dart --dart-define-from-file=env/production.release.json
flutter build apk --release -t lib/main_production.dart --dart-define-from-file=env/production.release.json
flutter build appbundle --release -t lib/main_production.dart --dart-define-from-file=env/production.release.json
```
Equivalent raw define: `--dart-define=API_BASE_URL=https://api.yourdomain.com/api/v1/` (always keep the trailing slash). `main_production.dart` (or `main.dart`) is the only flavor: production.

### Local testing against the backend on this PC
Start the API (Visual Studio F5 on `Saleeb Backend\Saleeb.sln`, or `dotnet run --launch-profile http` in `src/Saleeb.Api`; both listen on `http://localhost:5299`). The app ships ready-made env profiles:
- Android emulator: `env/production.emulator.json` (`http://10.0.2.2:5299/api/v1/`)
- Chrome: `env/production.localhost.json` (`http://localhost:5299/api/v1/`, web port 8080)
- Real phone on the same Wi-Fi: `env/production.device.json` (`http://<PC-LAN-IP>:5299/api/v1/`)
- `env/production.json` is a template for `--dart-define-from-file`.

```cmd
flutter run -t lib/main_production.dart --dart-define-from-file=env/production.emulator.json
```
Plain `http` works only for debug/local runs. Production must be `https` and the origin must be listed in `Cors__AllowedOrigins` / `CORS_ORIGIN_0` for the Flutter **Web/PWA** build.

### Current status of the app
- **Fully remote:** auth (National ID login), personal QR, legal consents/account deletion, shop/wallet/admin, rewards, gamification, attendance, events, community/feed/moderation/reels, notifications (durable push outbox), home + home config, dashboard, accounts/password reset, organisation, profile/my account, permissions, chat, social, lucky wheel, hot campaigns, seasons, onboarding + tours, daily verse, content policy, branding, media uploads.
- `ApiRefreshHandler` rotates refresh tokens (stores both new access and refresh tokens before retrying) and `ApiError` parses the RFC 7807 envelope (`status`, `code`, `title`/`detail`, `errors`).
- Operations the API does not offer return `ApiUnsupportedFailure` (never faked data); the exact list lives in `Saleeb App/docs/API_INTEGRATION_STATUS.md`. The Bible and Agpeya screens use bundled/imported asset packs (`AssetBibleRepository`, `AssetAgpeyaRepository`), not the `/api/v1/bible` and `/api/v1/agpeya` endpoints. The local media catalog (`core/media`) stores device assets on-device and uploads picked assets to `POST /api/v1/media` (server validates, strips embedded image metadata (no re-encode) and enforces per-user quotas).
- Client password fields enforce the same policy as the server (`AppConfig.minPasswordLength = 8`, at least one letter and one digit via `Validators.passwordIssue`, Unicode-aware) and show a strength indicator on new-password fields.
- Endpoint contract: 360 paths / 458 operations / 38 areas in `docs/swagger.json` and `docs/API_Documentation.md` (regenerate both after API changes). Whenever a Flutter change alters an endpoint, the matching backend change must be made too.

### Quick check
1. `curl https://api.yourdomain.com/health/ready` returns `Healthy`.
2. `curl https://api.yourdomain.com/api/v1/branding` returns JSON.
3. Run the app with the env profile above and sign in with a seeded account; the branding, login and home data come from the server.

---

## Troubleshooting
- `health/ready` is not Healthy: `docker compose logs db db-init migrate api`.
- 502 from nginx: the `api` container is not running (`docker compose ps -a`).
- CORS error from a web build: `CORS_ORIGIN_0` must match the origin exactly.
- Uploads fail: `client_max_body_size 60m;` is missing in nginx, the file exceeds 5 MB (image) / 50 MB (video), or the per-user quota (500 files / 512 MB, `409 storage_quota_exceeded`) is reached.
- API exits on Production startup: read the validation error — check `Database__Provider=SqlServer`, no startup migrations, `Seed__DemoData=false`, `Swagger__Enabled=false`, `Storage__PublicBaseUrl` set, and `Deployment__ReplicaCount=1`.
- App cannot reach the API on Android: check that the URL is `https` and ends with `/api/v1/`.
