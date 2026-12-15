# Native system bars and safe areas

Implemented 15 December 2026 on `feature/design`.

The app keeps system insets outside the rounded bottom navigation. A gesture
indicator or three-button navigation area moves the pill upward without making
it taller. The gap above that area stays consistent. Landscape side cutouts are
handled by SafeArea, and the app navigation remains hidden while the keyboard
is open. The larger central Services control and selected-icon circle remain.

The app now has a theme-aware system-bar fallback, including screens without
their own status-bar annotation. Home supplies light icons over its photograph
and theme-appropriate icons over its loading/error surface. Applications no
longer inherits the previous tab's status appearance. Authentication and property
pages explicitly set readable Android navigation-button brightness. Welcome
uses dark system icons against its gold background.

Home paints the navigation region with the current page background, so modern
edge-to-edge Android does not depend on an opaque system bar colour. Existing
photo-header annotations remain in control of their status bars. Mobile startup
explicitly enables edge-to-edge; system bars remain visible. AppBar defaults use
the same surface-aware style.

## Verification

- Full host regression: 2,995 passing checks (`tmp/system-bars-regression.log`).
- The final Home loading/error refinement also passes all 148 Home checks
  (`tmp/system-bars-home-final.log`).
- Insets of 0, 24, 34 and 48 logical pixels preserve pill height and consume the
  bottom inset exactly once. A landscape side cutout, keyboard visibility,
  light/dark system icons and tab transitions have regression coverage.
- Native runs check safe-area clearance, stable height and platform-specific
  icon appearance across all five tabs, English/light and Arabic/dark.
- Samsung: all four navigation feature flows passed
  (`tmp/system-bars-android.log`). iPhone: Services, Applications and
  Appointments passed in the main run; Home passed separately after its test
  stopped checking an Android-only navigation-button field on iOS
  (`tmp/system-bars-ios.log`, `tmp/system-bars-ios-home.log`).
- Final static analysis: no issues (`tmp/system-bars-analyze-final.log`).
- Physical-device navigation mode is not changed by the tests. Alternate
  gesture/button inset sizes are simulated in widget tests.

Flutter's [edge-to-edge guidance](https://docs.flutter.dev/release/breaking-changes/default-systemuimode-edge-to-edge)
explains why painted app backgrounds and safe areas are used instead of relying
on system-bar colour overrides on recent Android versions.
