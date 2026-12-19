# Calculator — applicant details

Source: [Figma 39:7319](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=39-7319).
The supplied node 39:7260 belongs to its status bar. Native status bars and safe areas replace the drawn device chrome.

Step 1 Continue opens this screen with the selected programme. Two-thirds progress,
localized heading, nationality field, age card and bottom Continue button follow
Figma. The default reference is United Arab Emirates, age 38. A scrollable
nationality sheet supports selection and dismissal; age buttons respect input
bounds. All controls have accessible labels and at least 48-unit touch targets.
The number and controls stack at large text sizes to avoid clipping. Shared
responsive spacing, typography, colors and finite SVG geometry are reused.
English, Arabic RTL and light/dark themes are supported.

The draft stays in the calculator's memory when navigating Back or reopening
step 2, including system Back. Closing the calculator discards it. Continue has
a typed programme/nationality/age handoff. The default route now opens step 3 with those details. Household counts survive
Back through step 1. No result or eligibility is calculated.

`CalculatorRepository.getApplicantOptions(programmeId)` separates API data from
presentation. The bundled reference list contains nine countries for previewing
selection, and is not a complete nationality or eligibility catalogue. The
0–120 limits are editable input bounds, not legal or programme eligibility rules.
Replace the repository data with API options and policies when supplied. No
profile data, credentials, endpoint or fee formula is invented or persisted.

## Original assets

SVG exports are unchanged. BaseSvgIcon uses the original view box and sizes the
outer slot; the nationality chevron rotates 90 degrees in its widget.

| Slot | Figma node | Local SVG | Original → slot |
| --- | --- | --- | --- |
| Nationality | 39:7284 | calculator/nationality.svg | 18.6697² → 20 |
| Nationality chevron | 39:7293 | calculator/nationality_chevron.svg | 14.9358² → 16 |
| Decrease age | 39:7301 | calculator/age_minus.svg | 20.5367² → 22 |
| Increase age | 39:7307 | calculator/age_plus.svg | 20.5367² → 22 |
| Continue | 39:7317 | calculator/continue_arrow.svg | 14.9358² → 16 |
| Back | 39:7266 | account_details/back.svg | 18.6697² → 20 |

Asset paths are relative to assets/icons/svg. Existing matching Back and Continue
assets are reused. There is no visible slider in the reference screenshot.

## Verification

Host checks exercise five viewport sizes from 280-wide to tablet and landscape,
both languages/themes and 1×/2×/3× text, selector interaction, age limits,
invalid selection, draft refresh and exact typed handoff. Native integration
checks the actual step-1-to-step-2 route, age and nationality changes, Back and
re-entry retention, and Arabic/dark rendering. API behavior remains pending
backend integration.

Verified: analyzer clean; 971 regression tests pass (130 calculator checks).
iPhone 16 Pro / iOS 18.6 integration passes; the Android dev debug APK builds.
Android device rendering and real API behavior have not been verified.
Screenshots: output/screenshots/calculator-applicant-ios-{en,retained,ar-dark}.png.

Review: nationality accessibility exposes one label and one selected value,
with an explicit tap action and disabled state; child text is excluded from
its screen-reader description to avoid duplicate announcements.
