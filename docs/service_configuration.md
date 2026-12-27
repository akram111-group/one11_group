# Shared services and activation requirements

All services are registered lazily through Injectable. Resolve them through GetIt
when the feature needs them. Construction does not prompt for permissions or make
backend requests. Firebase remains opt-in through `FIREBASE_ENABLED=true`.

| Service | Prepared behavior | Feature/deployment configuration |
| --- | --- | --- |
| SettingsBloc and AppSettings | Saved language and light/dark/system selection, visible Settings screen | Add future user preferences here |
| AppInfo | Lazy package version/build information | Supplied by release build metadata |
| TokenStorage / AuthBloc | Secure tokens, restore/sign-in/sign-out, ordered writes | Real auth payload mapping, login/refresh/revocation endpoints |
| AuthInterceptor / AuthGuard | Scoped credentials, typed unauthorized handling, route access checks | Attach guards and implement login redirects when routes exist |
| MediaPickerUtils | Image camera/gallery selection, single/multiple files, Android lost-image recovery | Feature allowed extensions, upload endpoints and per-feature limits |
| FileUtils | Stream multipart uploads, enforce a 10 MB shared limit | Adjust limit to actual API rules; validate on server |
| LauncherUtils | External HTTP(S), email, phone links | Features supply real destinations |
| AppShareUtils | Native text share with iPad anchor | Call with the initiating widget's live context |
| BiometricUtils | Availability check, explicit biometric-only prompt/cancel | Local unlock policy and localized reason; server auth remains separate |
| AppLinksUtils | Initial link and link stream | Real One11 URL schemes/domains and typed route mapping |
| FirebaseMessagingService | Permission request, FCM token/refresh, initial/foreground/opened messages | Dev account opt-in, token updates and inbox routing. Apple signing and APNs credentials still need verification. |
| FeatureFlags | Safe defaults, cached remote config, explicit fetch with bounded timeouts | Actual Firebase flag keys and defaults |
| BaseNetworkImage | Cached remote images with loading/error placeholders | Valid image URLs; sensitive/private images need a dedicated cache/auth policy |

## Native configuration already applied

Android uses FlutterFragmentActivity, AppCompat launch themes, INTERNET,
USE_BIOMETRIC, and POST_NOTIFICATIONS declarations. Camera/gallery pickers manage
their own user-initiated permissions; broad storage permissions are not added.
Android automatic app backup is disabled as recommended by secure-storage's setup.

The iOS runner has camera, photo-library and Face ID usage descriptions, English
and Arabic localizations, and shared secure-storage entitlements for every flavor.
The flavor setup script preserves these settings. Built-in Flutter deep-link
handling is disabled on Android/iOS so app_links can own native incoming links.

macOS includes outgoing network, user-selected file read, and default keychain
entitlements. Firebase options currently cover Android/iOS. Platform plugins have
different desktop/web support; check availability before offering native-only UI.

## Development notifications

Run `flutter run --flavor dev --dart-define=FIREBASE_ENABLED=true` on Android or
iOS. Push integration requires the development flavor and the `group-bd58e`
Firebase project. Automatic Crashlytics collection is disabled in the Android
dev debug manifest. The local tests use simulated messaging and HTTP responses.

- Sign in and turn on **Account → Notifications** to request permission.
  The switch turns on after the server confirms the device registration.
  On iOS the app waits for the APNs token before requesting an FCM token.
- Registration and token refresh use `POST chat/device-tokens/register`.
  Disabling or signing out calls `POST chat/device-tokens/remove`. Offline logout
  attempts to invalidate the SDK token locally. The app saves the installation
  ID and consenting account ID in preferences. The SDK manages the token.
- A biometric lock keeps the device registration. After unlock the app checks
  the account and notification permission before restoring access to the inbox.
- If the token changes during registration, the app registers the newest value.
  A temporary network or server failure preserves an existing opt-in. The app
  retries with the current SDK token the next time it returns to the foreground.
- A failed opt-in may send a stage, platform and optional HTTP status to
  `POST chat/device-tokens/diagnostic`. Diagnostics omit tokens and exception text.
- The Account bell reads `GET notifications/unread-count` for the current
  session even when push alerts are disabled. The count represents the general
  inbox. Pull to refresh, returning to the foreground and receiving a non-chat
  message refresh it. The iOS dev app syncs its badge when enabled. Android
  supplies the count on local alerts where the launcher supports it. For
  system-rendered pushes set the platform badge or notification count on the
  sender. Exact Android launcher counts depend on the device.
