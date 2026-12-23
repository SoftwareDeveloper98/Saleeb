# Environment files

Every `*.json` file below is a JSON object passed to Flutter with `--dart-define-from-file` (Flutter does not parse shell-style `.env` assignments). They hold **only non-secret settings** (flavor, URLs). Never put passwords, keys or tokens in them. The app has one flavor, **production**; these files only choose which API it talks to.

| File | API | Device |
|---|---|---|
| `production.emulator.json` | API on this PC (`:5299`, SQL Server `.` → `OsretSaleeb`) via `127.0.0.1` + `adb reverse` | Android emulator **or a phone on USB** |
| `production.local.json` | same as above (kept for existing run configurations) | Android emulator or phone on USB |
| `production.localhost.json` | API on this PC (`:5299`) | Chrome / Web on `http://localhost:8080` |
| `production.device.json` | API on this PC over the LAN (`--urls http://0.0.0.0:5299`) | real phone (same Wi-Fi) |
| `production.release.json` | deployed API | release build; intentionally fails preflight until the owner sets the actual production endpoints |
| `production.json` | template: replace the host in `API_BASE_URL` | deployed build |

Keys: `APP_FLAVOR` (always `production`), `API_BASE_URL` (ends with `/api/v1/`), `WEB_BASE_URL` (HTTPS origin), `WEB_HOST` (matching DNS hostname).

## 1. Start the .NET API on this PC (SQL Server `.` → `OsretSaleeb`)

**Visual Studio:** open `Saleeb Backend\Saleeb.sln`, choose a launch profile and press F5. Both listen on `http://localhost:5299`, use the local default SQL Server instance (`Server=.`, Windows authentication) and the database **`OsretSaleeb`**, create and migrate it on the first start, and synchronise the demo data on every start.

| Profile | Environment | Notes |
|---|---|---|
| `http` | Development | Swagger at `http://localhost:5299/swagger`, debug logging |
| `production-local` | Production | Swagger off, production settings, plain HTTP on localhost only, CORS `http://localhost:8080`; opens `/health/ready` |

**Demo data on every start.** The seed (`Saleeb Backend\src\Saleeb.Infrastructure\Seed\Data\*.json`, which now contains everything the old Flutter mock data held) is synchronised each time the API starts: missing rows are inserted and existing seed rows are updated to the values in the files (`Seed:DemoDataMode=Sync`). So if you edit a seeded row in the app, it goes back to the seed value at the next restart; rows you create in the app are never touched, nothing is deleted, and passwords changed in the app are kept. To keep in-app edits of seeded rows, set `Seed__DemoDataMode=InsertMissing` (launch profile environment variable or `appsettings.Development.json`).

Secrets live in the `saleeb-api` user-secrets store (both profiles read it; nothing is written to the repository). It is already populated on this PC — check with `dotnet user-secrets list` in `src\Saleeb.Api`. On another PC set it once:

```powershell
cd "Saleeb Backend\src\Saleeb.Api"
dotnet user-secrets set "Jwt:SigningKey" "<at least 32 random characters>"
dotnet user-secrets set "Seed:AdminPhone" "01000000000"
dotnet user-secrets set "Seed:AdminPassword" "Admin@123"
dotnet user-secrets set "Seed:DemoPassword" "Demo12345"
```

**Passwords.** Both launch profiles set them (environment variables, which win over user secrets): every demo account uses **`Demo12345`**, the admins use **`Admin@123`** — the bootstrap admin `01000000000` and the demo admin `ADM-1001`. With `Seed__ResetPasswords=true` (set in both profiles) these passwords are re-applied on every start, so a password changed in the app goes back to them at the next restart; set it to `false` in `Properties\launchSettings.json` to keep in-app changes. Sign in as `01000000000` / `Admin@123` or `ADM-1001` / `Admin@123`, or with the demo accounts `STU-0001` (student), `SVT-1001` (servant), `SEC-1001` (secretary), `AST-1001` (assistant secretary) / `Demo12345` (full table in the app README §10). Staff use account ID or phone; students use Student ID.

**Terminal instead of Visual Studio:**
```cmd
cd "Saleeb Backend\src\Saleeb.Api"
dotnet run --launch-profile http
dotnet run --launch-profile production-local
```
or `scripts\run_backend.bat` (Development) / `scripts\run_backend.bat production` from this folder; the script listens on all interfaces so a real phone on the same Wi-Fi can reach it (allow port 5299 in Windows Firewall). Health: `http://localhost:5299/health/ready`.

Requirements: SQL Server (Developer/Express) installed as the **default instance** with Windows authentication for your Windows user (it needs rights to create the `OsretSaleeb` database on the first start). For a named instance such as `.\SQLEXPRESS`, change `Server=.` in `appsettings.Development.json` and in the `production-local` profile (`Properties\launchSettings.json`). If an older `OsretSaleeb` database from another project already exists with its own tables, drop it (or use another name) first: the API creates its own schema.

