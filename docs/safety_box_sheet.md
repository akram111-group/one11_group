# Safety Box guest sheet

Source: [requested Figma container](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=23-4072).
The modal body is `23:4293`; the close SVG is `23:4350`. The requested version has
no icon badge above its title. Existing Home refinements remain in the background.

## Behavior

Home's header safe icon opens the sheet for a guest. Close, backdrop tap, drag and
Back dismiss it without replacing Home. Duplicate opening requests are ignored.
Sign in to open and Create a free account dismiss the sheet and open the existing
root authentication routes. Returning from authentication does not reopen it.
For a signed-in session, the sheet loads PIN status through SafetyBoxAccessCubit
and the typed SafetyBoxRepository. A confirmed missing PIN shows a Go to account
prompt and selects the existing Account tab. The Account page now uses its requested Figma design and separate profile data
boundary; its PIN setup screen remains future work. An unknown/error status is never interpreted as a missing PIN.
The repository's pending binding returns an unavailable failure until the API is
supplied. A configured PIN does not grant access or reopen setup; the verification
screen and vault remain pending. No PIN or credential is persisted by this feature.
This informational sheet neither stores documents nor simulates authentication.

## Design and assets

Use the shared BaseSheet and BaseElevatedButton, project theme tokens and FlutterGen.
Typography follows the source Poppins styles normalized by 393 / 366.86 and resolved
through the existing responsive typography helper. Padding uses wMin / hMax;
minimum 48-unit action hit areas are deliberate accessibility adaptations.
The sheet scrolls at short heights or large text sizes, is bounded to 600 logical
units on wide screens, and respects native safe-area insets. English/light follows
the requested frame; Arabic/RTL and dark mode use existing app fonts and colours.
The close SVG is downloaded unchanged to `assets/icons/svg/safety_box/close.svg`.
Its original root size is 14.9358 square; BaseSvgIcon reserves that intrinsic canvas
inside the normalized responsive 16-unit icon slot. No runtime Figma URLs are used.

## Verification

Analyzer is clean. Full host suite: 405 passing tests, including 56 Safety Box checks:
48 layout combinations (320 x 568, 393 x 852, 568 x 320, 768 x 1024; EN/AR;
light/dark; 1x/2x/3x text), both authentication actions, dismissal, preserved Home
scroll and duplicate opening. The tablet checks measure the rendered Material surface.
iPhone 16 Pro / iOS 18.6 native checks pass for opening/closing, account navigation,
Arabic/dark and screenshots. No physical-device or new Android emulator check is claimed.

Native previews: `output/screenshots/safety-box-ios-en.png` and
`output/screenshots/safety-box-ios-ar-dark.png`.

```sh
flutter test test/safety_box_sheet_test.dart
flutter drive --driver=test_driver/design_screenshots.dart \
  --target=integration_test/safety_box_design_test.dart --flavor dev -d <device-id>
```

## Website logic reference

The user designated https://111group.ae/ as the reference for existing product logic.
It redirects to https://app.111group.ae/. Reviewed the visible guest flow on
2026-12-12:

1. Home has an “Open SaveBox” header action.
2. Tapping it while signed out opens “Safe box pin verification” with a request
   to log in, plus LOGIN and CLOSE actions.
3. LOGIN opens `/login`. Its visible options include mobile/password,
   email/password, UAE PASS, account creation and password recovery.

Use the website to clarify behavior and Figma for the mobile visual design,
subject to the user's explicit mobile scope. The current guest introduction sheet
is consistent with the website's sign-in requirement. The authenticated follow-up confirmed login opens `/portal/dashboard`.
Returning to Home and opening SaveBox with no configured PIN shows a prompt to
set one, with GO TO PROFILE and CLOSE actions. GO TO PROFILE opens `/portal/profile`,
which contains four PIN fields, four confirmation fields and an UPDATE action.
No PIN was created or changed. The configured-PIN unlock flow and vault contents
remain unverified. Do not present recommended behavior as observed website behavior.

## Authenticated access preparation

The mobile entry behavior follows the observed website flow; no automatic vault
redirect is added after sign-in. Home remains the mobile dashboard. The Account tab is the mobile counterpart of the website Profile destination.
Tests inject explicit not-set/configured PIN states and errors, check account-tab
navigation, retry, pending API behavior, and dismissal while a check is in flight.
These test responses are not used by the production repository. Full PIN setup,
PIN verification and the vault require their screens and the actual API contract.

## Isolated simulator testing

`integration_test/fixtures/safety_box_fixture.dart` replaces authentication storage
with an in-memory implementation and provides explicit PIN-status responses. It
never writes a test session to the device keychain or calls a live account API.
The native test now passes guest navigation, missing-PIN → Account, request
failure/retry, configured-PIN handling, and Arabic/dark guest appearance.
The Account destination now renders its requested design with isolated sample
profile data in the test preview.

For an interactive signed-in/no-PIN preview, run this explicit test-only target:

```sh
flutter run --debug --flavor dev --no-pub \
  --target=integration_test/safety_box_preview.dart -d <device-id>
```

Open Home's safe icon to view the prompt. Normal `lib/main.dart` never imports
this fixture. Restart the normal app target to leave test mode.
Native missing-PIN capture: `output/screenshots/safety-box-ios-pin-required.png`.
