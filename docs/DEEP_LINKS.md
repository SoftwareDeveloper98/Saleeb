# Deep links

Every meaningful screen has a URL (see `lib/app/app_routes.dart`). The same path works as:

* Web / PWA: `https://<your-domain>/shared/events/EV-01`
* Custom scheme (no domain needed): `osrety://open/shared/events/EV-01` (legacy `saleeb://` links are still accepted)
* Android App Links and iOS Universal Links for `https://<your-domain>/...`

Examples: `/shared/community/post/<id>`, `/shared/chat/<id>`, `/shared/reels/<id>`, `/shared/bible/JHN/3`, `/shared/agpeya/prime`, `/shared/events/<id>`, `/shared/shop/<id>`, `/shared/redemptions/<id>`, `/shared/profile/<id>`, `/staff/students/<id>`.

## Behaviour
* **Cold start / signed out:** the target is kept in `?from=`; after login the user lands on it.
* **Wrong role:** `RouteGuard` sends the user to their home instead (students never reach `/servant` or `/staff`; `/staff/*` also needs the matching `Permission`).
* **Notifications:** a notification with a `link` opens that path when tapped.
* The "copy link" buttons build links with `DeepLinks.web(path)` (`--dart-define=WEB_BASE_URL=https://your.domain`).

## What YOU must do for verified links (needs a real domain)
1. Build with `--dart-define=WEB_HOST=your.domain --dart-define=WEB_BASE_URL=https://your.domain`.
2. **Android:** fill `web/.well-known/assetlinks.json` with the SHA-256 of your release keystore and serve it at `https://your.domain/.well-known/assetlinks.json`. Verify with `adb shell pm get-app-links com.saleeb.app`.
3. **iOS:** replace `REPLACE_TEAMID` in `web/.well-known/apple-app-site-association`, serve it without extension as `application/json`, and change `applinks:saleeb.app` in `ios/Runner/Runner.entitlements`. A free Apple developer team cannot use Associated Domains: remove `CODE_SIGN_ENTITLEMENTS` from the Runner target in Xcode in that case.
4. Domain verification cannot be tested without the real domain; the branded `osrety://open/...` scheme works immediately; the app also accepts the legacy `saleeb://` scheme.
