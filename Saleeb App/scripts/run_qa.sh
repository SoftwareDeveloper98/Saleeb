#!/usr/bin/env bash
# Runs the Saleeb App + Saleeb Backend quality gates.
#
# Offline gates (default):
#   * Backend: dotnet build + dotnet test (Release, SQLite).
#   * Flutter: pub get, analyze lib (infos fatal), full offline test suite.
#
# With --live the script also starts the Release API on a throw-away SQLite
# database (fresh JWT key, demo seed, raised rate limits), runs the real-HTTP
# live test suite twice against it for idempotency, then stops the API and
# deletes the temporary database and logs.
#
# Expected layout:
#   <workspace>/Saleeb App/scripts/run_qa.sh
#   <workspace>/Saleeb Backend/Saleeb.sln
#
# Usage: scripts/run_qa.sh [--live] [--skip-backend] [--skip-flutter]
#                          [--skip-pub-get] [--port N]

set -euo pipefail

LIVE=0
SKIP_BACKEND=0
SKIP_FLUTTER=0
SKIP_PUB_GET=0
PORT="${QA_PORT:-5299}"

usage() {
  sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --live) LIVE=1 ;;
    --skip-backend) SKIP_BACKEND=1 ;;
    --skip-flutter) SKIP_FLUTTER=1 ;;
    --skip-pub-get) SKIP_PUB_GET=1 ;;
    --port)
      [[ $# -ge 2 ]] || { echo "error: --port needs a value" >&2; exit 2; }
      PORT="$2"
      shift
      ;;
    -h|--help) usage; exit 0 ;;
    *) echo "error: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

if ! [[ "$PORT" =~ ^[0-9]+$ ]] || (( PORT < 1 || PORT > 65535 )); then
  echo "error: invalid port: $PORT" >&2
  exit 2
fi

if (( SKIP_BACKEND == 1 && SKIP_FLUTTER == 1 && LIVE == 0 )); then
  echo "error: --skip-backend and --skip-flutter were both set without --live" >&2
  exit 2
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
WORKSPACE_DIR="$(cd "$APP_DIR/.." && pwd)"
BACKEND_DIR="$WORKSPACE_DIR/Saleeb Backend"
API_PROJECT_DIR="$BACKEND_DIR/src/Saleeb.Api"
API_DLL="$API_PROJECT_DIR/bin/Release/net10.0/Saleeb.Api.dll"

step() {
  echo
  echo "== $1 =="
}

run_in() {
  local dir="$1"
  shift
  ( cd "$dir" && "$@" )
}

# ---------------------------------------------------------------- backend gates

if (( SKIP_BACKEND == 0 )); then
  if [[ ! -f "$BACKEND_DIR/Saleeb.sln" ]]; then
    echo "error: backend solution not found at $BACKEND_DIR/Saleeb.sln" >&2
    exit 1
  fi
  step "Backend: build (Release)"
  run_in "$BACKEND_DIR" dotnet build Saleeb.sln -c Release --nologo
  step "Backend: tests (Release, SQLite)"
  run_in "$BACKEND_DIR" dotnet test Saleeb.sln -c Release --no-build --nologo
fi

# ---------------------------------------------------------------- flutter gates

if (( SKIP_FLUTTER == 0 )); then
  if (( SKIP_PUB_GET == 0 )); then
    step "Flutter: pub get"
    run_in "$APP_DIR" flutter pub get
  fi
  step "Flutter: analyze lib"
  run_in "$APP_DIR" flutter analyze --no-pub lib
  step "Flutter: offline tests"
  run_in "$APP_DIR" flutter test --no-pub --reporter compact
fi

# ------------------------------------------------------------- live HTTP suite

TMP_DIR=""
API_PID=""

cleanup() {
  if [[ -n "$API_PID" ]] && kill -0 "$API_PID" 2>/dev/null; then
    kill "$API_PID" 2>/dev/null || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do
      kill -0 "$API_PID" 2>/dev/null || break
      sleep 0.3
    done
    if kill -0 "$API_PID" 2>/dev/null; then
      kill -9 "$API_PID" 2>/dev/null || true
    fi
    wait "$API_PID" 2>/dev/null || true
  fi
  if [[ -n "$TMP_DIR" && -d "$TMP_DIR" ]]; then
    rm -rf -- "$TMP_DIR"
  fi
}
trap cleanup EXIT INT TERM

