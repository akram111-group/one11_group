# Shared services and activation requirements

All services are registered lazily through Injectable. Resolve them through GetIt
when the feature needs them. Construction does not prompt for permissions or make
backend requests. Firebase remains opt-in through `FIREBASE_ENABLED=true`.

| Service | Prepared behavior | Feature/deployment configuration |
| --- | --- | --- |
| AppSettings | Saved language and light/dark/system selection, visible Settings screen | Add future user preferences here |
| AppInfo | Lazy package version/build information | Supplied by release build metadata |
| TokenStorage / AuthCubit | Secure tokens, restore/sign-in/sign-out, ordered writes | Real auth payload mapping, login/refresh/revocation endpoints |
| AuthInterceptor / AuthGuard | Scoped credentials, typed unauthorized handling, route access checks | Attach guards and implement login redirects when routes exist |
| MediaPickerUtils | Image camera/gallery selection, single/multiple files, Android lost-image recovery | Feature allowed extensions, upload endpoints and per-feature limits |
| FileUtils | Stream multipart uploads, enforce a 10 MB shared limit | Adjust limit to actual API rules; validate on server |
| LauncherUtils | External HTTP(S), email, phone links | Features supply real destinations |
| AppShareUtils | Native text share with iPad anchor | Call with the initiating widget's live context |
| BiometricUtils | Availability check, explicit biometric-only prompt/cancel | Local unlock policy and localized reason; server auth remains separate |
| AppLinksUtils | Initial link and link stream | Real One11 URL schemes/domains and typed route mapping |
| FirebaseMessagingService | Permission request, FCM token/refresh, initial/foreground/opened messages | APNs credentials/capability, backend device registration, notification routing |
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

## Activate notifications when the feature is implemented

1. Enable Firebase for the actual run and use its matching One11 flavor config.
2. Enable Push Notifications in the Apple app identifier/provisioning and Runner
   signing capabilities. Configure the correct aps-environment entitlement for
   the signing environment and upload the APNs key to the existing Firebase project.
3. Add Background Modes / Remote notifications only if background delivery is
   required. Implement a top-level entry-point background handler that initializes
   the matching Firebase flavor before using Firebase APIs.
4. Ask permission in a user-initiated flow through FirebaseMessagingService. On
   Apple platforms, wait for an APNs token before requesting the FCM token.
5. Register/update/revoke device tokens with real backend endpoints. Subscribe to
   tokenRefresh and cancel subscriptions with the owning service/bloc.
6. Allowlist notification payloads and map them to typed routes. Foreground messages
   are exposed as a stream; the feature decides whether to show an in-app banner.
7. Web push additionally needs a VAPID key, worker, and web Firebase options.

No APNs entitlement, payment configuration, notification action, or background
handler is guessed from the reference app's identifiers.

## Activate links when One11 URLs are known

Configure verified Android intent filters and domain assetlinks.json; configure
iOS URL schemes or Associated Domains plus apple-app-site-association for the real
host. Construct AppLinksUtils early in startup, read initialLink, then subscribe to
links. Validate scheme/host/path and authentication before navigating. Do not route
arbitrary received paths or open untrusted fallback webviews. Add feature tests for
cold/warm starts and duplicate delivery.

## Deployment inputs still required

Real API endpoints/contracts, Apple/Android release signing, APNs keys, verified
link hosts, release launcher/splash artwork, and a chosen Arabic brand font remain
project-specific inputs. Payment gateways, location, NFC, document scanning, and
identity verification are feature-specific integrations; add their SDKs and
permissions when their requirements and provider credentials exist.
