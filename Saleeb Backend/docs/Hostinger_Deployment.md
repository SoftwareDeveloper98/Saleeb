# Publishing on Hostinger (step by step)

## 0. What to buy
Hostinger **shared/Web/Cloud hosting cannot run ASP.NET Core** (Linux, no .NET runtime, no SQL Server), and Hostinger has no Windows VPS. You need a **Hostinger VPS (Linux)**, ≥ 2 GB RAM (SQL Server needs ≥ 2 GB; 4 GB recommended). In hPanel → VPS → OS choose **Ubuntu 24.04 with Docker** (recommended, used below). Changing the OS later wipes the VPS.
SQL Server is not provided by Hostinger: this guide runs SQL Server 2022 Express in Docker on the same VPS (free, 10 GB DB limit). Alternative: an external managed SQL Server – then set `ConnectionStrings__Default` yourself and drop the `db` service.

## 1. Domain & DNS
In hPanel → Domains → DNS, add an **A record** `api` → the VPS IP (e.g. `api.yourdomain.com`). Wait until `ping api.yourdomain.com` returns the VPS IP.

## 2. First login & firewall
```bash
ssh root@VPS_IP
adduser deploy && usermod -aG sudo,docker deploy          # work as a normal user from now on
rsync -a ~/.ssh /home/deploy/ && chown -R deploy:deploy /home/deploy/.ssh
ufw allow OpenSSH && ufw allow 80 && ufw allow 443 && ufw enable   # do NOT open 1433 or 8080
```
Reconnect as `deploy`.

## 3. Get the code
```bash
sudo apt update && sudo apt install -y git nginx certbot python3-certbot-nginx
git clone https://github.com/Saleeb-Dev-Team/saleeb-backend.git saleeb && cd saleeb      # or upload the folder with scp/SFTP
```

## 4. Secrets (.env – never commit)
```bash
cp .env.example .env
openssl rand -base64 48        # use as JWT_SIGNING_KEY
nano .env
```
Set: `SQL_SA_PASSWORD` (admin; used only by the one-shot setup containers), `SQL_APP_PASSWORD` (the restricted login `saleeb_app` the API uses; strong, no single quote), `JWT_SIGNING_KEY`, `ADMIN_PHONE` (contact only), `ADMIN_NATIONAL_ID` (unique 14-digit login ID), `ADMIN_PASSWORD`, `PUBLIC_BASE_URL=https://api.yourdomain.com`, `CORS_ORIGIN_0=https://your-web-app-origin` (exact, no trailing slash), `SWAGGER_ENABLED=false`, `MIGRATE_ON_UP=true`. Sign-in requires National ID plus password; phone and other identifiers are not accepted. Optional hardening keys already wired in `.env.example`/`docker-compose.yml`: `RECOVERY_PROVIDER` (`none`/`webhook`/`smtp` + `RECOVERY_WEBHOOK_*`/`RECOVERY_SMTP_*`), `PUSH_OUTBOX_ENABLED=true` (durable outbox poller), `REVERSE_PROXY_SUBNET`/`REVERSE_PROXY_FORWARD_LIMIT` (proxy trust), `REPLICA_COUNT=1` (Production requires 1), and `API_FOOTBALL_KEY` (optional result notifications). `chmod 600 .env`.

## 5. Start
```bash
docker compose up -d --build
docker compose logs -f api            # wait for "Now listening on: http://[::]:8080"
curl -s localhost:8080/health/ready   # Healthy
```
`docker compose up` runs three things in order: **db-init** (creates the database and the login `saleeb_app` with data read/write rights only, no DDL), **migrate** (applies the pending 39 migrations as `sa` using `database/Saleeb_idempotent.sql`; a no-op when the schema is current) and then the **api**, which connects as `saleeb_app` – never as `sa` – and creates the first admin. Both setup containers exit when done (`docker compose ps -a` shows them as exited 0). Production startup validation (`ProductionDeploymentValidator`) fails closed on unsafe config: non-SQL Server provider, startup migrations, demo seeding, Swagger, missing `Storage__PublicBaseUrl`, or `Deployment__ReplicaCount != 1` (keep one replica until shared cache/rate-limit/lock stores and object storage exist; outbox claims and worker leases are database-backed).
If you prefer to approve schema changes yourself, set `MIGRATE_ON_UP=false` and run `docker compose run --rm migrate` after reviewing/backing up (it still runs as the one-shot admin container).

