# Sign-in screen

## Design source

Figma file `6P42Tv6IjXyov7F36NPMnS`, screen `27:5270` (`sign-in-page`),
phone container `27:5177`, app content `27:5180`. The originally linked
`27:5178` is the phone notch, resolved to this screen by inspecting ancestry.
The phone frame, notch, clock and status icons are presentation artwork; the
application uses native system bars. No prototype interactions were defined.

## Implementation

- AutoRoute: `SignInRoute`, path `/sign-in`. Welcome remains the initial route;
  its transition timing/trigger is not specified by either source frame.
- Auth feature follows the existing data/domain/presentation structure.
- Generated Freezed/Reactive Forms model binds shared text/password/dropdown
  controls; shared buttons accept optional leading assets and styling.
- Phone mode defaults to UAE +971; the selector currently contains nine initial
  dialing options. Confirm the supported country catalog with the backend team.
- Email mode switches controls without discarding the password. Only the active
  identifier participates in validation. Email is trimmed; passwords are not.
- Basic phone syntax accepts 4-15 digits. Country-specific length, trunk-prefix
  and normalization rules must be confirmed with the API. Phone credentials keep
  the calling code and national number separate until that mapping is known.
- Password is required, with visibility toggle, autofill and keyboard submission.
  Registration password-strength rules are deliberately not applied to sign-in.
- Arabic/English, RTL, light/dark themes, safe areas, keyboard insets, scrolling
  and large text are supported. Compact/large-text layouts stack country/phone
  fields. Content is centered and bounded at 480 logical units on wide screens.
- The original logo sits on a white backing in dark mode for legibility. Dark
  and Arabic layouts are adaptations using existing tokens/font fallback, not
  additional designer-approved Figma variants.

## Backend boundary and navigation

`SignInRepository` accepts typed phone/email credentials and exposes UAE PASS
authentication. `SignInCubit` is factory-injected and disposed with the route.
It prevents duplicate submissions and ignores responses after disposal or after
a newer authentication session replaces the request's session revision.

`PendingSignInRepository` is the current Injectable binding. It returns a
localized unavailable state for both credentials and UAE PASS. It does not send
network requests, create fake sessions or persist credentials. Replace this
binding with a real implementation using the agreed Retrofit/Dio API, mapping
the real response into `SessionTokens`. Successful tokens are stored exclusively
through shared `AuthCubit`/`TokenStorage`; storage failures remain failures.
Input model stringification is disabled to avoid printing password fields.

Navigation actions expose an `onNavigate(AuthDestination)` callback. The
default create-account action now opens `CreateAccountRoute`; its sign-in link
returns to the existing sign-in route without duplicating it. Forgot-password,
terms and privacy still show a localized unavailable-page message until their
screens/content are supplied. Legal documents are not fabricated.
A successful real authentication can use
`onAuthenticated`; its default destination is the existing HomeRoute.

To preview the route directly:

```sh
flutter run --flavor dev --route=/sign-in
```

## Original bundled assets

All assets were downloaded from the high-fidelity design context into
`assets/icons/svg/auth/` (icons) and `assets/icons/png/auth/` (logo) and referenced via FlutterGen. No temporary asset URLs
remain in application code. SVG files retain their original root dimensions;
wrappers normalize their rendered size. Decorative SVG semantics are excluded
while the surrounding buttons/fields retain accessible names. Natural SVG
dimensions are reserved during loading to avoid non-finite semantics transforms.

| Asset | Figma layer | Normalized slot |
| --- | --- | --- |
| logo.png | 27:5199 | 86 x 28 |
| back.svg | 27:5197 | 22 x 22 |
| chevron_down.svg | 27:5220 | 14 x 14 |
| phone.svg | 27:5223 | 20 x 20 |
| lock.svg | 27:5228 | 20 x 20 |
| eye.svg | 27:5233 | 21 x 21 |
| uae_pass.svg | 27:5254 | 24 x 24 |
| email.svg | 27:5260 | 22 x 22 |

The flag is the original emoji text representation and uses native platform
emoji rendering; it is not a replacement illustration.

## Validation

- `flutter analyze`: no issues.
- Full host test suite: 107 tests passed, including 40 sign-in checks.
- Layout coverage: 320 x 568, 393 x 852, 852 x 393, 768 x 1024; both languages,
  both themes and 1x/2x text scaling, with accessibility semantics enabled.
- Behavior coverage: validation, password visibility, country changes, email
  switching, duplicate submission, keyboard insets, navigation callbacks,
  unavailable service, secure session storage, disposal and stale responses.
- Android dev debug APK built with the final screen changes.
- Passed the native integration test on iPhone 16 Pro, iOS 18.6 simulator:
  keyboard input/scrolling, pending-service feedback and real Arabic/emoji font
  rendering. Native English and Arabic/dark screenshots were visually reviewed.
- Native iOS test and screenshots can be reproduced with:

```sh
flutter drive --driver=test_driver/design_screenshots.dart \
  --target=integration_test/sign_in_design_test.dart --flavor dev -d <device-id>
```

This test uses the unavailable repository and test-only input; it does not call
an authentication backend. The screenshot driver saves only the initial empty
form and a recreated empty Arabic form under `output/screenshots/`.

Optional host previews:

```sh
flutter test test/sign_in_test.dart --dart-define=SAVE_AUTH_PREVIEWS=true
```

Host previews live under ignored `tmp/sign-in-review/`. Platform Arabic/emoji
fallback requires native visual checks; a widget-test font environment alone
does not establish native glyph appearance. No physical Android/iPhone device
was connected for this screen's validation.