if (( LIVE == 1 )); then
  if [[ ! -f "$API_DLL" ]]; then
    echo "error: Release API binary not found: $API_DLL (run without --skip-backend first)" >&2
    exit 1
  fi

  TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/saleeb_qa_XXXXXX")"
  DB_PATH="$TMP_DIR/qa.db"
  OUT_LOG="$TMP_DIR/api_out.log"
  ERR_LOG="$TMP_DIR/api_err.log"

  # Git Bash / MSYS: dotnet is a Windows process, so the connection string
  # needs a Windows path; POSIX /tmp is not understood by SQLite there.
  DB_PATH_API="$DB_PATH"
  if command -v cygpath >/dev/null 2>&1; then
    DB_PATH_API="$(cygpath -w "$DB_PATH")"
  fi

  if command -v openssl >/dev/null 2>&1; then
    JWT_KEY="$(openssl rand -base64 48 | tr -d '\n')"
  else
    JWT_KEY="$(head -c 48 /dev/urandom | base64 | tr -d '\n')"
  fi

  step "Live API: start on 127.0.0.1:$PORT (temp SQLite)"
  (
    cd "$API_PROJECT_DIR"
    export ASPNETCORE_ENVIRONMENT=Development
    export ASPNETCORE_URLS="http://127.0.0.1:$PORT"
    export Database__Provider=Sqlite
    export Database__ApplyMigrationsOnStartup=true
    export ConnectionStrings__Default="Data Source=$DB_PATH_API"
    export Seed__AdminPhone=01000000000
    export Seed__AdminNationalId=30000000000001
    export Seed__AdminPassword=ChangeMe123
    export Seed__DemoData=true
    export Seed__DemoPassword=Demo12345
    export RateLimit__AuthPerMinute=1000
    export RateLimit__WritePerMinute=10000
    export Jwt__SigningKey="$JWT_KEY"
    exec dotnet "$API_DLL"
  ) >"$OUT_LOG" 2>"$ERR_LOG" &
  API_PID=$!

  READY=0
  for _ in $(seq 1 240); do
    if ! kill -0 "$API_PID" 2>/dev/null; then
      echo "error: API process exited during startup" >&2
      tail -n 40 "$OUT_LOG" >&2 || true
      tail -n 40 "$ERR_LOG" >&2 || true
      exit 1
    fi
    if curl -fsS "http://127.0.0.1:$PORT/health/ready" >/dev/null 2>&1; then
      READY=1
      break
    fi
    sleep 0.5
  done
  if (( READY == 0 )); then
    echo "error: API did not become ready within 120 seconds" >&2
    tail -n 40 "$OUT_LOG" >&2 || true
    tail -n 40 "$ERR_LOG" >&2 || true
    exit 1
  fi

  LIVE_FILES=()
  while IFS= read -r file; do
    LIVE_FILES+=("$file")
  done < <(cd "$APP_DIR" && find test -type f -name '*live*_test.dart' | LC_ALL=C sort)
  if (( ${#LIVE_FILES[@]} == 0 )); then
    echo "error: no live test files were found under test/" >&2
    exit 1
  fi
  echo "Live test files: ${#LIVE_FILES[@]}"

  BASE_URL="http://127.0.0.1:$PORT/api/v1/"
  for run in 1 2; do
    step "Flutter: live HTTP suite (run $run/2)"
    run_in "$APP_DIR" flutter test --no-pub --reporter compact -j 1 "${LIVE_FILES[@]}" \
      "--dart-define=API_BASE_URL=$BASE_URL" \
      --dart-define=LIVE_USER=32000000000001 \
      --dart-define=LIVE_USER2=32000000000010 \
      --dart-define=LIVE_STAFF=32000000000013 \
      --dart-define=LIVE_ADMIN=30000000000001 \
      --dart-define=LIVE_PASSWORD=Demo12345 \
      --dart-define=LIVE_ADMIN_PASSWORD=ChangeMe123
  done
fi

echo
echo "== QA Summary =="
echo "All requested QA checks passed."
