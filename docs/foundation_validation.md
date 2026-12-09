# Foundation validation

Date: 2026-12-08. These results describe the current starter app, not future
feature flows or store-distribution readiness.

## Results

| Check | Result | Scope |
| --- | --- | --- |
| `flutter analyze` | Passed | No issues |
| Host unit/widget suite | Passed | 45 tests, zero failures |
| Android dev/stg/prod debug | Passed | Normal `lib/main.dart`, Firebase enabled; correct package IDs |
| Android prod release | Passed | Compiled and installed/launched on Samsung Galaxy A33, outside the debugger |
| iOS dev/stg/prod simulator | Passed | Correct bundle IDs and matching bundled Firebase configuration |
| iOS prod release | Passed, unsigned | Compiled for iPhone; signing and physical-device launch not verified |
| Samsung dev integration | Passed | Normal startup, Settings UI, real preference persistence, secure storage, native service queries |
| iPhone 16 Pro / iOS 18.6 simulator integration | Passed | Same checks, including real simulator keychain storage |
| Local HTTP transport | Passed | Success, HTTP 503, timeout/retry, cancellation, unreachable endpoint |
| Feature-folder generator | Passed | Ten layer folders, duplicate protection, invalid/path-traversal names rejected |
| Crashlytics SDK diagnostic | Recorded | Intentional dev-only nonfatal event accepted and enqueued; transport queue subsequently empty |
| Crashlytics cloud receipt | Not independently verified | Shared API read quota exceeded; project-quota read then returned API-disabled |

## Coverage

- English and Arabic, RTL, saved language and light/dark theme changes.
- Home and Settings at 320x568, 393x852, and 852x393, with 1x and 2x text scale.
- Settings restored after reconstructing the root app and dependencies using real
  platform preferences. This is not an OS process-kill/relaunch persistence test.
- Real secure-storage write/read/delete with a unique temporary test key.
- Biometric availability and notification authorization status, without requesting
  permissions or starting authentication prompts.
- Session restoration, logout, corrupt/expired tokens, credential scoping, and
  stale unauthorized responses in the existing host tests.
- Request races, pagination, refresh/retry behavior, parsing, upload limits, and
  loading-button state.

The device test restores its original language/theme preferences and removes its
temporary secure-storage key. The normal dev app was restored on the Samsung
after the intentional Crashlytics diagnostic, and diagnostic logging was reset.
The Android production release-mode build remains installed separately.

## Items still requiring configuration or separate validation

1. All three API URLs are placeholders. Real backend connectivity, API contracts,
   sign-in/refresh/revocation and cross-environment data separation cannot yet be
   verified. Local HTTP and mock-session tests are not backend acceptance tests.
2. Firebase app registrations differ by flavor, but all use project
   `divine-tempo-442206-d6`. This does not establish project-level data isolation.
3. Android production release currently uses the Android Debug certificate.
   Distribution signing is not ready.
4. The checked-in iOS entitlements do not contain `aps-environment`. Signed
   physical-device APNs delivery, distribution provisioning and notification-tap
   routing remain to be checked. No physical iPhone was connected for this run.
5. Camera/file-picker allowed/denied/cancelled interactions, biometric
   authentication, and notification permission-request/denial flows were not
   exercised. Native availability queries are a narrower check.
6. Crashlytics event `ONE11_FOUNDATION_NONFATAL_20261208` was intentionally recorded
   in the dev app. Check its appearance in the Firebase console; a drained local
   queue is not proof of cloud ingestion. No fatal crash was forced.

## Build observations

- An initial release build after switching modes with `--no-pub` retained a
  test-only plugin registration. Cleaning generated output and allowing the
  normal dependency/plugin refresh resolved it. The final release build passed.
- iOS builds initially exhausted available disk space. Cleaning only regenerable
  Flutter build/cache output allowed all simulator builds and the unsigned
  release compilation to pass.
- Firebase plugins currently emit a future Kotlin Gradle migration warning.
  Existing dependency pins were retained; no production app behavior was changed.

## Repeat the checks

```sh
flutter analyze
flutter test

flutter test integration_test/app_foundation_test.dart --flavor dev \
  --dart-define=FIREBASE_ENABLED=true --dart-define=EXPECTED_FLAVOR=dev \
  -d <device-id>

flutter build apk --release --flavor prod \
  --dart-define=FIREBASE_ENABLED=true --target lib/main.dart

flutter build ios --simulator --debug --flavor dev \
  --dart-define=FIREBASE_ENABLED=true --target lib/main.dart

flutter build ios --release --no-codesign --flavor prod \
  --dart-define=FIREBASE_ENABLED=true --target lib/main.dart
```

Repeat the simulator build for `stg` and `prod`. The optional
`SEND_CRASHLYTICS_TEST=true` integration-test define sends an intentional nonfatal
event and is restricted to the dev flavor; leave it off for routine checks.
