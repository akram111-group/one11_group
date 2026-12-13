# Calculator — family members

Source: [Figma 39:7650](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=39-7650).

Step 2 Continue opens step 3 with the exact programme, nationality and age.
The shared scaffold shows full progress, 3 of 3, the Figma heading, four rounded
counter rows, the live total and See my estimate. Figma reference selections
are spouse 1, children under 18 2, children 18–30 0, parents 0. The total includes
the main applicant, initially four people. The spouse increase and zero-count
decrease controls have the source's 30% disabled appearance.

The page uses the existing typography, responsive spacing, theme surfaces and
native safe areas. Rows are 60 units high at the reference size, with 40-unit
visual circles inside 48-unit touch targets. Long labels and large text put the
label above the controls. Content scrolls when needed; the footer stays at the
bottom when it fits. English, Arabic RTL and both themes are supported. Counter
labels, actions and changing totals are exposed to accessibility services.

Draft counts survive Back to applicant details and programme selection, and are
validated against the current programme's options on re-entry. They stay only
in calculator memory. `CalculatorRepository.getHouseholdOptions(programmeId)`
is the API boundary. The bundled preview sets spouse maximum 1 to match Figma;
Parents stop at 2 as requested; the children counters have a preview input maximum of 20. These are replaceable UI
configuration, not eligibility or legal rules. No formula, fee or endpoint is
invented. `CalculatorEstimateRequest` carries applicant details and household
counts to an optional estimate callback. The default action now opens CalculatorResultRoute. See calculator_estimate.md
for the reference-only price snapshot and API boundary.

## Original asset mapping

All files below are unchanged SVG exports under assets/icons/svg/calculator.
Each counter has its own source export; none is substituted with a drawn icon.
BaseSvgIcon preserves the source root geometry. Native status bars replace the
drawn phone chrome. The existing exact matching Back asset is reused.

| Slot | Source node | File | Original → slot |
| --- | --- | --- | --- |
| Spouse decrease | 39:7593 | spouse_minus.svg | 15.6797² → 16.8 |
| Spouse increase | 39:7599 | spouse_plus.svg | 15.6797² → 16.8 |
| Under-18 decrease | 39:7606 | child_under18_minus.svg | 15.6797² → 16.8 |
| Under-18 increase | 39:7611 | child_under18_plus.svg | 15.6797² → 16.8 |
| Adult child decrease | 39:7618 | child_adult_minus.svg | 15.6797² → 16.8 |
| Adult child increase | 39:7623 | child_adult_plus.svg | 15.6797² → 16.8 |
| Parent decrease | 39:7630 | parent_minus.svg | 15.6797² → 16.8 |
| Parent increase | 39:7635 | parent_plus.svg | 15.6797² → 16.8 |
| Estimate arrow | 39:7648 | estimate_arrow.svg | 14.9358² → 16 |
| Back | 39:7570 | ../account_details/back.svg | 18.6697² → 20 |

## Verification

Calculator host tests cover five sizes (280×653, 320×568, 393×852, 568×320,
768×1024), both languages/themes and 1×/2×/3× text. Interaction checks include
live totals, disabled bounds, exact typed estimate handoff, immutable drafts,
refresh retention and normalization against current options. Native integration
covers the real flow through all three steps and retention after returning to
step 1, plus English and Arabic/dark screenshots.

Verified: 1,034 regression tests pass, including 193 calculator checks.
Static analysis reports no issues. Native iPhone 16 Pro / iOS 18.6 integration
passes and the Android dev debug APK builds. Android device rendering and real
API responses remain unverified. Captures are in
output/screenshots/calculator-household-ios-{en,retained,ar-dark}.png.

Latest review: Parents are limited to 0–2. Tapping + again at 2 and − again at
0 leaves the count and application total unchanged. Host and native iPhone
checks cover 0 → 2 → 0, plus total updates. All 261 calculator checks pass and
analysis is clean. Review captures are calculator-review-ios-{programmes,
applicant,household,parents-limit}.png in output/screenshots.
