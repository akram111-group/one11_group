# Calculator — estimate summary

Source: [Figma 40:8218](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=40-8218).
Full frame: [Calculator step 4, 40:8320](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=40-8320).
This frame contains the same 40:8218 screen and original asset layers.

Step 3 See my estimate passes its exact programme, nationality, age and family
counts into CalculatorResultRoute. The result shows the centered calculator
header, Back/Close, gold summary, three cost rows, indicative-cost footnote,
consultation button and Start over. Native status bars and safe areas replace
the source phone chrome. Original icons, shared colors and typography, responsive
wMin/hMax spacing and the existing button component are reused. Content caps at
480 logical units and scrolls when needed. Both languages and themes are supported;
narrow screens and large text stack cost-row details to keep them readable.

Back returns to family selection with drafts intact. Close removes the calculator
routes and returns to its origin. Start over replaces step 1 with a fresh widget
key, discarding all programme/applicant/family drafts. Navigation guards prevent
repeated taps from opening duplicate result screens. The consultation button
provides a typed callback carrying CalculatorEstimateRequest. Its default uses
the existing unavailable-page message until the booking flow is provided; it
does not create an appointment or claim a booking succeeded.

## Data boundary

The calculator loads `GET /program-calculator/programs` and `GET /program-calculator/nationality`. The household form collects each member’s age and relationship. `POST /program-calculator` receives `programm_id`, `nationality_id`, `age` and optional `familyMembers`. The client displays the cost and breakdown for each returned option or the eligibility message. Retry keeps the original input.

The original three-row Figma summary is a test fixture. Production uses the returned options and never derives prices from the example.

## Original assets

All eight SVG files below are unmodified exports in assets/icons/svg/calculator.
Source root geometry remains unchanged; BaseSvgIcon scales the outer slot.

| Slot | Source node | File | Original → slot |
| --- | --- | --- | --- |
| Back | 40:8238 | result_back.svg | 16.8027² → 18 |
| Close | 40:8244 | result_close.svg | 14.9358² → 16 |
| Total | 40:8249 | result_total.svg | 33.6055² → 36 |
| Investment | 40:8266 | result_investment.svg | 22.4037² → 24 |
| Family | 40:8281 | result_family.svg | 22.4037² → 24 |
| Fees | 40:8293 | result_fees.svg | 22.4037² → 24 |
| Consultation | 40:8351 | result_consultation.svg | 18.6697² → 20 |
| Start over | 40:8355 | result_restart.svg | 14.0023² → 15 |

Back is mirrored in Arabic. The circular header surfaces are 36 units inside
48-unit hit areas; the total icon surface is 64 units and row surfaces 44 units.

## Verification

Host checks cover five viewport sizes (280×653, 320×568, 393×852, 568×320,
768×1024), both languages/themes and 1×/2×/3× text. Behavior checks cover exact
reference rendering, consultation handoff, changed-input price rejection,
error retry, restarting and closing. Native integration exercises all four
screens, source rendering, Back retention, changed-input unavailable state,
restart after changing a draft, Close to Home and Arabic/dark rendering.

Verified: 1,100 regression tests pass, including 259 calculator checks.
Static analysis reports no issues. Native iPhone 16 Pro / iOS 18.6 integration
passes and the Android dev debug APK builds. Android device rendering and live
pricing/booking APIs remain unverified. Screenshots:
output/screenshots/calculator-result-ios-{en,ar-dark}.png.
