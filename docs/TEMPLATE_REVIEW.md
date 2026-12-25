# Template review: `Bloc Flutter/grifols_donorhub` vs Saleeb App

> **Historical snapshot.** Code/test counts and analyzer results quoted below reflect the review date. Current verification (2026-12-24): backend 260/260 tests, Flutter 1306 passed / 25 live skipped / 0 failed, analyzer clean; see `docs/QA_TEST_PLAN.md` section 8 and `docs/RELEASE_SCALE_PLAN.md` section 0.

The template under `Bloc Flutter/grifols_donorhub` was reviewed read-only
against `Saleeb App` to decide what is worth bringing over. Nothing was copied
verbatim and the review itself added no dependencies. A later follow-up adopted
the template's debug logging stack (`logger` + `pretty_dio_logger`) with
Saleeb-specific redaction and release gating (see section 6). Every adopted
item was rewritten to fit Saleeb App's actual stack (hand-written models,
`Result<T>`, get_it with `sl<>`, Dio, custom map-based l10n tables, Flutter
3.50 / Dart 3.14) and covered by tests, except the logging/error-handler
follow-up which is verified by the analyzer, offline suite and an emulator run.

## Verdict

Saleeb App already has the substance of the template: feature-first Clean
Architecture, BLoC/Cubit, GoRouter, Dio with bearer + single-flight refresh,
service locator, centralized design tokens, l10n parity, and extensive
feature/unit tests. The template's value was concentrated in five small areas,
all of which are now adopted in a Saleeb-specific form:

1. **Architecture guard tests** for domain purity and layer boundaries.
2. **`AppErrorBoundary`** as the app-wide fallback for build/layout/paint
   errors.
3. **Safe-request retry with backoff** in the Dio pipeline.
4. **Client password policy aligned with the server** plus a strength meter.
5. **Debug logging and global error handlers** with redaction, BLoC observer
   and HTTP interceptors.

CI and dependency automation were also aligned in a deliberately scoped form.

## Adopted and adapted

### 1. Architecture guards (`test/architecture/`)

Template reference: `test/architecture/domain_purity_test.dart`,
`test/architecture/layer_lint_test.dart` (and `raw_colors_test.dart`,
rejected below).

Added:

* `test/architecture/domain_purity_test.dart`
  * Files under `lib/**/domain/` may import only `dart:`, relative files in
    the same directory, `package:saleeb_app/**` (except any feature `data/` or
    `presentation/` path), `package:equatable/`, `package:meta/`, and
    `package:flutter/foundation.dart`.
  * `flutter/foundation.dart` is allowed because six domain contracts expose
    `Listenable` / `ChangeNotifier`; Flutter UI, Dio, storage packages, state
    management and the service locator remain banned.
* `test/architecture/layer_lint_test.dart`
  * No `BuildContext` in `domain/`, `usecases/`, `bloc/`, or `cubit/` code.
  * No bare `print(...)` in `lib/`.
  * `presentation/` and `core/widgets/` never import `dio`,
    `shared_preferences`, `flutter_secure_storage`, `sqflite` or
    `path_provider`, and never import a feature's `data/` directory; they
    depend on domain interfaces and DI.

The guards are strict (no path allowlist). Making them pass exposed a few
small layer violations, which were fixed rather than suppressed:

* `lib/features/lucky_wheel/data/family_wheel_store.dart` only held two models
  and was imported by domain and presentation code. The models now live in
  `lib/features/lucky_wheel/domain/wheel_redemption.dart`; the old data file
  is a compatibility `export` shim and the domain/presentation imports point at
  the domain file.
* `AssetBibleRepository.maxSearchHits` moved to `bible_domain.dart` as
  `maxBibleSearchHits`.
* `RemoteShopRepository.maxQty` moved to `shop_core.dart` as
  `maxShopQuantity`.
* Family content policy: added domain interface
  `ContentPolicyRepository` (`lib/features/family_content/domain/content_policy_repository.dart`),
  implemented it in `RemoteContentPolicyRepository`, registered the DI
  binding by interface, and switched `publishing_page.dart` to the interface.

While reviewing the Bible repository, a real bug was found and fixed:
`_availableBooks()` treated `bible_canon.json` (metadata, not a book) as an
available book. `test/features/bible_test.dart` now asserts that the canon
file is never listed and counts only the 66 book files; the whole file passes
(11/11). The remaining stale Agpeya tests were later rewritten against the
implemented behavior and the `FloatingDraggable` drag hit-test was fixed (see
the QA baseline below).