## 6. HTTPS with nginx + Let's Encrypt
Create a plain HTTP site first; certbot then adds the certificate and the HTTPS block automatically:
```bash
sudo tee /etc/nginx/sites-available/saleeb >/dev/null <<'CONF'
server {
  listen 80;
  server_name api.yourdomain.com;
  client_max_body_size 60m;                       # video uploads (limit is 50 MB)
  location / {
    proxy_pass http://127.0.0.1:8080;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
  }
}
CONF
sudo ln -s /etc/nginx/sites-available/saleeb /etc/nginx/sites-enabled/ && sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t && sudo systemctl reload nginx
sudo certbot --nginx -d api.yourdomain.com          # adds HTTPS + auto-renewal
curl -s https://api.yourdomain.com/health/ready
curl -s https://api.yourdomain.com/api/v1/branding
```
Kestrel is published on 127.0.0.1:8080 only; nginx is the only public entry. (`deploy/nginx.conf` / `Caddyfile` are alternatives if you bring your own certificates.)

## 7. Later releases (no data loss)
```bash
# 1) back up
docker compose exec db /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P "$SQL_SA_PASSWORD" \
  -Q "BACKUP DATABASE Saleeb TO DISK='/var/opt/mssql/backup-$(date +%F).bak'"
docker run --rm -v saleeb_media:/m -v $PWD:/b alpine tar czf /b/media-$(date +%F).tgz -C /m .
# 2) update
git pull && docker compose up -d --build
# 3) new migrations (if any) are applied by the `migrate` container as part of step 2 (MIGRATE_ON_UP=true);
#    with MIGRATE_ON_UP=false run it yourself after the backup:  docker compose run --rm migrate
```
(Volume name is `<folder>_media`; check with `docker volume ls`.) Copy the `.bak` and media archive off the VPS, and enable Hostinger's weekly VPS backups too.

## 8. Operations
* Logs: `docker compose logs -f api`; health: `/health/live`, `/health/ready` (database + upload storage writability). Every response has `X-Correlation-Id` matching error `traceId`.
* Restart: `docker compose restart api`. Auto-restart on reboot is on (`restart: unless-stopped`).
* Rotate `JWT_SIGNING_KEY` ⇒ everybody is logged out. Change the seeded admin password after first login.
* Push delivery is durable via `PushOutboxMessages` + `PushOutboxWorker` (claims, retry/backoff, dead-letter; missing Firebase config is a logged no-op); password-recovery codes are delivered via `RecoveryDelivery` (`none`/`webhook`/`smtp`) with `code: null` outside demo/development/testing. Image uploads are metadata-stripped (EXIF/XMP/text; no re-encode), quota-limited (500 files / 512 MB per user, `409 storage_quota_exceeded`) and served with `nosniff`.
* Hardening: the API already connects with the least-privilege login `saleeb_app` (compose's `db-init` creates it; `sa` is used only by the one-shot setup containers) — keep it that way if you switch to an external SQL Server; keep port 1433/8080 closed; `sudo apt upgrade` monthly.
* Legal/compliance pages (`/privacy`, `/terms`, `/community-standards`, `/account-deletion`, `/legal/{key}`) and consent endpoints are live in code; legal text approval and store review remain external gates. Consent is required in Production (`Legal__RequireConsent` forced true).

## 9. Connect the Flutter app
Build with `--dart-define=API_BASE_URL=https://api.yourdomain.com/api/v1/` (keep the trailing slash), or edit the placeholder host in `Saleeb App/env/production.release.json` and pass `--dart-define-from-file=env/production.release.json`. The app has **no mock mode**: every repository registered in `lib/app/injection_container.dart` calls this API (legacy `USE_MOCK_DATA=false` entries in the env files are ignored). See `docs/Flutter_Integration_Guide.md`.

## Without Docker (alternative)
Template **Ubuntu 22.04 with ASP.NET** (or plain Ubuntu + `sudo apt install dotnet-sdk-10.0`/runtime): `dotnet publish src/Saleeb.Api -c Release -o /opt/saleeb/api`, put variables in `/etc/saleeb/api.env`, install `deploy/saleeb-api.service`, then nginx + certbot as in step 6. You must still provide a SQL Server (Docker `mcr.microsoft.com/mssql/server:2022-latest` or external).
