# Settings and More

> **Status legend** — ✅ implemented in this repository · 🟡 mock only (works, but data lives on the device) · 🧭 PROPOSED (not implemented anywhere; a contract suggestion for the future backend). No backend exists yet; every endpoint below is **PROPOSED**.

## 1. Overview

Settings (language, theme, about, **replay tours**) and the 'More' menu.

**Implemented:** language switch (ar/en, RTL/LTR), about, replay tours entry.  
**Planned / not implemented:** notification preferences, account deletion (🧭).

## 2. User flow

More → Settings → Language / About / Replay tours.

## 3. Architecture

Clean-architecture slice: `domain/` (entities + repository interface) → `data/` (mock implementation) → `presentation/` (cubits/pages). Dependencies are wired in `lib/app/injection_container.dart`.

```
lib/features/settings/
  presentation/pages/more_pages.dart
```

## 4. Data models

No domain models (uses `core/l10n` and the tours feature).

## 5. JSON examples

This feature has no JSON seed of its own; its data comes from other features (see section 8).

## 6. Backend API contract (all PROPOSED)

Base path `/api/v1`, JSON bodies, `Authorization: Bearer <jwt>`, errors as `{ "error": { "code": "…", "messageKey": "…" } }` (the `messageKey` maps to an existing translation key).

| Method | Path | Purpose | Auth / permission |
|---|---|---|---|
| PATCH | `/me/settings` | language/notification preferences (optional) | signed-in |

## 7. Backend implementation guide

Settings can stay local; store only what must follow the user across devices.

## 8. Current mock implementation

Local storage.

## 9. Production integration guide

Optional: sync preferences.

## 10. Testing

`test/core/l10n_test.dart` covers translation parity.
