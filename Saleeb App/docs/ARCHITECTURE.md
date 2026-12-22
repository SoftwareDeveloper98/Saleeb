# Architecture

Feature-first Clean Architecture, BLoC/Cubit, GoRouter, get_it, Dio (infrastructure only).

```
lib/
  app/        app.dart, app_router.dart, route_guard.dart, shells.dart, injection_container.dart,
              app_bloc_observer.dart
  core/       config, constants (colors/assets/strings), theme, logging (LoggerService, console
              provider, LogRedactor), network (Dio client, TokenStore, refresh + retry + HTTP
              logging interceptors, API health, error mapping), storage (LocalStorage), assets
              (shipped JSON), auth (rbac, child safety), permissions, result/error/usecase, utils
              (validators, password strength), widgets (design system, error boundary, password
              strength indicator)
  features/<feature>/
      domain/        entities, failures, repository interfaces, use cases
      data/          Remote*Repository (Dio) and asset-backed repositories
      presentation/  cubit|bloc, pages, widgets
```

Features: splash, onboarding, internal_onboarding, auth, accounts, home (student + servant),
home_config, attendance, notifications, profile, rewards (points + shop), gamification, competition,
engagement, reels, community, chat, social, bible (+Agpeya), lucky_wheel, hot_campaigns, seasons,
family_content, shop, org, families, management, staff, dashboard, permissions, missed, placeholder.

All repositories registered in `injection_container.dart` are `Remote*Repository` implementations of
their feature's domain interface; the app has no mock layer. Demo data is the backend seed
(`Saleeb Backend/src/Saleeb.Infrastructure/Seed/Data/*.json`). Static Bible/Agpeya content ships as
assets and is read through `AssetBibleRepository` / `AssetAgpeyaRepository` /
`core/assets/shipped_json.dart`.

## Rules

* Widgets never touch data sources or `Dio`; they talk to Cubits/Blocs, which call use cases, which call
  repository **interfaces** resolved from the service locator (`sl<>`).
* `Result<T>` / `Failure` carry errors; Cubits map them to UI state, pages map failures to localized
  messages.
* **Domain purity** (`test/architecture/domain_purity_test.dart`): files under `lib/**/domain/` may
  import only `dart:`, relative files in the same domain directory, `package:saleeb_app/...` (except any
  feature's `data/` or `presentation/`), `package:equatable/`, `package:meta/` and
  `package:flutter/foundation.dart` (for `Listenable` / `ChangeNotifier` contracts). Flutter UI, Dio,
  storage packages, state management and the service locator are rejected.
* **Layer boundaries** (`test/architecture/layer_lint_test.dart`): `presentation/` and `core/widgets/`
  never import `dio`, `shared_preferences`, `flutter_secure_storage`, `sqflite`, `path_provider`, or any
  feature's `data/` directory; `BuildContext` never appears in domain, use-case, bloc or cubit code; no
  bare `print(...)` in `lib/`.
* Shared constants that belong to a feature's contract live in `domain/` (for example
  `maxBibleSearchHits`, `maxShopQuantity`) and domain models live in `domain/`, never in `data/`; when
  presentation needs a domain contract it depends on the interface (for example
  `ContentPolicyRepository` in `family_content/domain/`).
* Cubits that need an id are created by the route builder (`app_router.dart`) from use cases in the
  service locator. App-scoped state (`AuthBloc`, `NotificationsBloc`, `PointsCubit`) lives above the
  router so pushed pages can read it.

## Navigation and roles

`RouteGuard.redirect` (pure, unit-tested) is the single source of on-device access rules: unknown
session -> splash; signed out -> public pages only; students cannot open `/servant/*`; servants cannot
open `/student/*`. Students get a 5-tab shell, servants a 5-tab shell (dashboard, students, attendance,
notifications, profile). Routes: `/student/*` students only, `/servant/*` staff only, `/shared/*` every
signed-in user, `/staff/*` by permission. Fine-grained access comes from the server permission
workspace and custom roles (`lib/core/permissions/`); the device mirror only shapes the UI.

## Attendance

* QR payload: `saleeb://attendance?v=1&sid=<studentId>&iat=<epochSeconds>&n=<nonce>` (`QrPayload`). No
  personal data. `RemoteAttendanceRepository.recordByQr` forwards the server-signed token to
  `POST attendance/scan` and accepts only server-signed codes (a locally built unsigned payload is
  rejected with `InvalidQrFailure`).
* The server verifies the signature and age, group scope, duplicates, the late threshold and Stavro
  points; the client maps failures (for example `duplicate_attendance` -> `DuplicateAttendanceFailure`)
  and refreshes the session details after a scan.

## Debug logging and global error handlers

* **`core/logging/`**: `LoggerService` (`LoggerServiceImpl`) fans calls out to `LoggerProvider`s; the
  default `ConsoleLoggerProvider` prints through `package:logger`'s `PrettyPrinter` (timestamp,
  elapsed time since start, colors, level emoji) using `debugPrint`. It is enabled only when
  `kDebugMode && AppConfig.enableLogging`, so release and profile builds are silent and
  `--dart-define=ENABLE_LOGGING=false` turns debug logging off. A failing provider is swallowed and
  can never break startup, requests or BLoC transitions.
