# Appointments Calendar and List

Sources: [Calendar 67:29737](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=67-29737)
and [List 67:30164](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=67-30164).
The supplied next-screen link, 67:29985, selects the status bar inside that List
frame; its enclosing frame was resolved through the Figma page metadata.

The existing Appointments tab now renders both views. Home's Calendar shortcut
opens the same destination. The shared five-tab bottom navigation, including
Services, is retained according to the earlier user instruction; the source's
separate floating Services button and four-tab bar are superseded. Book and
appointment-detail screens remain pending their separate designs. Their controls
currently use the shared unavailable-page message and create no bookings.

## Layout

Dimensions are normalized from the source's 366.86×795.33 inner viewport to the
app's 393×852 reference viewport. Content is capped at 480, with responsive 24-unit
page margins. Poppins is resolved through the existing shared spMin convention:
title 26 bold/1.25; description 14.5 light/1.5; view labels 13.5 semibold/1.5;
month 15 bold/1.5; weekdays 11 semibold/1.5; day numbers 14 medium/1.5, bold when
selected/today; section headings 12.5 semibold/1.5; appointment titles 14.5
semibold/1.5; metadata 12.5 light/1.5. List badges use a 10 semibold/1 month and
16 bold/1.25 day. Original SVGs are used with unchanged bytes and root dimensions.

The Book circle is 44 with a 22-unit glyph and 48-unit touch target. View controls
reserve 48-unit hit areas around the source's 44-unit track and 36-unit selected
surface. The calendar has radius 22 and 16-unit horizontal insets. The 36-unit
month circles use 48-unit targets; compensating top/header gaps preserve the
source's visual positions. Seven Monday-first columns support four/five/six week
months, leap years and year transitions. Day circles are 36, dots 6, row minimum
48 and row gaps 4. Actual today has a gold outline; selection has a gold fill.

Narrow screens keep all seven columns at normal text size. Enlarged text grows
day circles/rows and enables horizontal scrolling of the weekday/grid together;
selection is revealed horizontally without moving the outer page. Metadata and
headlines wrap. List rows stack the badge above content when text becomes too
large for a compact row. Calendar and List have separate scroll controllers and
PageStorage keys. Both themes and Arabic RTL are supported; the weekday initials,
numbers, dates and labels are localized, and directional arrows mirror.

Selected-day cards and List groups have radius 22. List rows use 48-unit date
badges, radius 12, 14-unit gaps, 16-unit group insets and 14-unit vertical padding.
Groups use the existing outline color for 1-unit separators, 8-unit heading gaps
and 24-unit section separation. Page bottom clearance includes the actual shared
navigation height and device inset, so appointments scroll above the bar.

## State and API boundary

AppointmentsRepository exposes getMonth, getDay and getList; no endpoint or
booking mutation is invented. Appointment models separate UTC start time and
the office offset used for calendar/time display. Calendar markers and all five
reference rows come from the same bundled Figma data: wealth review, biometrics,
due diligence, CBI consultation and attestation drop-off. Real account data and
server pagination/status rules await the API contract.

AppointmentsCubit maintains month, selection, actual current date/time and
independent month/day/list request states. It initially selects the next marked
date in the current month when available. Month changes clamp the selected day
for shorter months. Request revisions ignore stale month/day responses and
closed screens. Refresh retains successful content and surfaces errors; initial
errors support retry. List items are sorted into Upcoming (ascending) and Past
(descending) against their actual UTC start time. Calendar selection survives
view changes, and tab changes preserve the active view and scroll.

Guests can browse an empty calendar and sign in through the existing auth route;
they never fetch personal appointment data. Auth status/revision changes replace
the feature cubit, clearing private appointments and ignoring late results.
The active Calendar/List choice survives this transition. Resume updates today
and List classification without unexpectedly changing the selected month.

The October 29/30 display uses an injected fixture clock only in tests/previews.
The production clock uses the real current date; its today indicator is never
hardcoded to the Figma date. Native preview authentication uses memory-only test
tokens, not the user's keychain or real appointments.

## Original icon mapping

All 25 SVGs live in assets/icons/svg/appointments. Back/next/chevrons/toggle glyphs
have 14.9358² roots and render at 16²; time/video/office glyphs have 12.1353² roots
and render at 13². Book has a 20.5367² root and renders at 22². BaseSvgIcon reserves
finite slots and preserves root geometry. Native status bars replace drawn chrome.

| Calendar slot | Node | File |
| --- | --- | --- |
| Book | 67:29479 | book.svg |
| Calendar selected | 67:29483 | calendar.svg |
| List inactive | 67:29488 | list.svg |
| Previous month | 67:29495 | previous_month.svg |
| Next month | 67:29501 | next_month.svg |
| Time | 67:29695 | time.svg |
| Video call | 67:29699 | video.svg |
| Row chevron | 67:29702 | appointment_chevron.svg |

| List slot | Nodes | Files |
| --- | --- | --- |
| Calendar inactive / List selected | 67:30013 / 67:30018 | calendar_inactive.svg / list_active.svg |
| Wealth review | 67:30041 / 67:30045 / 67:30048 | wealth_time.svg / wealth_video.svg / wealth_chevron.svg |
| Biometrics | 67:30061 / 67:30064 / 67:30067 | biometrics_time.svg / biometrics_office.svg / biometrics_chevron.svg |
| Due diligence | 67:30080 / 67:30083 / 67:30086 | diligence_time.svg / diligence_video.svg / diligence_chevron.svg |
| CBI | 67:30104 / 67:30107 / 67:30110 | cbi_time.svg / cbi_office.svg / cbi_chevron.svg |
| Attestation | 67:30123 / 67:30126 / 67:30129 | attestation_time.svg / attestation_office.svg / attestation_chevron.svg |

The List frame reuses the same Book export (2fb6816d4bc419d9). Unknown future API
IDs use the corresponding original time/video/office/chevron role icons.

## Verification

137 focused checks pass: 120 Calendar/List layout combinations across five sizes
(280×653, 320×568, 393×852, 568×320, 768×1024), English/Arabic, light/dark and
1×/2×/3× text; six UI interaction/typography/auth/retry/state checks; and eleven
calendar/request/time logic checks. Native integration covers date selection,
month changes, Calendar/List switching, source rows, bottom clearance, Arabic and
dark mode. Live simulator rendering was also inspected with all icons present.

Final validation: all 1,575 regression tests pass, Flutter analysis is clean,
the Android dev debug APK builds, and the native iPhone flow passes. Android
runtime testing remains pending a connected Android device/emulator. Captures
are saved under output/screenshots/appointments-*.png.
