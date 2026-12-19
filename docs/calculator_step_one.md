# Programme calculator — step 1

Source: [calculator step 1, 36:7020](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=36-7020).
The supplied node 36:6926 is its status bar; page metadata identifies the enclosing
frame. Step 2 was subsequently supplied and is documented in calculator_step_two.md. Native safe areas/status bars replace the drawn phone chrome.

Home's Calculator shortcut opens the route. The screen has a circular Back
control, one-third progress indicator, localized 1 of 3 pill, 26-unit heading,
14.5-unit supporting text, four programme cards and a 56-unit Continue pill.
Page margins are 24 units, the card grid gap is 12, image height is 125, card
radius is 18 and card padding is 12. Shared typography, colors, wMin/hMax spacing,
BaseSvgIcon and BaseElevatedButton are reused.

Rows use intrinsic content heights, preserving two aligned columns on standard
phones. Shorter card content is centered as in the source. Narrow screens and
enlarged text switch to one column so text remains readable. Wide content caps
at 480 logical units. The footer stays at the bottom when content fits and scrolls
on small screens. Arabic reverses layout/arrow directions while retaining image
orientation and readable currency values. Dark mode uses the existing palette.

## Selection and next-step boundary

Exactly one catalogue programme may be selected. St Kitts & Nevis is the explicit
Figma default. The selected card has a gold border, check circle and Selected
badge; other images use 75% opacity and outlined selection circles. The entire
card is an accessible button. Selection survives catalogue refreshes when its ID
still exists. Invalid/default IDs and empty catalogues do not silently invent a
selection, and Continue stays disabled until a valid programme is available.
Failures support retry; refresh failures retain the previous selection.

CalculatorScreen.onContinue receives the exact selected CalculatorProgramme when
a custom handoff is supplied. The default route opens CalculatorApplicantRoute
with that programme and retains the in-memory applicant draft across Back.
Calculations, comparison and results await their separate designs and APIs.

## API preparation and reference data

CalculatorRepository.getCatalogue returns CalculatorCatalogue. Each programme
has an opaque ID, English/optional Arabic name, typed category, integer minimum
investment, currency code and image URI. The catalogue may specify an initial
programme ID. Asset and remote image providers are supported. Replacing the
repository is sufficient to supply real programme data without changing the UI.

DesignCalculatorRepository reads bundled CalculatorDesignContent, following the
existing public Home catalogue pattern. Its programme names and amounts are
copied from Figma only: USD 250,000, 230,000, 400,000 and 500,000. These are design
reference figures, not verified live prices, legal eligibility rules or a quoted
cost. No calculation formula, fee, API endpoint or server response is invented.
Production catalogue/rate integration remains pending the supplied contracts.

## Original assets

The four original Figma images were downloaded and matched by SHA-256 against
existing assets. All four are byte-identical, so existing files are reused. The
two calculator SVGs are unchanged, local and non-empty. Original root bounds are
retained through BaseSvgIcon. No temporary Figma URLs appear at runtime.

| Design slot | Figma node | Exact local file | Geometry |
| --- | --- | --- | --- |
| St Kitts & Nevis image | 36:6960 | assets/icons/png/welcome/citizenship.png | 125 high, cover |
| Antigua & Barbuda image | 36:6979 | assets/icons/png/welcome/residency.png | 125 high, cover |
| Türkiye image | 36:6991 | assets/icons/png/welcome/advisory.png | 125 high, cover |
| Portugal image | 36:7003 | assets/icons/png/welcome/real_estate.png | 125 high, cover |
| Back | 36:6942 | assets/icons/svg/account_details/back.svg | 18.6697² → 20 |
| Selected check | 36:6962 | assets/icons/svg/calculator/selected.svg | 14.0023² → 15 |
| Continue chevron | 36:7018 | assets/icons/svg/calculator/continue_arrow.svg | 14.9358² → 16 |

## Verification

The full regression suite passes 908 tests, including 67 calculator checks.
Layout coverage includes 280×653, 320×568, 393×852, 568×320 and 768×1024;
English/Arabic, light/dark and 1×/2×/3× text. Behavior checks cover exclusive
selection, exact typed Continue handoff, invalid/missing defaults, empty/failing
catalogues, retry, refresh retention, unknown ID rejection, late responses after
Back and Home shortcut/scroll preservation. Analyzer is clean.

Native iPhone 16 Pro / iOS 18.6 checks pass for the source default rendering,
selecting Antigua & Barbuda, Continue callback and Arabic/dark rendering. Captures:
output/screenshots/calculator-ios-{en,selected-antigua,ar-dark}.png.
The Android dev debug APK builds. Android device rendering and production API
catalogue/rates remain unverified. The calculator_preview.dart target opens this
step directly with the same bundled design content, without calculations.
