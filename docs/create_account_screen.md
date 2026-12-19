# Create-account screen

Source: Figma file `6P42Tv6IjXyov7F36NPMnS`, phone frame `27:5490`,
content `27:5493`, clipped viewport `27:5492`. Measurements normalize to
393 x 852 app units. Native bars replace the mock clock/notch/device shell.
No prototype interactions were defined in the source.

## UI and shared structure

- Route: `CreateAccountRoute`, `/create-account`.
- Sign-in's create-account link opens this route. The sign-in link returns to
  the existing sign-in route when present; direct registration entry can replace
  itself with sign-in. Header back uses the current navigation stack.
- Shared `AuthScaffold`, `AuthHeader`, `AuthStyles`, `AuthPhoneField` and
  `AuthLegalText` serve both auth screens. Shared reactive fields, password,
  checkbox and buttons remain the actual controls.
- Arabic/English, RTL, light/dark, safe areas, landscape, tablet widths,
  large text and keyboard scrolling are supported. Wide content is bounded at
  480 logical units. Country and phone stack on compact/large-text layouts.
- The source content is taller than its viewport (828.24 versus 795.33 scaled
  units); its final bottom padding is clipped. The app allows scrolling to the
  entire privacy note rather than clipping it. Native insets can require more
  scrolling than the reference frame.
- Dark/Arabic adaptations reuse existing tokens and platform font fallback;
  they are not additional designer-approved variants.

## Input and consent behavior

The generated Freezed/Reactive Forms model requires full name, phone, email,
password and affirmative consent. Name and email are trimmed on submission;
password characters, including spaces, are preserved. Names are not restricted
to Latin characters or an assumed first-name/last-name structure.

Password length is at least eight characters, as shown in Figma. No unrequested
letter/digit/symbol policy is added. Password visibility, new-password autofill
and keyboard submission use the shared PasswordField. Basic phone syntax and
the initial nine-country catalog are shared with sign-in; confirm definitive
country/normalization rules with the API.

The checkbox starts unchecked. Terms and privacy are independently tappable
links and do not toggle consent or submit the form. Regular registration requires
the checkbox. The UAE PASS button now opens `UaePassSignUpRoute` without submitting
this form or requiring its checkbox. That separate screen follows its own Figma
design, with identity/contact/password fields and an explicit Register action
beside its legal notice. See `uae_pass_sign_up_screen.md`. Legal page callbacks
remain available; documents/URLs are not invented.

## Backend handoff

`RegistrationRepository` accepts `RegistrationDetails`; its reserved UAE PASS
provider entry is not called by the UI. The new UAE PASS form uses a separate
`UaePassSignUpRepository` contract. Transport endpoints, JSON field names and provider setup are deferred
until the real API is supplied. `PendingRegistrationRepository` is the current
Injectable binding and returns a localized unavailable result. It sends no
requests, creates no accounts and does not claim to send an OTP.

`CreateAccountCubit` is screen-owned. It prevents duplicate requests, rejects
unaccepted consent, and ignores responses after disposal or after the shared
auth session changes. Input/passwords are not persisted or logged; generated
input stringification is disabled.

The domain distinguishes two future backend outcomes:

- `RegistrationVerificationRequired`: hand off to `onVerificationRequired`;
  an optional reference is supplied only by the backend. This outcome never
  authenticates the user. Verification UI and resend/expiry rules require their
  own design/API contract.
- `RegistrationAuthenticated`: only actual verified session tokens go through
  shared AuthCubit and secure TokenStorage. `onAuthenticated` can override the
  default HomeRoute destination.

## Original assets

Header logo/back reuse the exact Figma assets already bundled for sign-in.
Seven new exports are in `assets/icons/svg/auth/` (icons) and `assets/icons/png/auth/` (logo), referenced through FlutterGen.
Their SVG root dimensions remain unchanged; the shared finite-size icon wrapper
normalizes rendering and excludes decorative image semantics.

| Asset | Figma node | App slot |
| --- | --- | --- |
| registration_name.svg | 27:5528 | 20 x 20 |
| registration_chevron.svg | 27:5543 | 14 x 14 |
| registration_phone.svg | 27:5546 | 20 x 20 |
| registration_email.svg | 27:5551 | 20 x 20 |
| registration_lock.svg | 27:5556 | 20 x 20 |
| registration_eye.svg | 27:5561 | 21 x 21 |
| registration_uae_pass.svg | 27:5585 | 24 x 24 |

## Verification

- Analyzer: no issues. Full host suite: 148 tests passed, including 41 new
  registration checks and the existing sign-in regressions.
- Layouts: 320 x 568, 393 x 852, 852 x 393, 768 x 1024; both languages,
  both themes, 1x/2x text scaling, accessibility semantics enabled.
- Verified validation, minimum password length, trimming, unchanged password,
  required consent, independent legal links, UAE PASS entry, duplicate prevention,
  verification handoff without authentication, secure verified sessions, late
  responses, sign-in navigation and keyboard insets.
- Reference viewport compared visually with Figma. All original asset files
  checked for non-empty contents, correct callsites and rendered slots.
- Android dev debug APK built. iPhone 16 Pro / iOS 18.6 simulator integration
  passed navigation from sign-in, real keyboard input, submission feedback and
  Arabic rendering. English and Arabic/dark captures were visually inspected.
- Physical Android/iPhone checks remain unperformed; no physical device was
  connected for this work. Actual backend/UAE PASS/OTP behavior is pending API.

Reproduce native capture:

```sh
flutter drive --driver=test_driver/design_screenshots.dart \
  --target=integration_test/create_account_design_test.dart --flavor dev -d <ios-device-id>
```

Preview directly:

```sh
flutter run --flavor dev --route=/create-account
```
