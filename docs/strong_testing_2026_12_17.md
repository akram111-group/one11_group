# Comprehensive regression — 17 December 2026

Branch: `feature/design`. This run verifies the current local changes, including
the contact/PIN digit-normalization fixes and retained-navigation rotation tests.
Existing uncommitted work was preserved. No commit or push was requested.

## Host checks

| Check | Fresh result |
| --- | --- |
| Full unit/widget/behaviour suite with coverage | **3,047 passed**, zero failures; includes the two new report-size regressions |
| Static analysis | No issues |
| Formatting after excluding generator output | 431 files checked; no changes needed after formatting one Services widget and the new test/driver code |
| Git whitespace | Passed |
| Raster assets | All 54 decode and pass image integrity verification |
| SVG assets | All 353 parse successfully |
| Font assets | All 25 have valid font headers; nine documented Poppins/Inter files match their recorded sizes and SHA-256 hashes |
| Localisation | English/Arabic have the same 462 message keys and matching interpolation names/placeholder declarations |
| Native configuration | dev/stg/prod Firebase bundle/package identifiers match; iOS schemes select their correct Debug/Profile/Release configurations; native plist/manifests parse |
| Feature scaffolding | Ten layer folders created in a disposable project; duplicate and invalid/path-traversal names rejected without altering files |
| Setup scripts | Five shell scripts pass syntax checking; the iOS flavor Ruby script passes syntax checking |

The suite includes English/Arabic, light/dark themes, small phones, landscape,
tablets, enlarged text, keyboard and safe-area handling, retained tabs during
rotation, validation, fixture success/error/retry paths, request races, session
scoping/logout and real loopback HTTP transport. These are automated checks of
the implemented behaviours, not live backend acceptance tests.

## Coverage

The final coverage run recorded **12,217 / 12,921 executable lines (94.55%)** in
instrumented handwritten sources after excluding generated models, forms,
routes, injection, localisation, asset declarations and Firebase options.
Instrumented feature code is **95.68%**; shared core is **85.41%**.
Including generated sources, the report records **14,466 / 15,316 (94.45%)**.
Files absent from the LCOV report are not included in these denominators. Line
coverage does not establish complete branch coverage or working live services.

The initial formatting scan also flagged generator-produced `.gform.dart` files;
those were left to their generators. The only application-code change in this
testing pass is whitespace in `service_catalogue_grid.dart`.

Twenty-six files named `.png` contain valid JPEG data. Both image integrity and
full decoding passed; the assets were preserved rather than re-encoded.

## Native testing

The first iPhone 16 Pro run was interrupted when another project became active
on that simulator. It is not counted as a successful run. The complete feature
suite was restarted on the separate iPhone 16 Pro Max / iOS 18.6 simulator.

The production-flavor Android ARM64 release build passed with Firebase enabled:
`app-prod-release.apk`, **28,845,174 bytes**. ZIP integrity passed; all 25 bundled
font files, both translation files and the Poppins/Inter licences match their
source assets byte-for-byte. This APK uses the existing debug signing setup.

The production iOS ARM64 release build also passed with Firebase enabled and
codesigning disabled: `build/ios/iphoneos/Runner.app`, reported **36.5 MB**.
The production bundle identifier matches its bundled Firebase configuration;
all 25 font files and both translations match source assets. This verifies
device-target release compilation, not signed installation or distribution.

All **26 native feature flows passed** on iPhone 16 Pro Max / iOS 18.6. The driver
exported **140 fresh screenshots**; all 140
pass PNG integrity verification. A visual spot-check of Arabic/dark Home,
Personal Details, Suggestion and PIN captures found no new clipping or layout
failure. This is not a fresh pixel-by-pixel Figma comparison of every screen.

The native platform-service retry **passed** on the same simulator using normal
startup with Firebase enabled. It verified the dev package/Firebase pairing,
English/Arabic and light/dark preference persistence after reconstructing the
root app/dependencies, and a real keychain write/read/delete with a temporary
key. Biometric support and notification authorization were queried without
authentication or permission prompts. Preferences were restored and the
temporary key removed. OS process-kill/relaunch persistence and physical-device
authentication/push delivery were not tested.

### Screenshot driver correction

After all feature tests and screenshot exports passed, the original driver exited
with an error while writing `build/integration_response_data.json`: the SDK's
default callback embeds every screenshot byte again in pretty-printed JSON.
Its default RPC command log also retained the image payloads. These duplicated
outputs exhausted the Mac's free disk space. The following platform-service
build was also interrupted by lack of disk space; neither failed command is
counted as a clean pass.

The driver now disables RPC payload-file logging, exports PNGs as before, and
saves screenshot names/byte counts in the JSON report. Failure responses use
the same compact reporting path. `flutter_driver` is now an explicit SDK dev
dependency; its version is unchanged. Static analysis passes after the change.
Only stale generated Flutter build-cache directories older than 24 hours were
removed to recover space; sources, assets and screenshot/test evidence were kept.

Two new host regression tests pass: a 1 MiB screenshot produces a report under
256 bytes, retaining its name/size and unrelated timing data without mutating
the original response; responses without screenshots also remain valid.
The full feature-driver retry verifies the real export/report path.

The corrected full rerun **passed all 26 feature flows and exited with code 0**.
Its JSON report is **13,087 bytes**, contains 140 screenshot records and omits
image payloads. All 140 exported PNGs match the report's byte counts and pass
integrity checks. The RPC payload log stayed empty. No new application behaviour
failure was found. Final analysis is clean and the final full host suite passes
all 3,047 tests.

The normal Firebase-enabled dev simulator build also passed; it is restored on
the test simulator after the audit rather than leaving the integration runner
installed.

## Evidence and reproduction

Final logs, asset/coverage summaries, LCOV data and the compact native report are
copied to the ignored `tmp/strong-testing-2026-12-17/` directory. Working logs also
remain under `/private/tmp/one11-dec17-*`; coverage is in the ignored
`coverage/lcov.info`. Native feature screenshots are exported to the ignored
`output/app-audit/ios/` by the existing driver.

```sh
flutter analyze
flutter test --coverage --reporter expanded
flutter drive --driver=test_driver/app_design_audit.dart \
  --target=integration_test/app_design_audit_test.dart --flavor dev \
  --dart-define=FIREBASE_ENABLED=false -d <simulator-id>
flutter build apk --release --flavor prod --target-platform android-arm64 \
  --dart-define=FIREBASE_ENABLED=true --target lib/main.dart
flutter build ios --release --no-codesign --flavor prod \
  --dart-define=FIREBASE_ENABLED=true --target lib/main.dart
flutter test integration_test/app_foundation_test.dart --flavor dev \
  --dart-define=FIREBASE_ENABLED=true --dart-define=EXPECTED_FLAVOR=dev \
  -d <simulator-id>
```

## Remaining release limits

See `app_review_2026_12_17.md` for incomplete destinations and integrations. No
physical Android or iPhone was available for this run. Production Android still
uses debug signing; APNs entitlements/distribution setup and live backend,
payment, UAE PASS and submission flows require their separate release work.
No real payment, application submission or message to another person is part
of this regression.