### 2. `AppErrorBoundary` (`lib/core/widgets/app_error_boundary.dart`)

Template reference: `lib/core/shared/widgets/error_boundary.dart`.

Adapted implementation:

* Wraps the entire app content inside `SaleebApp`'s `MaterialApp.router`
  builder, inside the app `Directionality`, without touching navigation state.
* Chains the previous `FlutterError.onError` (so console/test reporting still
  works) and restores it on `dispose`.
* Defers `setState` to a post-frame callback when an error fires during
  build/layout/paint, so it never calls `setState` during a frame.
* Ignores further errors while the fallback is already visible, preventing a
  broken fallback from looping.
* Default fallback uses existing Saleeb tokens (`AppColors`, `AppText`,
  `PrimaryButton`) and localized strings (`state.error`, `state.errorMsg`,
  `common.retry`), debug mode shows the error text, and an optional
  `fallbackBuilder` is available for custom screens.
* Tests: `test/widgets/app_error_boundary_test.dart` (4 widget tests covering
  normal render, handler chain/restore, localized fallback + retry remount,
  custom builder, Arabic locale).

### 3. Safe-request retry (`lib/core/network/`)

Template reference: `lib/core/network/interceptors/retry_interceptor.dart`.

The template interceptor had defects that were not copied: it retried `POST`
requests (unsafe for non-idempotent writes such as login, password change,
orders, or attendance scans) and mishandled the final attempt. The Saleeb
implementation is split into:

* `RetryPolicy` (`retry_policy.dart`): `maxAttempts` (default 3), exponential
  backoff (`baseDelay` 250 ms, capped at `maxDelay` 4 s), optional jitter
  (0.2, injectable `Random` for tests), `retryableMethods` =
  `{GET, HEAD, OPTIONS}`, `retryableStatusCodes` =
  `{408, 429, 502, 503, 504}`, and a `RetryPolicy.none` switch.
* `RetryInterceptor` (`retry_interceptor.dart`):
  * Retries only transient failures: connection errors/timeouts and the
    statuses above. `400/401/403/404/409/500`, `badCertificate`, `unknown`,
    `transformTimeout`, and `cancel` pass through immediately.
  * Never retries write methods (`POST`, `PUT`, `PATCH`, `DELETE`) or
    cancelled requests.
  * Honors `Retry-After` (seconds) when present, capped at `maxDelay`.
  * Waits for backoff with cancellation awareness: cancelling the
    `CancelToken` during backoff aborts immediately without sending the retry.
  * Per-request opt-out with `Options(extra: {RetryInterceptor.skipKey: true})`.
  * Tracks attempts in `extra[RetryInterceptor.attemptKey]` and resolves the
    successful retry back through the chain; the final failure surfaces once.
* Installed in `DioClient.create` **before** `_AuthInterceptor`. Dio executes
  error interceptors in FIFO order, so retryable 5xx/network failures are
  handled before auth, while `401` bypasses retry and still reaches the
  single-flight refresh flow. Retried requests re-enter the full chain and pick
  up the current bearer token.
* `DioClient.create(..., retryPolicy: RetryPolicy.none)` disables retries.
* Tests: `test/core/network/retry_policy_test.dart` (5 tests) and
  `test/core/network/retry_interceptor_test.dart` (12 tests using a scripted
  fake adapter: transient statuses, permanent errors, write-method protection,
  max attempts, opt-out, `Retry-After`, cancellation during backoff, bearer
  token on retries, and 401 -> refresh flow).

### 4. Password policy alignment and strength indicator

Template references: password validators / strength indicator.

Client and server previously disagreed: the server (`PasswordService.Validate`)
requires at least 8 characters with at least one letter and one digit, while
the client only required 6 characters. The template indicator also had a
defect worth avoiding: its score had no branch for 0-1 checks and fell through
to `strong` on empty/short passwords, and its labels were hardcoded English.
Now:

* `AppConfig.minPasswordLength` is `8` (matching the backend).
* `Validators.passwordIssue(value)` returns `tooShort`, `missingLetter`,
  `missingDigit`, or `null`; `Validators.isValidPassword` uses the same rule.
  Letter/digit matching uses Unicode property classes (`\p{L}`, `\p{Nd}`), so
  Arabic passwords are treated the same as Latin ones.
