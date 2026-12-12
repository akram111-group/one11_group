# Welcome and authentication design review

Reviewed 12 December 2026 on `feature/design` against the currently supplied
Figma frames. This covers the implemented welcome introduction, sign-in,
regular signup and UAE PASS signup. It does not establish that additional
onboarding steps, backend authentication or identity verification are complete.

## Result

The English/light layouts closely reproduce the supplied colors, typography,
photography, icons, field groups and button hierarchy at the normalized
393 x 852 reference viewport. No substantial layout or asset mismatch was
found. This is a visual review, not a certified pixel-by-pixel equality claim.

Native status bars, notches, safe areas, font rasterization and scrolling differ
from the Figma phone artwork. Compact screens and enlarged text intentionally
wrap/stack content. Arabic and dark mode are adaptations; no corresponding
approved variants were supplied for these frames. Do not call every size,
language and theme a 100% Figma match.

| Screen | Figma source | Review |
| --- | --- | --- |
| Welcome | [31:6377](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/?node-id=31-6377) | Correct six photos, badges, gold background, logo and text hierarchy. Responsive composition and scroll access pass. No exit/continue transition is implemented. |
| Sign in | [27:5270](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/?node-id=27-5270) | Phone/email modes, country selector, password visibility, keyboard submission and signup navigation work at the UI level. |
| Signup | [27:5490](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/?node-id=27-5490) | Fields, validation, unchecked consent, independent legal links and entry to UAE PASS work. Footer stays reachable by scrolling. |
| UAE PASS signup | [28:5971](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/?node-id=28-5971) | Sections, original icons, optional ID, birth date, matching passwords and mobile sign-in navigation work. Long content scrolls to the Register action and legal links. |

## Corrections made during review

- Kept the top safe-area inset outside the shared auth scroll view. Previously,
  scrolling a button into view could align it beneath the native status bar.
  Initial header spacing is preserved by subtracting that inset from the
  reference spacer. This applies to all three auth screens.
- Changed the sign-in/signup introduction gaps to `4.0.wMin`, consistent with
  the requested responsive spacing pattern.
- Added twelve regression scenarios covering all four screens with small-phone
  keyboards/large text, an Arabic notched phone and Arabic landscape side insets.

The birth-date refinement from the preceding change is preserved: calendar-only,
Date of birth title, year-first selection, `dd / MM / yyyy` display, no future
dates, and cancellation retaining the previous value.

## Recommended design improvements, in priority order

1. **Define welcome's continuation.** The supplied frame and its descendants
   have no prototype reactions, button or timer. The current initial route is
   therefore a static introduction. Specify whether it should automatically
   advance or expose an explicit action before treating onboarding as complete.
2. **Enlarge small touch areas.** At the 393 x 852 reference size, the measured
   inline Create an account/Sign in controls are 22 units high, Forgot password
   is 24 high, and the checkbox occupies 24 x 28 before its visual transform.
   Give these controls more touch space, especially on compact devices. Keep
   the existing visual hierarchy when revising the spacing.
3. **Improve muted text legibility.** The source grey `#868892` has calculated
   contrast of 3.21:1 on field fill `#F3F4F6`, and 3.53:1 on white. Darkening
   placeholder/helper/legal text would make it easier to read. Current colors
   match the source, so this is a proposed source-design improvement.
4. **Approve Arabic typography and theme variants.** Arabic currently uses the
   project's Nunito/platform glyph fallback. Select a dedicated Arabic font
   and approve Arabic/dark examples if consistent typography is required.

## Behavior still awaiting implementation contracts

The pending repositories intentionally return an unavailable result. Real
login, account creation, UAE PASS provider verification and OTP delivery are
not connected. Forgot password and terms/privacy content still need their own
screens/content. These are completion gaps, not evidence that the rendered
forms are broken. No accounts, OTPs or authenticated identities are simulated.

## Evidence and limits

- Analyzer: no issues. Full host suite: **204 tests passed**.
- Existing layout matrix: 320 x 568, 393 x 852, 852 x 393 and 768 x 1024;
  English/Arabic and 1x/2x text, with both themes for auth screens.
- Additional scenarios: 320 x 568 with a keyboard and 2x text, Arabic
  375 x 667 with a notch/keyboard, and Arabic 844 x 390 with side insets.
- Native iPhone 16 Pro / iOS 18.6: English and Arabic/dark captures, sign-in to
  signup to UAE PASS to mobile sign-in, fresh route history, email mode, keyboard
  input, pending-service feedback, and status-bar-safe scroll positioning.
- Android dev debug APK built successfully. No Android device/emulator was
  connected during this review; Android visual/device behavior is not certified.
- Forty local image/SVG files are nonempty. SVG intrinsic dimensions, rendered
  placements and callsites were checked. No temporary Figma URLs or local fixed
  font-size overrides remain in these feature widgets.

Visual evidence:

- `output/reviews/onboarding-figma-comparison.png`: normalized Figma and widget
  previews. The Figma side includes mock system bars; Flutter reserves their space.
- `output/reviews/onboarding-native-review.png`: four English/light and four
  Arabic/dark simulator views. Long forms require scrolling for their footers.
- Native captures: `output/screenshots/review-*.png`.

Reproduce the native review:

```sh
flutter drive --driver=test_driver/design_screenshots.dart \
  --target=integration_test/onboarding_review_test.dart \
  --flavor dev -d <ios-simulator-id>
```
