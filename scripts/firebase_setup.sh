#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
export PATH="$PATH:$HOME/.pub-cache/bin"
if [[ -f scripts/firebase.env ]]; then
  source scripts/firebase.env
else
  source scripts/firebase.env.example
fi
DRY_RUN=false
CREATE_PROJECT=false
for argument in "$@"; do
  case "$argument" in
    --dry-run) DRY_RUN=true ;;
    --create-project) CREATE_PROJECT=true ;;
    *) echo "Usage: $0 [--dry-run] [--create-project]" >&2; exit 2 ;;
  esac
done
for environment in dev stg prod; do
  case "$environment" in
    dev) project="$DEV_FIREBASE_PROJECT"; suffix=.dev ;;
    stg) project="$STG_FIREBASE_PROJECT"; suffix=.stg ;;
    prod) project="$PROD_FIREBASE_PROJECT"; suffix= ;;
  esac
  [[ -n "$project" && -n "$ANDROID_PACKAGE_NAME" && -n "$IOS_BUNDLE_ID" ]] || exit 2
  echo "$environment: project=$project android=$ANDROID_PACKAGE_NAME$suffix ios=$IOS_BUNDLE_ID$suffix"
done
if "$DRY_RUN"; then exit 0; fi
command -v firebase >/dev/null || { echo 'Install firebase-tools first.' >&2; exit 1; }
command -v flutterfire >/dev/null || { echo 'Run: dart pub global activate flutterfire_cli 1.4.0' >&2; exit 1; }
./scripts/firebase_cli.sh projects:list --json >/dev/null || {
  echo 'Firebase authentication failed. Run ./scripts/firebase_cli.sh login --reauth' >&2; exit 1;
}
if "$CREATE_PROJECT"; then
  [[ "$DEV_FIREBASE_PROJECT" == "$STG_FIREBASE_PROJECT" && "$DEV_FIREBASE_PROJECT" == "$PROD_FIREBASE_PROJECT" ]] || {
    echo 'Create separate Firebase projects first when using different project IDs.' >&2; exit 1;
  }
  ./scripts/firebase_cli.sh projects:create "$DEV_FIREBASE_PROJECT" --display-name 'One11 Group'
fi
# Ensure FlutterFire subprocesses use the same compatible Firebase runtime.
CLI_SHIM=$(mktemp -d)
trap 'rm -f "$CLI_SHIM/firebase"; rmdir "$CLI_SHIM"' EXIT
ln -s "$PWD/scripts/firebase_cli.sh" "$CLI_SHIM/firebase"
# Prevent recursion in the wrapper by referring to the original executable.
export ONE11_FIREBASE_EXECUTABLE="$(command -v firebase)"
export PATH="$CLI_SHIM:$PATH"
for environment in dev stg prod; do
  case "$environment" in
    dev) project="$DEV_FIREBASE_PROJECT"; suffix=.dev ;;
    stg) project="$STG_FIREBASE_PROJECT"; suffix=.stg ;;
    prod) project="$PROD_FIREBASE_PROJECT"; suffix= ;;
  esac
  dart_out="lib/core/utils/firebase_generated/firebase_options_$environment.dart"
  android_out="android/app/src/$environment/google-services.json"
  ios_out="ios/firebase/$environment/GoogleService-Info.plist"
  mkdir -p "$(dirname "$dart_out")" "$(dirname "$android_out")" "$(dirname "$ios_out")"
  for mode in Debug Profile Release; do
    flutterfire configure --project="$project" --platforms=android,ios \
      --out="$dart_out" --android-package-name="$ANDROID_PACKAGE_NAME$suffix" \
      --ios-bundle-id="$IOS_BUNDLE_ID$suffix" --android-out="$android_out" \
      --ios-out="$ios_out" --ios-build-config="$mode-$environment" \
      --overwrite-firebase-options --yes
  done
done
echo 'Firebase configured. Run: flutter run --flavor dev --dart-define=FIREBASE_ENABLED=true'
