# UAE PASS signup screen

Figma file `6P42Tv6IjXyov7F36NPMnS`, requested node `28:6086` belongs to
phone frame `28:5971`; app content is `28:5974`. Measurements normalize to
393 x 852 logical viewport units. The full content exceeds the viewport and
scrolls; native status bars and insets replace the mock device frame.

## UI and navigation

- Route: `UaePassSignUpRoute`, `/sign-up/uae-pass`.
- Regular signup's UAE PASS button opens this screen without submitting either
  form. Back returns to the preceding screen; direct entry falls back to signup.
- Top Sign in returns to an existing sign-in route. The bottom mobile sign-in
  action opens a fresh phone form and removes unfinished signup history.
- Reuses `AuthScaffold`, `AuthHeader`, `AuthStyles`, `AuthPhoneField`,
  `AuthLegalText`, shared reactive inputs, date picker, password fields and buttons.
- Spacing uses `.w`, `.wMin`, `.hMax`; typography uses centralized tokens and
  `.spMin`. No local fixed font sizes. Content is bounded on tablets; names and
  country/phone stack on compact or large-text layouts. Native safe areas,
  keyboard scrolling, Arabic RTL and light/dark themes are supported.
- Twelve original Figma SVG exports are bundled under `assets/icons/svg/auth/uae_*`.
  Header logo/back reuse prior exports. FlutterGen supplies asset references.
  Original SVG dimensions are preserved and normalized by `AuthAssetIcon`.

## Form and backend boundary

Freezed and generated Reactive Forms define optional Emirates ID, required
first/last name, date of birth, email, phone, password and confirmation. Date of
birth uses the reference project's calendar-only entry and `dd / MM / yyyy`
display format. Its dialog is titled Date of birth, starts with year selection,
and is restricted to 1900 through today. A value is committed only on confirmation;
cancelling preserves the previous value. No time is collected or displayed. No age
limit or Emirates ID format rule is assumed. Password minimum is eight characters;
confirmation revalidates when either password changes. Visibility toggles operate
independently. Names, email and ID are trimmed on submit; password is preserved.

The Figma screen has a legal notice and explicit Register action, without a
checkbox. Only valid submission sets `acceptedTerms`; entering the page does not
register or authenticate. Terms/privacy callbacks are available pending content.

`UaePassSignUpCubit` uses the injected `UaePassSignUpRepository`. Domain details
exclude confirmation. Provider initiation, verified identity, transport mapping,
API endpoints and verification UI remain pending the supplied contracts.
Self-entered values are not UAE PASS verification. The current pending repository
returns a localized unavailable result and creates no request, OTP or session.

Shared `RegistrationRequestCubit` prevents duplicates, discards late/stale
responses, hands verification challenges to a callback, and stores only actual
authenticated results through `AuthCubit` and secure storage. Inputs/passwords
are not persisted or logged; input model stringification is disabled.

## Validation

- Full host suite: 191 passing tests at initial implementation; the subsequent
  birth-date refinement passes all 44 UAE PASS tests, including selection of a
  past year/day, date formatting, reopening and cancellation. Layout coverage includes 32 combinations of
  viewport (320 x 568, 393 x 852, 852 x 393, 768 x 1024), language, theme and
  1x/2x text scaling with accessibility semantics enabled.
- Behavioral coverage: required fields, optional ID, working date picker,
  future-date rejection, matching passwords, independent visibility toggles,
  trimming, unchanged password, consent forwarding, legal links, keyboard insets,
  fresh mobile sign-in, duplicate prevention and late/stale responses.
- Host previews compared visually with the original Figma content.
- `flutter analyze`: no issues. Android dev debug APK built successfully.
- iPhone 16 Pro / iOS 18.6 simulator integration passed navigation from regular
  signup, native keyboard entry, date selection, password mismatch/correction,
  submission feedback and Arabic/dark rendering. English top/bottom and Arabic
  screenshots are in `output/screenshots/uae-pass-sign-up-ios-*.png`.
- Physical-device checks and real provider/API verification remain pending.

Native capture:

```sh
flutter drive --driver=test_driver/design_screenshots.dart \
  --target=integration_test/uae_pass_sign_up_design_test.dart \
  --flavor dev -d <ios-device-id>
```

Preview:

```sh
flutter run --flavor dev --route=/sign-up/uae-pass
```
