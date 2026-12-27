# Guest Home screen

## Current backend integration

Production uses `GET services?quick_access=1&limit=4` and debounced paginated
`GET services?search=...&limit=10&page=...`. Guests stay public; unlocked signed-in
sessions may attach a bearer token for assigned services. The latest user choice
uses backend illustrations contained above the card text. API names have Arabic
fallback. Missing images show a placeholder. The hero retains the original static
12 programmes, 40+ countries and 15 years of experience pending confirmation.
Hero Sign in is guest-only. Join/Open community uses authenticated
membership data and opens the join form or community browser. Calendar/Support
use the backend's screen-role lists. See [backend_home.md](backend_home.md).

Older baseline notes below describe the original design and bundled assets;
the latest backend reference and image choice supersede static-photo assumptions.

## Current design refinements

The user's subsequent design notes supersede the original frame for navigation,
hero spacing, shortcut treatment, surfaces and shadows. This version deliberately
goes beyond a literal Figma reproduction:

- The floating bar follows Home `46:10215` and Applications `65:28469`.
  Services stays in the center with its 44-unit gold circle, 32-unit icon and
  label. The other four tabs use 24-unit icons and 10-unit labels. A press
  moves the light gray pill around the icon and label together. Canceling
  restores the selected tab. The dark theme uses its own surface colors.
- At 393 × 852 the bar is 68 units high, inset 16 units horizontally and
  at least 28 units from the bottom, respecting the device safe area.
  A 1-unit translucent border and soft shadow sit over the scrolling page.
  Text enlargement can increase the measured height across all tabs together.
- Header-to-headline spacing drops from 64 to 24 responsive units; the hero
  remains content-driven so larger text can grow naturally.
- Five shortcuts share one neutral 56-unit tile style, 28-unit monochrome icons
  and eight-unit label spacing. Decorative shapes and alternating gold tiles
  have been removed.
- Home-specific semantic colors separate page, card and field surfaces without
  changing auth colors. Supporting text has stronger contrast; service subtitles
  are larger. Card shadows are removed, and secondary actions/community surfaces
  are neutral or softly tinted. Gold primarily emphasizes the main action and
  selection rather than large competing blocks.
- A subtle 14% photo parallax, platform-appropriate scroll physics and transient
  scrollbar refine scrolling. Reduced-motion settings keep the photo static and
  use immediate Home reselect scrolling.

The source/asset details below document the original baseline; the above user
instructions take precedence over its old spacing, color and separate Services
button treatment.

Implemented on `feature/design` from Figma file `6P42Tv6IjXyov7F36NPMnS`.
Requested frame: `46:10641`, full app content: `46:10644`.
The matching Home viewport `46:10217` supplies floating navigation `46:10405`;
the full-content frame contains only its sticky placeholder. Neither frame
defines prototype reactions. Phone shells, notch and mock status icons are
replaced by native system UI.

## Follow-up Home review

- Added a graduated hero scrim to retain the photograph while strengthening text
  contrast towards the primary actions. Existing palette and responsive tokens remain.
- Header controls and community dismiss now provide at least 48 logical units of
  tap area, including on narrow devices. Larger minimum touch targets are deliberate.
- The English tab reads “Application” while the screen title stays “Applications”.
- Search hint says “Search services” because countries are not searchable yet.
- Refresh preserves loaded content, query and scroll position through a network
  failure; a recoverable error message appears without replacing the page.
- Expanded testing caught a welcome-collage gap that did not compress with image
  height on short landscape screens. Its vertical gap now follows photo scaling.
- The checks cover the listed viewport sizes, not every physical device. Backend
  results, country search and destination feature screens remain outside this UI work.

## Structure and data boundary

- `HomeScreen` is the `/home` shell with a persistent `AutoTabsRouter` and shared
  bottom bar. Its `HomeOverviewScreen` child owns the disposable `HomeBloc`,
  generated search form and community-dismiss state. The shell owns Home's scroll
  controller. Tab changes preserve Home's content, form and scroll position.
- Services now opens the full catalogue documented in services_screen.md;
  Applications and Appointments remain separate empty route pages.
  Account now has its requested Figma design and its own repository/bloc; it does
  not reuse Home data. See docs/account_screen.md.