* **`LogRedactor`** (`core/logging/log_redactor.dart`) masks `Authorization`, cookies, passwords,
  access/refresh/id tokens and secrets in headers, JSON bodies, query strings and free text, and
  truncates long values to 1000 characters. Logs never include the `Jwt` signing key or passwords.
  `ConsoleLoggerProvider` applies `LogRedactor.text` to messages, data and error objects as a final
  safety net before printing.
* **`HttpLoggingInterceptor`** (`core/network/http_logging_interceptor.dart`) logs ASCII-boxed
  request, response and error details (method, redacted URL, duration, response status, redacted
  request/response headers and bodies). `DioClient.create(..., logger: ...)` adds it only in debug
  when logging is enabled and also installs `PrettyDioLogger` in summary mode (`error: false`, no
  headers/bodies, sensitive URLs filtered) so raw error bodies never bypass `LogRedactor`.
* **`AppBlocObserver`** (`app/app_bloc_observer.dart`) is installed globally in `bootstrap.dart`:
  `onCreate`/`onChange`/`onClose` log runtime types at debug, `onEvent` logs event runtime types at
  info and `onError` logs the error with stack trace. State payloads are never printed.
* **`bootstrap.dart`** starts inside `runZonedGuarded` and logs `[ENV]` startup config/dart-defines,
  `[BOOT]`, API readiness (`[API]` via `ApiHealth`) and uncaught zone errors (`[ZONE]`). It chains
  `FlutterError.onError` (logging `[FLUTTER]`, then calling the previous handler or
  `FlutterError.presentError`) and `PlatformDispatcher.instance.onError` (logging `[PLATFORM]`, then
  chaining the previous callback). `AppErrorBoundary` still wraps the router content. `app.dart`
  logs lifecycle changes as `[LIFE]`.

## Error handling, retries and boundaries

* **`AppErrorBoundary`** (`lib/core/widgets/app_error_boundary.dart`) wraps the router content inside
  `app.dart`. It chains and restores the previous `FlutterError.onError`, defers its state change to a
  post-frame callback, ignores re-entrant errors while the fallback is visible, shows a localized
  fallback with a Retry button that remounts the page (new key), and accepts an optional
  `fallbackBuilder`.
* **`DioClient.create`** installs `RetryInterceptor` before `_AuthInterceptor`: Dio runs error
  interceptors FIFO, so transient failures are retried first, while `401` is never retried and still
  reaches the single-flight refresh flow. Retries re-enter the interceptor chain and pick up the
  current bearer token.
* **`RetryPolicy` / `RetryInterceptor`** (`lib/core/network/`): default 3 attempts, exponential backoff
  (base 250 ms, cap 4 s) with 0.2 jitter, only `GET`/`HEAD`/`OPTIONS`, only connection/timeout errors
  and statuses `408/429/502/503/504`; `Retry-After` is honored and capped at `maxDelay`; cancellation
  aborts backoff immediately. Writes, `400/401/403/404/409/500`, cancellations and certificate errors
  are never retried. Opt out per request with `Options(extra: {RetryInterceptor.skipKey: true})` or
  globally with `RetryPolicy.none`.

## Password policy

* Mirrors backend `PasswordService.Validate`: minimum 8 characters (`AppConfig.minPasswordLength`), at
  least one Unicode letter (`\p{L}`) and one Unicode digit (`\p{Nd}`).
* `Validators.passwordIssue` returns `tooShort`, `missingLetter`, `missingDigit` or `null`;
  `Validators.isValidPassword` wraps it. Enforced by the `Register` and `ChangePassword` use cases,
  `ForgotPasswordCubit`, and the register, forgot-password, change-password and account-creation forms.
* `PasswordStrengthMeter.evaluate` rates `weak` / `fair` / `good` / `strong` (any policy violation is
  `weak`); `PasswordStrengthIndicator` renders four bars, a localized label and a semantics label under
  new-password fields.

## Localization

`lib/core/l10n`: Arabic (default) and English tables (`translations_ar.dart`, `translations_en.dart`)
accessed through `context.t('key', {args})`. Both tables must keep identical keys and placeholders
(`test/core/l10n_test.dart`); there is no ARB/codegen step.

## Quality checks

* CI: `.github/workflows/flutter-checks.yml` runs `flutter analyze --no-pub lib` (infos fatal)
  and the full offline `flutter test --no-pub` suite, including the architecture guards in
  `test/architecture/`.
* `scripts/run_qa.ps1` / `scripts/run_qa.sh` run the backend build/tests plus the Flutter
  analyzer and offline suite; `-Live` / `--live` adds two passes of the live HTTP suite against a
  throw-away seeded SQLite API and cleans up afterwards.
* `docs/QA_TEST_PLAN.md` documents the strategy, coverage matrix, harness conventions and
  verification record; `docs/TEMPLATE_REVIEW.md` lists the template review decisions;
  `docs/API_INTEGRATION_STATUS.md` tracks backend coverage and deliberate
  `ApiUnsupportedFailure` operations; `docs/DEEP_LINKS.md` covers routes and links.