- Latest uses `GET notifications?page=…`. Grouped uses
  `GET notifications/grouped?page=…` for Owner, Manager, Admin and Accounts.
  Opening an unread item or pressing its checkmark calls
  `GET notifications/mark-as-read?notification_id=…`. This GET changes state.
  Listing, receiving and refreshing do not mark items read.
- The full-screen general inbox displays four items per local page. All and
  Unread filter the records returned by the API. Previous and Next reuse loaded
  records and fetch older pages on demand. The top menu opens the other feeds.
  Mark all read applies only to the general inbox. It fetches remaining pages
  and calls the individual read endpoint for each unread UUID in sequence.
  A failed update stops the operation. Confirmed rows stay read and retry skips
  those rows. The push toggle uses the same account setting as the Account page.
- Assigned loads `GET assigned-notifications`. Its read action uses
  `POST assigned-notifications/{id}/read`. The response determines which
  notices are visible. Recipient contact details and external links are ignored.
- Community checks joined IDs through `GET user-community/browse`, defaults
  to a joined active community and loads pages from
  `GET user-community/notifications` with `social_community_id`. The read and
  like buttons use `POST user-community/notifications/{id}/read` and
  `POST user-community/notifications/{id}/like`. Likes are toggles. The app
  waits for the server and does not automatically replay a failed toggle.
- For direct navigation include a positive numeric `application_id` or
  `appointment_id` in FCM data. Applications use the guarded client detail route.
  Appointments open a read-only detail sheet after the ID is matched against
  the authorized calendar. For a community announcement send
  `community_notification_id` and `social_community_id`. For an assigned or
  general notice send the corresponding UUID as `assigned_notification_id`
  or `notification_id`. The inbox highlights matching records. An automatic
  lookup reads up to five pages, then offers manual pagination. Unknown
  messages open Latest. The app ignores arbitrary payload URLs.
- Chat retains the read-only first page of `GET chat/notifications`. Chat
  access and delivery require `chat.access`.
- Use an FCM `notification` with `title` and `body` for visible alerts. Send
  chat context as string values in `data`, for example `type=chat` and
  `conversation_id`. Never put private document or account details in previews.
- In the foreground the app displays one native local notification. In the
  background or after normal process termination, the OS displays the remote
  alert. The background handler skips these messages to prevent duplicates.
  Data-only messages carrying `title` or `body` can also show a local alert
  if the OS delivers them. Empty data and silent sync messages stay silent.
- Android uses the high-importance `one11_alerts` channel. Omit channel and icon
  overrides to use the manifest defaults. The monochrome 111 mark is the small
  icon. Local alerts also use the color logo as a large icon. iOS uses the
  development app icon. OS settings, force-stop and background restrictions
  can suppress delivery. Reopen the app after force-stop.
- For an additional color image on Android alerts rendered by FCM, host
  [the logo PNG](../android/app/src/dev/res/drawable-nodpi/one11_logo.png)
  on an approved public HTTPS URL and send it as `message.android.notification.image`
  in the HTTP v1 payload. This is optional. Keep the standard `notification`
  payload for reliable visible alerts. See the
  [Firebase image payload example](https://firebase.google.com/docs/cloud-messaging/customize-messages/cross-platform).
- The dev iOS target includes a development push entitlement. Verify that the
  development profile supports Push Notifications and that Firebase has the
  correct APNs key before testing on an iPhone.

Run `flutter test test/push_notifications_test.dart` for local checks.

## Activate links when One11 URLs are known

Configure verified Android intent filters and domain assetlinks.json; configure
iOS URL schemes or Associated Domains plus apple-app-site-association for the real
host. Construct AppLinksUtils early in startup, read initialLink, then subscribe to
links. Validate scheme/host/path and authentication before navigating. Do not route
arbitrary received paths or open untrusted fallback webviews. Add feature tests for
cold/warm starts and duplicate delivery.

## Deployment inputs still required

Real API endpoints/contracts, Apple/Android release signing, APNs keys, verified
link hosts and release launcher/splash artwork remain
project-specific inputs. Payment gateways, location, NFC, document scanning, and
identity verification are feature-specific integrations; add their SDKs and
permissions when their requirements and provider credentials exist.
