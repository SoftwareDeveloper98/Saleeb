# In-app diagnostics

Saleeb integrates `talker_flutter` and `talker_dio_logger` through a single
session-scoped Talker history. In debug builds with `ENABLE_LOGGING` enabled,
authenticated users can open
**Settings → Diagnostics** (or navigate to `/debug/diagnostics`) to search and
filter logs, inspect errors, copy entries, clear history, and share/export the
log file.

## What is captured

- Dio request, response, and error events (including the existing detailed
  request/response logger output).
- Uncaught Flutter framework errors, platform/async errors, and guarded-zone
  errors routed through the existing bootstrap handlers.
- Existing structured app logs and BLoC lifecycle/error logs.

The history is in-memory only and capped at 500 entries; it is not persisted or
sent to a telemetry service. Diagnostics UI and Talker history forwarding are
disabled outside debug builds. Release builds retain the existing silent
logging behavior.

## Redaction and sharing

Dio payload details continue through `LogRedactor`. Authorization and other
credential fields, passwords, tokens, National IDs, email addresses, phone
numbers, sensitive URL query parameters, and long payloads are masked or
truncated. Talker's Dio interceptor intentionally omits request/error bodies
and headers and sanitizes response data before storing it. Requests whose URL
contains credentials are excluded from Talker's raw HTTP event records; the
existing redacting interceptor still records a sanitized version.

Users should still review exported diagnostics before sharing: error messages,
URLs, or future custom log statements can contain context that is not
recognizable as a sensitive field. On Android/iOS the package opens the native
share sheet; on Web it downloads a text log file through the browser.

## Platforms

The integration uses Flutter/Dart APIs and Talker's conditional web download
implementation. It targets Android, iOS, and Web; no platform-specific native
setup is required beyond the standard Flutter plugin installation produced by
`flutter pub get`.
