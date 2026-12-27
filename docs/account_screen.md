# Account screen

Source: [Account frame](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=63-27254).
The first supplied node `63:27034` is its battery icon. The second supplied node,
[profile card](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=63-27295),
shows the same profile-card composition. Native status bars replace drawn phone
chrome. The previously approved shared five-tab bar remains in use.

## Structure

AccountScreen observes AuthBloc and creates a disposable AccountBloc per session
revision. The overview and preference commands sit behind AccountRepository;
PendingAccountRepository returns an unavailable failure until the API is supplied.
Guest mode has no example identity, verification badge, overdue count or PIN claim.
Signed-in failures use shared loading/error/retry UI rather than invented user data.

AccountContent owns its scroll controller independently from Home. Reusable
AccountProfileCard, AccountSettingsRow, AccountSection and AccountToggle implement
the source layout. Horizontal spacing uses wMin, vertical spacing hMax, and fonts
resolve from central AppTypography tokens. Metadata stacks below labels when the
combined text cannot fit, including Arabic and enlarged accessibility text.
The last footer remains above the measured navigation inset. Wide layouts cap
content at 600 logical units.

## Behavior and pending features

- The Account tab and Safety Box's Go to account action open this screen.
- Language selection and appearance use the shared `SettingsBloc` and persisted preferences.
- Sign out requires confirmation, clears the app session and resets to Home,
  disposing private account state.
- Profile badges, payment counts, password age, PIN status and preference values
  come from AccountOverview. They are never inferred from being logged in.
- Preference commands preserve the current state until a successful repository
  result; failed saves keep the previous value and show a localized message.
- On Firebase-enabled development builds the notification switch controls
  [device registration](service_configuration.md#development-notifications).
  The bell opens the full-screen inbox with All and Unread filters and a shared
  push toggle. The menu switches feeds. Latest, Assigned and
  Community support read actions. Community also supports likes. The Grouped
  view is limited to authorized staff. Chat remains read-only.
- The profile card and Personal details open the [Personal details editor](personal_details.md), where the user can edit their email and mobile number.
- Safety Box PIN opens the [PIN editor](safety_box_pin.md).
- Technical support opens the [Support page](support_screen.md).
- Join the community opens the [community modal](community_modal.md) after sign-in.
- Share a suggestion opens the [suggestion modal](suggestion_modal.md).
- Payments, password setup,
  contact and deletion screens/endpoints remain
  separate future work. Their typed actions currently show the shared unavailable
  message; deletion does not remove any account.
- App version comes from AppInfo/PackageInfo (currently 1.0.0), rather than the
  Figma sample 3.2.0. Arabic and dark mode adapt the current app fonts/palette.

## Test preview data

Only `integration_test/fixtures/account_fixture.dart` supplies Angel Test,
angel@example.com, the source avatar, UAE PASS verification and sample settings.
The production entry point never imports that fixture. The bundled avatar is an
original sample asset; real avatars are dynamic URI data, with a fallback if an
image is absent or fails to load. No website credentials are stored in the app.

```sh
flutter run --debug --flavor dev --no-pub \
  --target=integration_test/account_preview.dart -d <device-id>
```

The existing Safety Box test preview also installs Account sample data with
PIN status not set, so its prompt leads to the real Account layout.

## Original assets

Original SVG root dimensions remain unchanged. AccountStyles records intrinsic
bounds and BaseSvgIcon supplies each normalized slot. Assets are separated under
`assets/icons/svg/account/` and `assets/icons/png/account/`. The following source
layers and rendering callsites were checked; the 28 SVGs and one avatar are local,
non-empty assets. No runtime Figma asset URLs are used.

| Asset | Source layer | Normalized slot |
| --- | --- | --- |
| avatar.png | 63:27047 | 56 × 56 |
| notifications_header.svg | 63:27043 | 21 |
| verified.svg | 63:27056 | 13 |
| profile_arrow.svg | 63:27061 | 16 |
| personal.svg | 63:27070 | 24 |
| personal_arrow.svg | 63:27075 | 16 |
| email.svg | 63:27078 | 24 |
| email_arrow.svg | 63:27082 | 16 |
| payments.svg | 63:27090 | 24 |
| payments_arrow.svg | 63:27096 | 16 |
| password.svg | 63:27113 | 24 |
| password_arrow.svg | 63:27119 | 16 |
| pin.svg | 63:27122 | 24 |
| pin_arrow.svg | 63:27128 | 16 |
| biometric.svg | 63:27131 | 24 |
| language.svg | 63:27143 | 24 |
| language_arrow.svg | 63:27149 | 16 |
| dark.svg | 63:27152 | 24 |
| notifications.svg | 63:27159 | 24 |
| support.svg | 63:27171 | 24 |
| support_arrow.svg | 63:27175 | 16 |
| community.svg | 63:27178 | 24 |
| community_arrow.svg | 63:27182 | 16 |
| suggestion.svg | 63:27185 | 24 |
| suggestion_arrow.svg | 63:27189 | 16 |
| contact.svg | 63:27192 | 24 |
| contact_arrow.svg | 63:27196 | 16 |
| sign_out.svg | 63:27202 | 24 |
| sign_out_arrow.svg | 63:27206 | 16 |

## Verification

Analyzer is clean. Full host suite: 494 passing tests, including 89 Account checks.
Account layout coverage is 84 combinations: 280 × 653, 320 × 568, 393 × 852,
402 × 874, 568 × 320, 768 × 1024 and 1366 × 1024; English/Arabic, light/dark,
1×/2×/3× text. Behavior tests cover guest privacy, profile retry, preference save
failure/success, persisted language/theme, tab scroll preservation and sign out.

Native iPhone 16 Pro / iOS 18.6 Account checks pass for source profile rendering,
preference commands with isolated data, tab state, footer clearance and Arabic/dark.
The normal dev Android APK builds; a new Android emulator or physical-device
visual check is not claimed.

Native captures: `output/screenshots/account-ios-{en,security,bottom,ar-dark,ar-dark-bottom}.png`.
Host previews: `tmp/account-review/`.
