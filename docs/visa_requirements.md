# Visa — requirements result

Source: [Visa result 45:9230](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=45-9230).
The supplied [45:9091](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=45-9091)
is its Share button. Page metadata identifies the enclosing result frame.

Visa input Check requirements opens VisaRequirementsRoute with the exact typed
passport/destination/optional-residency request. Back preserves those inputs.
A navigation guard prevents duplicate result routes from repeated Check taps.
The result includes the route summary, 28-unit status heading, 14.5-unit subtitle,
three white sections on the gray page, source attribution and inline application
CTA at the end of the full scroll. Native safe areas replace drawn phone chrome.
The page caps at 480 logical units. Long titles and route labels wrap; all
sections remain reachable with large text, narrow screens, landscape and tablets.
Arabic reverses navigation/flight arrows and row alignment. Shared dark colors,
responsive spacing, typography and finite SVG geometry are reused.

Section margins and padding are 20 units, radius 22, headings 17 bold, row gaps
16 and icon/text gaps 14. Icon tiles are 40 units with radius 12 and source pale
gold fill. Row titles are 14.5 semibold; body text is 13 light with 1.625 line
height. The link uses 13 semibold underlined text. Back uses a 40-unit visual
circle inside a 48-unit target. Share has a 14-unit icon, 12.5 semibold label,
source white pill, thin border and source shadows. The gold application CTA
uses shared button typography, responsive padding and the source icon at the
opposite edge. It scrolls with the page as in Figma.

## Data and actions

VisaRepository.getRequirements(request) returns either Failure,
VisaRequirementsUnavailable, or VisaRequirements. Requirement sections/items
have stable IDs, typed icon roles, English/Arabic text, optional URI/link label
and an isReference marker. All collections are immutable. This keeps entry,
document and health content out of presentation widgets. The only bundled rule
snapshot is the exact Figma UAE → Angola combination with no residency permit.
Different inputs return unavailable; they never reuse this snapshot. No entry
rule, exemption, document validity, health guidance, timestamp or live IATA
response is inferred or verified. This is a design preview pending the API.

Share delegates to the existing AppShareUtils/native share sheet with its anchor
for iPad. The payload includes the displayed route, optional permit, every
section/item/link and attribution. Reference data includes an explicit design
preview qualification in shared text. Opening/cancelling the sheet does not
send to a recipient automatically. Repeated taps are blocked while sharing;
exceptions report a localized error and re-enable the control.

The source application link is https://smevisa.gov.ao. LauncherUtils opens an
HTTP(S) URL externally only after the user taps; unsupported schemes/empty hosts
are rejected, and launch failures show a localized error. The website's content
or availability is not asserted. Help me apply offers a typed onApply callback;
the default uses the shared unavailable-page message until the application flow
is supplied. It never submits an application or claims one was created.

## Original asset mapping

All eleven SVG files are unchanged exports in assets/icons/svg/visa. BaseSvgIcon
preserves their root geometry and scales the outer slot. The existing Back SVG
is an exact match. Route flags are the original country emoji, supplied by data.

| Slot | Figma node | File | Original → slot |
| --- | --- | --- | --- |
| Share | 45:9092 | share.svg | 13.0688² → 14 |
| Flight | 45:9100 | flight.svg | 12.1353² → 13 |
| Visa | 45:9120 | visa_requirement.svg | 20.5367² → 22 |
| Online | 45:9133 | online.svg | 20.5367² → 22 |
| External link | 45:9144 | external.svg | 12.1353² → 13 |
| Resident exemption | 45:9150 | resident_exemption.svg | 20.5367² → 22 |
| Travel document | 45:9168 | travel_document.svg | 20.5367² → 22 |
| Arrival | 45:9179 | arrival.svg | 20.5367² → 22 |
| Health | 45:9196 | health.svg | 20.5367² → 22 |
| Prevention | 45:9207 | prevention.svg | 20.5367² → 22 |
| Apply help | 45:9228 | apply_help.svg | 20.5367² → 22 |
| Back | 45:9089 | ../account_details/back.svg | 18.6697² → 20 |

## Verification

All 1,237 regression tests pass, including 135 Visa checks. Static analysis is
clean. Layout coverage spans five sizes from 280-wide through landscape/tablet,
both languages/themes, and 1×/2×/3× text. Tests cover typed application handoff,
complete share payload/reference context, share failure recovery, exact external
URL, unsafe scheme rejection, unavailable inputs and error retry.

Native iPhone 16 Pro / iOS 18.6 integration covers the actual input-to-result
navigation, full scroll, English and Arabic/dark screenshots, changed inputs
returning unavailable and Back preserving country choices. Outbound share/link
actions are captured by test fixtures; no information is sent and no browser is
launched during tests. The production handlers delegate to existing native
share/launcher utilities. Android dev debug APK builds successfully. Android
device rendering and live IATA/application APIs remain unverified.

Captures: output/screenshots/visa-requirements-ios-{en,bottom,ar-dark,ar-dark-bottom}.png.
