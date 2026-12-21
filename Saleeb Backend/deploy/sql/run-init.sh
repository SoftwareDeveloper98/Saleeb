#!/bin/sh
# One-shot database bootstrap used by docker-compose (service `db-init`, runs as sa, then exits).
set -eu
SQLCMD="/opt/mssql-tools18/bin/sqlcmd -C -b -S db -U sa -P $MSSQL_SA_PASSWORD"
echo "[db-init] creating database + least-privilege login ($APP_USER)"
$SQLCMD -v APP_DB="$APP_DB" APP_USER="$APP_USER" APP_PASSWORD="$APP_PASSWORD" -i /sql/001_create_app_login.sql
echo "[db-init] done"