## 2. Run the app
VS Code: `.vscode/launch.json` contains the configurations (source copy: `env/vscode-launch.json`). Android Studio: shared run configurations in `.idea/runConfigurations/` ("Production Web - local SQL Server (8080)", "Production Android Emulator - local SQL Server"). Or from a terminal:
```cmd
flutter run -t lib/main_production.dart --dart-define-from-file=env/production.emulator.json
flutter run -d chrome --web-port 8080 -t lib/main_production.dart --dart-define-from-file=env/production.localhost.json
flutter run -t lib/main_production.dart --dart-define-from-file=env/production.device.json
```
**How the emulator / USB phone reaches the API.** `production.emulator.json` uses `http://127.0.0.1:5299`. Every debug build runs `adb reverse tcp:5299 tcp:5299` for each connected Android device (`android/app/build.gradle.kts`, task `adbReverseLocalApi`; the build output prints `adb reverse: <device> 127.0.0.1:5299 -> this PC :5299`), so the device's `127.0.0.1:5299` is this PC's port 5299. This needs no Wi-Fi IP and no firewall rule, and it also works when the emulator's `10.0.2.2` network is broken. If you connect a device after building, or reboot it, run `adb reverse tcp:5299 tcp:5299` once (or use `scripts\run_app_android_emulator.bat`, which does it). A login or request that ends in `connectionTimeout` means the device cannot reach the PC: check that the API is running (`http://localhost:5299/health/ready` on the PC) and that `adb reverse --list` shows `tcp:5299`. `production.device.json` (phone over Wi-Fi without USB) needs the PC's real Wi-Fi IP in place of `192.168.1.50`, the API started with `scripts\run_backend.bat` (all interfaces) and port 5299 allowed in Windows Firewall.

Plain `flutter run` (default `main.dart`, also production) without a `--dart-define-from-file` stops at startup with `API_BASE_URL is required` (the log shows `[ENV] flavor=production api=(none)`). On start the console prints `[ENV] flavor=production api=...` and then `[API] .../health/ready -> 200 Healthy`; `unreachable` means the API is not running, the URL/IP is wrong or the port is blocked.

In debug runs the console also shows colored timestamped logs for startup config (`[ENV]`, `[BOOT]`), lifecycle (`[LIFE]`), BLoC events/transitions, every HTTP request/response/error (redacted) and uncaught Flutter/platform/zone errors. Release and profile builds stay silent; add `--dart-define=ENABLE_LOGGING=false` to silence debug logs as well.

Plain http works only in **debug** runs (the debug manifest allows it). Release builds must use https.

## 3. Local production preview without Visual Studio

From `Saleeb Backend`: `.\scripts\run_local_production.ps1` runs the Release build with `ASPNETCORE_ENVIRONMENT=Production` against `.` → `OsretSaleeb`, synchronises the demo data (`-DemoData:$false` turns it off, `-DemoDataMode InsertMissing` keeps in-app edits; `-ServerInstance` / `-DatabaseName` / `-ConnectionString` for another SQL Server), keeps its JWT key and uploads under `%LOCALAPPDATA%\Saleeb\local-production`, allows CORS `http://localhost:8080`, keeps Swagger off and serves plain HTTP on `http://localhost:5299`.

Flutter Web release build against it (from `Saleeb App`):

```powershell
flutter build web --release -t lib/main_production.dart --dart-define-from-file=env/production.localhost.json
python -m http.server 8080 --directory build\web
```

Open `http://localhost:8080` (keep port 8080: it is the only CORS origin the local API allows). Python's static server has no SPA rewrite, so refresh deep links from the root URL. For a public release build, first set the owner-approved production API and website values in `env/production.release.json` and all required platform association identities. Then run the fail-closed checks in [docs/RELEASE_READINESS.md](../docs/RELEASE_READINESS.md). The preflight consumes that exact JSON file. Do not build for publication while it or the platform association metadata contains placeholders. On a public server keep demo seeding off.

## 4. Current status (read this)
- **There is no mock layer.** Every repository registered in `lib/app/injection_container.dart` is a `Remote*` implementation that talks to this API; a failed call shows a `Failure` state instead of local data.
- The only bundled content is static reference material that is not a stand-in for server data: Bible/Agpeya assets (`assets/content/`) and the first-run onboarding pages used only when the server has none published or is unreachable.
- Demo rows exist only in the backend seed (`Seed__DemoData=true` + `Seed__DemoPassword`), never in the app. Details and the full endpoint map: `docs/API_INTEGRATION_STATUS.md` (in `Saleeb App/docs/`) and `Saleeb Backend/docs/Flutter_Integration_Guide.md`.