* Enforced in `Register`, `ChangePassword` use cases, `ForgotPasswordCubit`,
  and the forms `register_page.dart`, `forgot_password_page.dart`,
  `change_password_page.dart`, and the account-creation dialog in
  `accounts_page.dart`.
* `PasswordStrengthMeter` (`lib/core/utils/password_strength.dart`) returns
  `weak`, `fair`, `good`, `strong`; any policy violation is always `weak`.
* `PasswordStrengthIndicator` (`lib/core/widgets/password_strength_indicator.dart`)
  renders a four-segment meter with a localized label and semantics label,
  shown under new-password fields when text is entered.
* `auth.err.weak`, `users.v.password`, and the new `auth.passwordStrength.*`
  keys were updated/added in both `translations_en.dart` and
  `translations_ar.dart` (key and placeholder parity still enforced by
  `test/core/l10n_test.dart`).
* Backend docs/comments that still described the 6-character client policy
  were corrected (`Security.cs`, `Architecture_and_Audit.md`,
  `Flutter_Integration_Guide.md`, `PUBLISH_AND_FLUTTER_SETUP.md`).
* Tests: `test/core/password_policy_test.dart` (policy + meter, including
  Arabic input) and `test/widgets/password_strength_indicator_test.dart`
  (English/Arabic labels, bar counts, semantics).

### 5. CI and dependency automation

Template references: `.github/workflows/ci.yml`, `security.yml`, `cd.yml`,
`.github/dependabot.yml`, `.pre-commit-config.yaml`, `Makefile`.

* Added `Saleeb App/.github/workflows/flutter-checks.yml`: a CI job that runs
  `flutter analyze --no-pub lib` (infos fatal) and the full offline
  `flutter test --no-pub` suite (1223 tests; the 25 live-HTTP tests skip when
  `LIVE_*` defines are absent). It is intentionally not the template's full
  format/codegen/coverage pipeline: `dart format --set-exit-if-changed` still
  reports pre-existing formatting drift in legacy files, and the live suite
  needs the sibling backend, so it is run with
  `scripts/run_qa.ps1 -Live` / `scripts/run_qa.sh --live` (backend build/tests
  + Flutter gates + two passes against a throw-away seeded SQLite API). It
  assumes `Saleeb App` is its own repository root. It has not been executed on
  GitHub Actions from this workspace (the workspace is not a git repository);
  the same commands were run locally and are green. Full-repo
  `flutter analyze --no-pub` additionally reports 48 non-error style lints in
  15 QA test files (0 errors, 0 findings in `lib/`); see
  `docs/QA_TEST_PLAN.md`.
* Added `Saleeb App/.github/dependabot.yml`: weekly grouped pub minor/patch
  updates (major upgrades ignored), monthly GitHub Actions updates. No
  `automerge` label or template codegen grouping (none of those packages are
  used).
* Backend CI remains `Saleeb Backend/.github/workflows/ci.yml` (build/test
  on SQLite, API docs drift check, optional SQL Server job).
* Pre-commit hooks and the template Makefile were not copied: whole-repo format
  hooks still conflict with the existing formatting baseline, and Saleeb already
  has `scripts/` and `env/README.md` for local runs.
* Security/CD workflows were not copied: `cd.yml` assumes template signing and
  store secrets; `security.yml` (Gitleaks/dependency audit) is a reasonable
  future follow-up once the repository and secrets exist, but was not wired
  blind here.

### 6. Debug logging and global error handlers

Template references: `main_common.dart` handlers/startup logs,
`core/observability/logging/` (`LoggerService`, `LoggerProvider`,
`ConsoleLoggerProvider`), `app_bloc_observer.dart`, `logging_interceptor.dart`
and `PrettyDioLogger`.

Added in Saleeb-specific form (no Sentry/Firebase/Facebook SDKs):

* `logger: ^2.6.2` and `pretty_dio_logger: ^1.4.0` dependencies.
* `lib/core/logging/`: `LoggerService`/`LoggerServiceImpl`/`LoggerProvider`,
  `LogLevel`, `ConsoleLoggerProvider` (template `PrettyPrinter` timestamp +
  colors, printed via `debugPrint`, gated on `kDebugMode &&
  AppConfig.enableLogging`, ordinary lines skip logger-internal stack frames)
  and `LogRedactor`.
