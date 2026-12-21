#!/bin/sh
# One-shot schema migration (service `migrate`, runs as sa, then exits). Applies only the migrations that are not yet in
# __EFMigrationsHistory (the script is idempotent) and never drops anything the model still uses.
set -eu
if [ "${MIGRATE_ON_UP:-true}" != "true" ]; then echo "[migrate] MIGRATE_ON_UP=false -> skipped"; exit 0; fi
echo "[migrate] applying database/Saleeb_idempotent.sql to $APP_DB"
/opt/mssql-tools18/bin/sqlcmd -C -b -I -S db -U sa -P "$MSSQL_SA_PASSWORD" -d "$APP_DB" -i /database/Saleeb_idempotent.sql
echo "[migrate] done"
