# One11 Group

Flutter starter following the architecture of `mutant_biometrics`.

## Setup

```sh
./scripts/project_setup.sh
flutter run --flavor dev
```

Set real API URLs in `env/dev.env`, `env/staging.env`, and `env/prod.env`.
These local files are ignored; `env/example.env` documents the expected variables.
Regenerate after changing configuration, models, routes, injectable classes, or assets:

```sh
./scripts/generate.sh
```

## Firebase

If Firebase reports invalid credentials, run `./scripts/firebase_cli.sh login --reauth` first.

Development uses **111Group** (`group-bd58e`, project number `1008179026250`).
Staging and production still use **One11 Group** (`divine-tempo-442206-d6`).
The Firebase CLI default remains the latter. Use explicit `--project group-bd58e`
when inspecting development registrations.
Android and iOS use `com.mutanttech.one11group`, with `.dev` / `.stg` suffixes.
The setup script reads `scripts/firebase.env` when present, otherwise
`scripts/firebase.env.example`. If you have an older local override, check
`DEV_FIREBASE_PROJECT` before regenerating. Running the setup script without
`--dry-run` regenerates **all three flavors**.

```sh
./scripts/firebase_setup.sh --dry-run
flutter run --flavor dev --dart-define=FIREBASE_ENABLED=true
```

Requires Firebase CLI login, FlutterFire CLI, and the Ruby `xcodeproj` gem.
Install missing tools with `npm install -g firebase-tools`,
`dart pub global activate flutterfire_cli 1.4.0`, and `gem install xcodeproj --user-install`.
`scripts/firebase_cli.sh` uses Node 22 via npx when the host runs Node 25.
Firebase options are generated per flavor by FlutterFire.
The app runs with Firebase disabled until `FIREBASE_ENABLED=true` is supplied.
Firebase setup covers Android/iOS; web and desktop Firebase configuration is not included.

## Structure

```text
lib/
  main.dart
  injection.dart
  injectable_module.dart
  src/app.dart
  core/
    data/{models,utils}
    domain/{entities,repositories,utils}
    presentation/{blocs,routes,screens,ui-models,widgets}
    theme/
    utils/{ext,forms,firebase_generated,assets_generated}
  features/home/
    data/{models,datasources/remote,repositories}
    domain/{entities,repositories}
    presentation/{blocs,screens,ui-models,widgets}
  gen/localizations_generated/
assets/{translations,fonts,icons,placeholder_images}/
env/
scripts/
docs/
```

Uses GetIt/Injectable, AutoRoute, Bloc, Dio/Retrofit, Freezed 3/JSON,
Reactive Forms, Envied, FlutterGen, ScreenUtil, and `intl_utils` (English/Arabic).
Keep feature code inside its data, domain, and presentation layers.
Declare factory-based Freezed models `abstract class` or `sealed class`.
API JSON uses snake_case via `build.yaml`.

Android flavors and shared iOS schemes are `dev`, `stg`, and `prod`.
iOS configurations are Debug/Profile/Release for each flavor.

```sh
flutter analyze
flutter test
```

Device foundation checks use the real Firebase configuration, platform storage,
and Settings UI. Run them on a connected Android device or an iOS simulator:

```sh
flutter test integration_test/app_foundation_test.dart --flavor dev \
  --dart-define=FIREBASE_ENABLED=true --dart-define=EXPECTED_FLAVOR=dev \
  -d <device-id>
```

The device check restores language/theme preferences and deletes its temporary
secure-storage key. It reads notification and biometric availability without
requesting permissions or starting biometric authentication. Add
`--dart-define=SEND_CRASHLYTICS_TEST=true` only when intentionally sending a
nonfatal Crashlytics test report from the dev flavor.

The host tests cover session handling, environment selection, request state,
pagination, responsive English/Arabic layouts and local HTTP transport failures.
Local transport tests do not verify a deployed backend; replace the placeholder
API URLs before testing real API contracts. Native build checks should use the
normal `flutter build` dependency refresh when switching debug/release modes so
test-only plugin registrations are regenerated correctly.

See [foundation validation](docs/foundation_validation.md) for the latest tested
scope, environment build results, and remaining backend/device/signing checks.

## Language, fonts, and theme

English and light mode are the defaults, matching the reference app.
`AppSettings` saves language and light/dark/system theme choices and updates the
root app immediately. Arabic enables RTL and API requests follow the current
language. Poppins is the English default, matching the Figma screens; Inter is
bundled for the frames that use it. Nunito remains available for the existing
Arabic setup, whose Arabic glyphs use platform fallback. See
[font inventory and sources](docs/fonts.md).

See [configuration comparison](docs/configuration_audit.md) for the complete
comparison, settings usage, and features that need One11-specific requirements.

## Feature foundation

Open Settings from the home app bar to change language and appearance.
Shared services now cover secure sessions, API failures, pagination, request state,
reactive fields, dialogs/sheets, images, uploads, sharing, links, biometrics, and
optional Firebase messaging/remote config.

Create the next feature's folders with:

```sh
dart run scripts/create_feature.dart maintenance_requests
```

Follow the [feature implementation guide](docs/feature_implementation_guide.md)
and [service activation guide](docs/service_configuration.md). Auth endpoints,
APNs credentials, verified link hosts, and release signing use actual One11 values.
The Dart language baseline matches the reference's 3.12 generator compatibility.

## Figma color themes

Light/dark colors now match the paired One11 Figma screens: gold `#E7BD05`,
white/charcoal backgrounds and coordinated text/status colors. Use typed
`context.colors` for semantic roles and named paint fields. `AppColors` extends
`ColorScheme`, following the reference project directly.
See [color mappings and Figma evidence](docs/colors.md).

## Figma typography and layout tokens

Typography, gaps, padding and radii are audited and normalized to the 393 × 852
app viewport. Reuse AppStyles/context typography helpers, AppDimens/spacers and
AppRadius. See [measurement evidence and token mapping](docs/design_tokens.md).