* `LogRedactor` masks `Authorization`, cookies, password fields, access/refresh/
  id tokens, secrets and sensitive URL query/user-info credentials, and
  truncates bodies to 1000 characters; `ConsoleLoggerProvider` also runs
  messages, data and error objects through it as a final safety net.
* `lib/core/network/http_logging_interceptor.dart`: redacted ASCII-boxed
  request, response and error logs with timings and response headers/bodies.
  `DioClient.create(..., logger: ...)` installs it only when debug logging is
  enabled alongside a summary-only `PrettyDioLogger` (`error: false`, headers
  and bodies off, sensitive URLs filtered) so raw error bodies cannot leak.
* `lib/app/app_bloc_observer.dart`: lifecycle, event, transition and error logs
  (runtime types only; no state payloads).
* `bootstrap.dart` logs `[ENV]`, `[BOOT]`, `[API]` and `[ZONE]` and chains
  `FlutterError.onError` and `PlatformDispatcher.instance.onError`; `app.dart`
  logs `[LIFE]`. `ENABLE_LOGGING=false` disables debug output; release and
  profile builds stay silent.
* The logging stack is wired through `configureDependencies` and
  `LoggerService` registration; existing callers of `DioClient.create` without
  a logger are unchanged. No test files were modified: verified with
  `flutter analyze --no-pub lib` and the offline suite, plus an emulator run of
  the production flavor in debug mode.
* Follow-up fix bundled with this work: `EmptyState`/`ErrorState`
  (`lib/core/widgets/state_views.dart`) now compact and scroll inside bounded
  height slots instead of throwing a `RenderFlex` overflow, and fixed-height
  wrappers in community, profile, management, paged list and home pages became
  `minHeight` constraints.

## Reviewed and rejected (with reasons)

| Template item | Why it was not adopted |
|---|---|
| `build_runner`, `freezed`, `json_serializable`, `injectable` codegen, `retrofit`, `drift`, `hive`, `build.yaml`, `lib/gen/` | Saleeb uses hand-written immutable models, manual DI, and JSON mapping; adding codegen/build_runner would be a large migration with no product gain. |
| `dartz` / `Either` | Saleeb already has `Result<T>` and `Failure`; mixing two error models would hurt consistency. |
| ARB / `l10n.yaml` / `flutter gen-l10n` / `tools/validate_arb.dart` | Saleeb's l10n is a pair of Dart maps with `context.t('key')`; `test/core/l10n_test.dart` already enforces key and placeholder parity and checks used keys exist. |
| `raw_colors_test.dart` (ban raw `Colors.*`) | 213 `Colors.` occurrences already exist in 57 files; enforcing the ban now would fail the build. Migrating to `AppColors` tokens is a worthwhile follow-up, not a template drop-in. |
| get_it usage budget (template `layer_lint_test.dart`) | Saleeb intentionally resolves dependencies with the global `sl<>` in places; a template-specific getIt count budget does not map to this codebase. |
| `dart:io` ban outside platform services | Four existing files legitimately use `dart:io` (`core/media/media_viewer.dart`, `core/widgets/app_image.dart`, `features/reels/.../reels_page.dart`, `features/seasons/.../season_decorations.dart`); banning it now would break media/web-conditional code. |
| Connectivity / lifecycle / caching / prefetching / feature flags / events / GraphQL / microservices / external observability SDKs (Sentry, Firebase, Facebook) / image caching layers | Either unused by the Saleeb backend (no GraphQL or microservices) or already covered more simply (`WidgetsBindingObserver` in `app.dart`, `LocalStorage`, `DioClient`, `LoggerService`, feature `AsyncCubit`/`ContentAsync`, `WindowedListView`). Introducing template abstractions or third-party SDKs would be speculative; only the lightweight logging stack was adopted (section 6). |
| Connectivity-retry listener, error widgets, loading builders, pagination extras | Saleeb has its own `AsyncCubit`, `ContentAsync`, `EmptyState`, `failureView`, `PagedAsyncCubit`, `WindowedListView`; the retry logic lives in `RetryInterceptor` now. |
| Alchemist / golden test harness, `dart_test.yaml` golden tags | Requires a new dev dependency and baseline golden assets; not needed for the adopted items. |
| `rename_template.dart`, `optimize_assets.dart`, Makefile | Saleeb has its own flavor entry points, scripts and import tool (`tool/usfm_to_json.dart`); template-specific renaming/asset tooling does not apply. |
| `.pre-commit-config.yaml` | Whole-repo `dart format --set-exit-if-changed` still reports pre-existing formatting drift in legacy files; the analyzer gate plus the full offline test suite already run in CI, so hooks are not required. |
| `.github/workflows/cd.yml` | Depends on template Firebase/Play/App Store secrets and signing setup not present in this workspace. |
| `.github/workflows/security.yml` | Gitleaks action and dependency audit need repository setup/secrets; deferred and documented above rather than added untested. |
| `AGENTS.md`, `llms.txt`, `CHANGELOG.md`, `Gemfile`, `fastlane/`, `integration_test/` scaffolding | Template process/docs/infrastructure not required for this change set; Saleeb docs stay the source of truth. |