- Separate widgets implement hero/header/statistics, shortcuts, service grid,
  community card and navigation. This follows the reference project's separation
  of dashboard navigation and Home content, using One11's own design/tokens.
- `HomeRepository` separates state from data. `DesignHomeRepository` currently
  reads bundled `HomeDesignContent`; counts and service cards reproduce Figma
  and are not live API results, availability or user-specific information.
  Replace this binding when the real endpoint/DTO contract is supplied. No
  guessed HTTP endpoints, authentication results or permissions are introduced.
- Feature-specific Bloc states, shared error/empty widgets, buttons, reactive text field,
  `SettingsBloc` and asset wrappers are reused. `BaseSvgIcon` reserves original
  finite SVG dimensions; existing auth icons now use the same implementation.
  Shared buttons gained an optional trailing icon and responsive icon spacing.
- Strings are localized in English/Arabic. Colors and typography resolve from
  central tokens. Feature widgets do not override font sizes with raw numbers.

## Layout and behavior

- Measurements normalize the 366.86 x 795.33 mockup to 393 x 852 app units.
  The imported community component has unscaled internal values; its typography
  and insets are normalized from that actual occurrence rather than borrowed
  from a different frame.
- Hero height grows with text and native status-bar insets. Body and navigation
  are bounded at 600 logical units on wide screens. Narrow/large-text layouts
  stack service cards; hero actions wrap. Images retain their original crops
  and card assignments. Card ink feedback is painted over the source photo.
- Header toggles persist theme/language through the shared `SettingsBloc`. Hero sign-in
  opens the existing root sign-in route. Guest Safety box opens the Figma guest
  introduction sheet, then routes its account actions to sign-in/create-account.
  No authenticated session is fabricated. Empty tabs contain no private data.
- Search filters the bundled service titles/subtitles in the active language;
  clear restores the four cards. Country-provider search awaits real catalogue
  data/API. Search is not represented as a completed remote search feature.
- View Services and the Services tab open the same catalogue page. Calendar
  opens the empty Appointments page. All five tabs use the same bar and selection
  styling driven by the active route. Back from another tab returns to Home;
  returning preserves Home's scroll, while reselecting active Home scrolls to top.
- Calculator opens [programme selection, step 1](calculator_step_one.md).
- Support opens the [Support page](support_screen.md).
- The community invitation opens the [Join community modal](community_modal.md) after sign-in.
- Suggestion opens the [Share a suggestion modal](suggestion_modal.md).
- Other service/shortcut/nearby destinations have typed presentation
  actions and show the localized unavailable-page message until their feature
  screens are implemented. Support does not introduce a replacement chat system.
- Community dismissal lasts for the current Home route; no account preference
  or server-side dismissal contract is assumed. Pull-to-refresh uses the injected
  repository. Loaded content stays mounted during refresh, including a failed
  refresh; failures show a message while preserving the form and scroll position.
  The hero, search and shortcuts are available during the first request. Quick
  Access and new searches show a responsive four-card shimmer until results
  arrive. Failures offer an inline retry. Loading another search page keeps
  existing cards visible and adds a progress indicator below them.
- Remote illustrations show a pulse until the first decoded frame. Missing or
  failed images use the fallback icon. Reduced motion replaces shimmer and
  pulse animations with static placeholders. Screen readers receive a single
  localized loading label for the group.
- Navigation stays fixed while content scrolls and hides for the keyboard.
  Bottom content padding uses the navigation's measured Scaffold inset, so the
  nearby button remains reachable with enlarged navigation text. System-bar
  foreground changes when the hero scrolls away. No extra fake device/navigation
  placeholder is rendered as app content.

## Original assets

Four photos are exact matches already bundled under `assets/icons/png/welcome/`:
citizenship for hero/CBI, real-estate city for attestation, visas mountain for
real estate, and advisory mosque for visa application. These deliberately retain
the source card-to-photo assignments rather than replacing them by category name.

Home SVG exports live under `assets/icons/svg/home/`; the header logo lives under `assets/icons/png/home/` and use FlutterGen references.
SVG root dimensions are preserved; `HomeStyles` supplies their intrinsic sizes.

