# Firebase Cloud Messaging setup (Android/iOS)

The repository now contains the FCM client and backend sender, but **push delivery is not live until the app registrations and backend credentials below are configured and tested**. Firebase project/app identifiers were not available when this integration was added. Web push is intentionally not enabled (it requires a VAPID key and service worker).

## 1. Create/configure Firebase apps

1. Choose the production Firebase project and register the exact Android application ID(s) and iOS bundle ID(s) used by the Saleeb build flavors. Keep dev/staging and production Firebase projects separate where appropriate.
2. Enable Cloud Messaging. For iOS, upload an APNs authentication key in Firebase Console → Project Settings → Cloud Messaging, and enable Push Notifications for the Apple App ID and provisioning profiles. Background data delivery is not used by the current sender.
3. Make the Firebase native client configuration available to local builds and CI using a protected configuration/secret mechanism. Android needs the matching `google-services.json` and Google Services Gradle plugin; iOS needs the matching `GoogleService-Info.plist` included in the Runner target. The app initializes Firebase from those native resources. Do not add client files, generated Firebase option files, APNs keys, or service-account credentials to Git.
4. Add the iOS Push Notifications capability in Xcode and verify the signed archive contains the appropriate `aps-environment` entitlement. The value is controlled by the signing profile; do not hard-code it in a shared entitlement file.
5. On Android 13+, allow the runtime notification permission prompt. The app requests it only when the user presses **Enable device notifications** in Settings.

## 2. Configure backend credentials

Use the same Firebase project as the mobile builds. The backend supports either:

- Google Application Default Credentials (recommended on Google Cloud/Cloud Run), plus `Firebase__ProjectId`; or
- a secret-managed service-account JSON string in `Firebase__ServiceAccountJson`, plus `Firebase__ProjectId`.

Example local environment (do not paste real credentials into source-controlled settings):

```bash
Firebase__ProjectId=your-firebase-project-id
# Optional outside Google Cloud; inject from a secret manager, not a checked-in file:
Firebase__ServiceAccountJson='{"type":"service_account", ...}'
```

Grant the runtime identity only the Firebase Cloud Messaging permissions it needs. Rotate/revoke credentials through Google Cloud if exposed. The backend does not log message bodies or device tokens.

## 3. Client/API behavior

- An authenticated session observes FCM token refreshes and upserts the current token through the authenticated `PUT /api/v1/notifications/device-token` endpoint.
- When notification permission is already allowed, the app re-syncs its current token after sign-in/app restore. Logout best-effort removes the token via the authenticated `POST /api/v1/notifications/device-token/remove` JSON endpoint (the older query-string DELETE route remains for compatibility); the API only removes a token owned by the current user. An offline logout does not block the user from signing out.
- Foreground messages refresh the in-app notification inbox and show an in-app banner. Background notification messages are displayed by the OS; warm/cold taps pass the payload's `link` through the app's deep-link parser and router.
- Each notification persist writes an inbox row and a durable `PushOutboxMessages` row in the same transaction; request paths never call FCM. `PushOutboxWorker`/`PushOutboxDispatcher` claims batches with row-level locks, groups identical payloads, sends through `FirebasePushSender`, retries transient failures with exponential backoff, marks permanent failures `dead` after `PushOutbox__MaxAttempts`, skips users without enabled tokens, and exposes counters (`saleeb.push_outbox.*`). Localized `titleEn`/`bodyEn` travel as FCM data alongside the Arabic `title`/`body`. Provider failures do not undo the saved in-app notification.
- A backend worker creates a bilingual `birthday` inbox notification (plus outbox push) for every active account with a matching `User.BirthDate`, using the `Africa/Cairo` calendar date. February 29 birthdays are observed on February 28 in non-leap years. Birthday, football-results and hot-campaign workers coordinate through database worker leases; the push outbox is safe to run on every replica. Auth-state cache, rate limiters and wheel locks remain process-local, so keep one API replica until shared stores are provisioned (production `Deployment:ReplicaCount` stays fail-closed at 1).

## 4. Validate before release

1. Run `flutter pub get` in `Saleeb App` and commit the resulting lockfile changes with the dependency update.
2. Build Android and iOS with the correct per-flavor Firebase resources and signing capabilities. Verify no Firebase credential or config file was accidentally included in Git.
3. Install on physical Android and iOS devices. Accept permission, sign in, confirm the token is registered without exposing it in logs, and send a test notification through the backend with each app foregrounded, backgrounded, and terminated. Test notification taps into an allowed in-app route, token refresh, denied permission, sign-out, and a second account on the same device.
4. Confirm an invalid/unregistered token becomes disabled and that a Firebase outage leaves the in-app inbox and originating domain action successful. Check backend logs for batch counts/errors only.
5. Verify iOS APNs credentials, Android notification permission/channel behavior, and release signing in each actual deployment environment. Do not declare FCM live based only on a successful compile or Firebase Console test.
