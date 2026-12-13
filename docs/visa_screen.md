# Visa — entry requirements inputs

Source: [Figma 45:9539](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=45-9539).
The inner screen is 45:9461. Native status bars and safe areas replace the drawn
phone chrome. This implementation covers the supplied input screen only.

Home's Visa shortcut opens VisaRoute. The screen reuses AccountEditorScaffold,
BaseElevatedButton, BaseSheet, BaseSvgIcon, existing theme surfaces and shared
responsive typography. It has a 40-unit back circle within a 48-unit target,
32-unit heading gap, 26-unit title, 14.5-unit supporting text and 24-unit margins.
The fields have a 56-unit minimum height, radius 14, 12-unit gaps, label 11.5 and
value 16. The effective horizontal inset of 17.5 includes Figma's 16-unit padding
and 1.5-unit transparent border. Vertical inset is 7.375 to retain the reference
field height. Larger text increases field height. The footer contains the 56-unit
Check requirements button, 16-unit gap and the source's IATA attribution text.
The 480-unit content cap, scrolling and bottom safe area keep controls reachable
on narrow screens, landscape, tablets and large text. Arabic mirrors Back and
selector chevrons while preserving country flags; dark mode uses shared colors.

## Interaction and API boundary

Figma defaults are UAE passport, no residency permit and Angola destination.
All three fields open the shared selector sheet. Residency can be cleared with
None. Dismissing a sheet retains its current value. Required empty or invalid
passport/destination selections disable Check. Accessibility exposes one label,
selected value and tap action per field; decorative icons and flags are excluded.
Selections survive catalogue refreshes while their IDs remain available.
Loading disables interactions, errors support Retry, and disposed screens ignore
late responses. Back returns to Home with its previous scroll offset.

VisaRepository.getOptions supplies independent passport, destination and permit
lists plus default IDs. The design repository contains ten reference countries
for demonstrating the selectors, not a complete travel or eligibility catalogue.
Names and country flags come from the data, not hardcoded selection widgets.
Replace this repository with the supplied catalogue API later. VisaCheckRequest
carries the exact passport, destination and optional permit to an optional onCheck
callback. No IATA integration, visa decision, exemption rule, endpoint, date or
result is invented. The default Check action now opens VisaRequirementsRoute with the selected
request. See visa_requirements.md for the reference snapshot and API boundary. No personal document is requested
or persisted. The IATA wording is retained from the design, not evidence of an
active data connection.

## Original asset mapping

All five files in assets/icons/svg/visa are unchanged Figma SVG exports.
BaseSvgIcon preserves root geometry and sizes the outer slot.

| Slot | Source node | File | Original → slot |
| --- | --- | --- | --- |
| Passport chevron | 45:9500 | visa/passport_chevron.svg | 14.9358² → 16 |
| Residency icon | 45:9503 | visa/residency.svg | 26.1376×20.5367 → 28×22 inside 28² slot |
| Residency chevron | 45:9510 | visa/residency_chevron.svg | 14.9358² → 16 |
| Destination chevron | 45:9520 | visa/destination_chevron.svg | 14.9358² → 16 |
| Check badge | 45:9530 | visa/check.svg | 18.6697² → 20 |
| Back (exact existing export) | 45:9478 | account_details/back.svg | 18.6697² → 20 |
| Passport flag | 45:9491 | Original 🇦🇪 Unicode emoji | 22-unit font in 28-unit slot |
| Destination flag | 45:9514 | Original 🇦🇴 Unicode emoji | 22-unit font in 28-unit slot |

## Verification

All 1,170 regression tests pass, including 68 Visa checks. Layout coverage uses
280×653, 320×568, 393×852, 568×320 and 768×1024; both languages/themes and
1×/2×/3× text with safe-area padding. Behavior checks cover typed handoff, all
selectors, optional clearing and sheet cancellation, missing choices, retry,
refresh retention, invalid IDs, late responses after Back and Home navigation.
Static analysis is clean. Native iPhone 16 Pro / iOS 18.6 checks pass for the
source rendering, permit add/remove, changing passport/destination, typed Check
handoff and Arabic/dark rendering. Captures:
output/screenshots/visa-ios-{en,residency,ar-dark}.png. The Android dev debug APK
builds successfully. Android device rendering
and live travel-rule APIs remain unverified.