| Asset | Source node | Normalized slot |
| --- | --- | --- |
| header_logo.png | 46:10661 | 110 x 36 |
| theme.svg / safety_box.svg / language.svg | 46:10664 / 46:10667 / 46:10670 | 21 |
| hero_arrow.svg | 46:10682 | 15 |
| search.svg | 46:10704 | 20 high; original aspect ratio |
| visa.svg / calculator.svg / calendar.svg | 46:10712 / 46:10718 / 46:10724 | 32 |
| support.svg / news.svg | 46:10730 / 46:10736 | 32 |
| suggestion.svg | 46:10744 | 14 |
| citizenship_arrow.svg / attestation_arrow.svg | 46:10760 / 46:10773 | 13 |
| real_estate_arrow.svg / visa_arrow.svg | 46:10786 / 46:10799 | 13 |
| community.svg / dismiss.svg | 69:30239 / 69:30251 | 32.14 / 15 |
| nav_home.svg / nav_applications.svg | 46:10408 / 46:10415 | 24 |
| nav_appointments.svg / nav_account.svg | 46:10421 / 46:10426 | 24 |
| nav_services.svg | 46:10431 | 32 (centered adaptation) |

## Verification

- Analyzer: no issues. Full host suite: **349 passing tests**, including 145
  Home checks. Existing auth/welcome regression checks continue to pass.
- 132 Home layout combinations: 280 x 653, 320 x 568, 360 x 640, 393 x 852,
  412 x 915, 568 x 320, 852 x 393, 600 x 960, 768 x 1024, 1024 x 768 and
  1366 x 1024; English/Arabic, light/dark, 1x/2x/3x text, semantics enabled.
  Checks include service-panel bounds and the last action above the navigation.
- Search/clear/empty results, shared settings, community dismissal, selected Home
  semantics/Services label, sign-in entry, keyboard insets on a notched Arabic
  phone, loading/error/retry, duplicate loads and disposed responses are covered.
- English/light widget previews compared with the Figma viewport/full content.
  Native iPhone 16 Pro / iOS 18.6 checks cover real keyboard search, scrolling,
  toggles, dismissal, empty tab selection and back navigation. Captures include top,
  Quick access, community and Arabic/dark views.
- Initial Figma baseline: Pixel 7 Pro emulator / Android 16 API 36 native layout, search, theme/language,
  community dismissal, account sign-in/back and screenshot checks passed.
  Android screenshot capture uses the integration-test surface conversion;
  Android keyboard insets are separately exercised by the host layout checks.
- Rechecking the refined UI on Android's emulator is blocked by insufficient
  host disk space. Its normal dev debug APK builds successfully; the latest
  refined UI is checked natively on iPhone. The earlier Android captures show
  the initial baseline, not the subsequent design refinements.
- Normal Android dev debug APK built. No physical Android/iPhone visual check is claimed.
  Arabic/dark are adaptations using existing project fonts/tokens, not separately
  approved Figma variants. Actual backend/linked feature flows remain pending.

```sh
flutter run --flavor dev --route=/home
flutter test test/home_screen_test.dart --dart-define=SAVE_HOME_PREVIEWS=true
flutter drive --driver=test_driver/design_screenshots.dart \
  --target=integration_test/home_design_test.dart --flavor dev -d <ios-device-id>
```

Empty Services page with active navigation: `output/screenshots/home-ios-services-empty.png`.

Host previews: `tmp/home-review/`. Native evidence:
`output/screenshots/home-{ios,android}-{en,quick-access,community,ar-dark}.png`.
`output/screenshots/home-preview.png` includes the running iPhone's native bars.
Visual comparisons: `output/reviews/home-figma-comparison.png` and
`output/reviews/home-native-review.png`.
The former records the initial Figma baseline. The current user-directed
before/after is `output/reviews/home-refinement-comparison.png`; the native
iPhone review shows the refined design.

The News shortcut now opens the public News listing route; see [news_screen.md](news_screen.md).

Appointments now opens the implemented Calendar/List feature, including from the
Calendar shortcut. See [appointments_screens.md](appointments_screens.md).

The Citizenship card now opens the programme landing, country selector and country detail tabs. Services > Citizenship opens the same route. See [citizenship_screens.md](citizenship_screens.md).
# Real Estate entry

Home's Real Estate card now opens the public country browser. Services > Real Estate opens the same route. See [real_estate_screens.md](real_estate_screens.md).
