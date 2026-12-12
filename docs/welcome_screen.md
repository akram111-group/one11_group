# Welcome screen

Implemented from Figma file `6P42Tv6IjXyov7F36NPMnS`, frame `31:6377`
(`welcome-screen`). The app content is `31:6301`; the surrounding phone shell,
mock clock, notch and battery indicators are presentation artwork. The app uses
native system bars instead. Figma prototype inspection returned no interactions.

## Structure and behavior

- `features/welcome/presentation/screens/welcome_screen.dart`: initial AutoRoute
  screen, native system-bar appearance, responsive viewport and scrolling.
- `widgets/welcome_service_collage.dart`: original six photos and icon badges.
- `widgets/welcome_branding.dart`: original logo and localized headline/body.
- Uses existing AppColors, typography, dimensions, radii and FlutterGen assets.
- Preserves the normalized 393 x 852 reference composition. Short viewports
  reduce collage height; wide viewports center content with a maximum width of
  480. Text remains scalable and the page scrolls if its contents need more room.
- Brand gold and the original white badges remain consistent in light/dark mode.
  Arabic uses the existing font fallback and directional branding. The photo
  order is retained; translated labels use the active locale.
- No API calls, artificial loading, invented controls or timed navigation.
  The next-screen/session flow can be connected through the router once provided.
  This static screen does not require a repository or Cubit. The feature was
  created with the existing scaffolder; its data/domain folders are reserved for
  future requirements rather than populated with guessed endpoints.
- Existing foundation home/settings routes remain available. Foundation tests
  now navigate to settings directly instead of requiring a settings button on
  this Figma screen.

## Original assets

Downloaded from the asset URLs returned by Figma design context. All are bundled
locally in `assets/icons/png/welcome/` (photos/logo) and
`assets/icons/svg/welcome/` (vector icons); there are no temporary runtime asset URLs.
Photo placement uses BoxFit.cover and the logo retains its aspect ratio.

| Local asset | Figma image layer | Figma icon layer |
| --- | --- | --- |
| residency.png / residency.svg | 31:6306 | 31:6308 |
| real_estate.png / real_estate.svg | 31:6313 | 31:6315 |
| citizenship.png / citizenship.svg | 31:6321 | 31:6323 |
| advisory.png / advisory.svg | 31:6327 | 31:6329 |
| visas.png / visas.svg | 31:6335 | 31:6337 |
| attestation.png / attestation.svg | 31:6341 | 31:6343 |
| logo.png | 31:6351 | n/a |

The six icon exports retain their original SVG dimensions/viewBox. A fitted
wrapper displays them in the normalized 13-unit badge slot without editing them.
The photography and service names here are introductory artwork, not evidence
that the corresponding service feature or API has been implemented.

## Verification

- `flutter analyze`: no issues; full Flutter test suite: 67 tests passed.
- Welcome widget checks at 320 x 568, 393 x 852, 852 x 393 and 768 x 1024,
  in English/Arabic with text scaling at 1x/2x. Bundled fonts and all seven
  raster assets are loaded; route, layout errors and directionality are checked.
- Reference-size render compared visually against the Figma content render;
  small-phone and tablet layouts also inspected.
- Android dev debug APK and iOS dev simulator builds.
- Launched and visually inspected on the iPhone 16 Pro iOS 18.6 simulator.
  Native capture: `output/screenshots/welcome-ios.png`. A physical Android
  device was not connected during this verification.
- Generate optional local visual previews with:

```sh
flutter test test/welcome_screen_test.dart --dart-define=SAVE_WELCOME_PREVIEWS=true
```

Previews are written to ignored `tmp/welcome-review/`. Native simulator checks
and build results do not substitute for testing on physical Android/iOS devices.
