# Visa — requirements result

[Visa result frame 1106:553](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1106-553)
defines this screen. The help button links to [Support](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1106-845).

The Visa form runs the check and shows progress inside Check requirements.
Only a populated report opens `VisaRequirementsRoute`. The route receives
the report directly, so opening it makes no second request. Back preserves
the selections. Repeated taps during a check are ignored.
The result includes the route summary, 28-unit status heading, 14.5-unit subtitle,
white section cards on a gray page, source attribution and inline application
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

The form gets country codes from `GET /api/program-calculator/nationality`.
The form's `VisaRequirementsBloc` sends `POST /api/timatic/document-check` using the
[website's general check](https://app.111group.ae/Visa-Passport-Information).
Departure uses the residence country when selected and otherwise the passport
country. Arrival uses the selected destination. The [airport table](../lib/features/visa/data/datasources/local/visa_airports.dart)
matches the website. If either mapping is missing, the app shows the
unavailable state without submitting a request.

When there are no requirements to display, a centered dialog over the form
shows the selected route and a passport illustration. Contact support opens
the guarded Support route. Connection or server failures offer Try again
with the same inputs. Close dismisses either dialog and keeps all selections.
Share and the application help button appear only with a report.

The general check assumes a direct seven-day vacation with a return ticket,
the current timestamp for both endpoints and a reference passenger (birth
date 1990-01-01, gender M, birth country matching nationality, passport expiry
ten years from today). These values describe a sample traveler. No personal
trip or passport details are collected or saved by this lookup. A missing
residence sends an empty resident country code. The app preserves the selected
language and the feedback lookup uses passport and destination codes.

Each titled group with nested rules in `report.sections` gets a separate card.
Ungrouped rules share an entry requirements card. Empty cards are omitted.
Only recognized provider content is displayed. A client feedback message alone cannot establish travel requirements. The public API returned nested rules in both direct and document-specific regulations. Link descriptions are metadata and do not create extra requirements. The UAE to Angola design example is isolated to fixtures.

Share delegates to the existing AppShareUtils/native share sheet with its anchor
for iPad. The payload includes the displayed route, optional permit, every
section/item/link and attribution. Reference data includes an explicit design
preview qualification in shared text. Opening/cancelling the sheet does not
send to a recipient automatically. Repeated taps are blocked while sharing;
exceptions report a localized error and re-enable the control.

The source application link is https://smevisa.gov.ao. LauncherUtils opens an
HTTP(S) URL externally only after the user taps; unsupported schemes/empty hosts
are rejected, and launch failures show a localized error. The website's content
or availability is not asserted.

“Help me apply for this visa” opens the existing Support screen with a 200 ms
ease-out fade. The portal guard requests sign-in for guests and checks access.
Back returns to the result. This action never submits a ticket or an application.
Tests can override the navigation with the typed `onApply` callback.

## Asset mapping

All eleven SVG files are unchanged exports in assets/icons/svg/visa. BaseSvgIcon
preserves their root geometry and scales the outer slot. The existing Back SVG
is an exact match. Route flags are the original country emoji, supplied by data.

| Slot | Figma node | File | Original → slot |
| --- | --- | --- | --- |
| Share | 1106:575 | share.svg | 13.0688² → 14 |
| Flight | 1106:582 | flight.svg | 12.1353² → 13 |
| Visa | 1106:597 | visa_requirement.svg | 20.5367² → 22 |
| Online | 1106:608 | online.svg | 20.5367² → 22 |
| External link | 1106:620 | external.svg | 12.1353² → 13 |
| Resident exemption | 1106:624 | resident_exemption.svg | 20.5367² → 22 |
| Travel document | 1106:640 | travel_document.svg | 20.5367² → 22 |
| Arrival | 1106:650 | arrival.svg | 20.5367² → 22 |
| Health | 1106:666 | health.svg | 20.5367² → 22 |
| Prevention | 1106:676 | prevention.svg | 20.5367² → 22 |
| Apply help | 1106:691 | apply_help.svg | 20.5367² → 22 |
| Back | 1106:572 | ../account_details/back.svg | 18.6697² → 20 |

## Verification

On 28 December 2026 the mobile repository checked Algeria to Afghanistan
(ALG to KBL, no residence) once per environment. The development host
`app111.mutant.ae` returned HTTP 500 with no upstream response body. The
public host `app.111group.ae` returned HTTP 200 and the report parsed.
The requests used equivalent data apart from timestamps and generated IDs.
The development failure needs server-side investigation. The app keeps each
environment separate and displays a localized service error with manual retry.

Layout coverage spans five sizes from 280-wide through landscape/tablet,
both languages/themes, and 1×/2×/3× text. Tests cover guest sign-in, Support navigation,
complete share payload/reference context, share failure recovery, exact external
URL, unsafe scheme rejection, unavailable inputs and error retry.

Native iPhone 16 Pro / iOS 18.6 integration covers the actual input-to-result
navigation, full scroll, English and Arabic/dark screenshots, changed inputs
returning unavailable and Back preserving country choices. Outbound share/link
actions are captured by test fixtures; no information is sent and no browser is
launched during tests. The production handlers delegate to existing native
share/launcher utilities. Android dev debug APK builds successfully. Android
device rendering and live application submission remain unverified.

Captures: output/screenshots/visa-requirements-ios-{en,bottom,ar-dark,ar-dark-bottom}.png.