## Baseline cleanup and current QA status

* The analyzer baseline was cleaned up after the review: the three unreferenced
  legacy files that produced all `flutter analyze` errors
  (`lib/features/bible/data/mock_bible_repository.dart`,
  `lib/features/bible/presentation/pages/bible_page.dart`,
  `lib/features/chat/data/mock_chat_repository.dart`) were removed, 123 safe
  `dart fix --apply` edits were applied across 77 files, and the remaining 2
  warnings plus 56 info lints (including 49 `use_build_context_synchronously`)
  were fixed manually. `flutter analyze --no-pub lib` reports 0 errors,
  0 warnings and 0 infos.
* The previously failing tests were resolved: `test/features/agpeya_test.dart`
  was rewritten against the implemented Agpeya behavior (5/5 pass) and the
  `FloatingDraggable` drag hit-test was fixed
  (`test/widgets/floating_draggable_test.dart` passes). Full
  `flutter test --no-pub`: 1223 passed, 25 skipped (live tests without
  `LIVE_*` defines), 0 failed across 105 test files (85 offline + 20 live).
* QA expansion: repository contract suites (scripted `FakeApi` adapter over
  real Dio), cubit/bloc suites (`bloc_test` + `mocktail`), pure-rule and widget
  tests, plus 20 live-HTTP files (25 tests) run twice against a throw-away
  seeded SQLite API via `scripts/run_qa.ps1 -Live` / `run_qa.sh --live`.
  Production defects found and fixed are listed in `docs/QA_TEST_PLAN.md`
  (`RemoteAccountsRepository`, `RemoteMyAccountRepository`,
  `RemoteHotCampaignRepository`, `SessionDetailCubit`, `FloatingDraggable`,
  password policy alignment and safe-only retry). 59 comment-only stub files
  from the retired mock layer and the empty `lib/core/mock` directory were
  removed.
* Full-repo `flutter analyze --no-pub` still reports 48 non-error style lints
  across 15 QA test files (6 warnings, 42 info hints; 0 errors, 0 findings in
  `lib/`). The enforced analyzer gate is `flutter analyze --no-pub lib`; test
  sources are compiled and run by `flutter test`. See `docs/QA_TEST_PLAN.md`.
* `dart format --set-exit-if-changed` still reports pre-existing formatting
  drift in legacy files and is not enforced.

## Verification run for this work

* Backend: `dotnet build Saleeb.sln -c Release --nologo` succeeded with
  0 warnings / 0 errors; `dotnet test Saleeb.sln -c Release --no-build` passed
  227/227 (11 architecture + 84 unit + 132 integration) on SQLite;
  `node tools/generate-api-docs.mjs --check` passed (428 operations across
  36 areas).
* Flutter: `flutter analyze --no-pub lib` = No issues found; full offline
  `flutter test --no-pub` = 1223 passed, 25 skipped, 0 failed.
* `scripts/run_qa.ps1 -Live`: backend build/tests + Flutter gates + live HTTP
  suite twice (20 files, 25 tests per run) against a fresh temporary SQLite
  API on `127.0.0.1:5299`; both runs passed (25/25), exit code 0, and the API
  process, database and logs were cleaned up.
* Documentation: `README.md`, `CONTRIBUTING.md`, `docs/ARCHITECTURE.md`,
  `docs/API_INTEGRATION_STATUS.md`, `docs/QA_TEST_PLAN.md` and this review
  updated for the QA baseline and scripts. Backend README points to the QA
  script.
* Not run here: the GitHub Actions workflows on GitHub, Dependabot PRs, the
  SQL Server 2022 CI job, or any device/emulator build.
