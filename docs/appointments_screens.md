# Appointments Calendar and List

[Figma section](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/-Updated--111-Group-App-UI-Improvement-4--Copy-?node-id=1106-4225) · [Calendar](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/-Updated--111-Group-App-UI-Improvement-4--Copy-?node-id=1106-4640) · [appointment list](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/-Updated--111-Group-App-UI-Improvement-4--Copy-?node-id=1106-4912)

The Appointments tab and Home’s Calendar shortcut open the same views. Both keep the shared five-tab bar with Services in the center. Selecting an event opens its details. Book starts a client appointment request. Appointment details have a single action, **Share appointment**.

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

Production uses the authenticated Retrofit client and an AppointmentsRepositoryImpl
per screen session. Clients load `GET /api/calendar` and
`GET /api/all-applications-appointment` in parallel. Only the verified client's
own standalone rows from `data.appointments` are merged by appointment ID.
The calendar remains authoritative for linked applications. Staff use the calendar
alone. Neither endpoint provides date ranges or pagination. Switching views
reuses the merged data. Pull-to-refresh reloads both feeds for clients. A partial
load warning appears if standalone requests cannot be loaded. The backend scopes results to the
caller. No Owner-only assignee filter is sent. The Figma examples are isolated
to design previews and tests.

The supplied Postman timestamps have no timezone. The app assumes the same UAE
office offset (UTC+4) as the design data, preserves the displayed wall time and
uses UTC instants for upcoming/past comparisons. Backend confirmation is pending.
The service name uses Arabic with English fallback. Cards show available status
and application reference. When supplied, `type` identifies virtual, physical
and phone meetings. Calendar examples omit this field.

`appMainId` and `appSubId` are public application references. Postman shows
numbers, while the dev calendar also returns prefixed codes such as
`CASE-0042`. Preserve the reference text, including leading zeros, for display,
detail requests and response matching. The appointment ID and the application
database key used for booking remain numeric.

Selecting a linked calendar event requests `GET /api/appointment-details` with
`appointmentId` and exactly one of `appSubId` or `appMainId`. A supplied sub ID
takes precedence to avoid loading a different family member. Unlinked events show
their calendar summary locally. Missing results and empty appointment arrays show
an unavailable message. A failed request can be retried. The app rejects mismatched
application and appointment IDs and requests details only for the current calendar.
**Meeting with** uses the assigned person's `company_user.name`. When the
name is absent, the sheet displays **Agent not specified**. The numeric agent
ID is used only to request the same agent when changing a time.

**Share appointment** opens the device share sheet with the service, agent
label, date, UAE time, meeting type and status as available in English or
Arabic. The summary excludes application references, IDs, contact details,
locations, notes and meeting links. Choose an installed app and recipient in the system share sheet.
Sharing does not send a booking request.

Postman documents two backend limitations. Empty calendars can also represent a
server error, and the detail endpoint needs server-side ownership checks and a
reduced response. Mobile selection checks cannot enforce authorization on the API.

AppointmentsBloc maintains month, selection, actual current date/time and
independent month/day/list request states. It initially selects the next marked
date in the current month when available. Month changes clamp the selected day
for shorter months. Request revisions ignore stale month/day responses and
closed screens. Refresh retains successful content and surfaces errors. If the
initial load fails, the message and retry action are centered under the view
tabs. The calendar grid and date heading stay hidden until retry. List items are
sorted into Upcoming (ascending) and Past
(descending) against their actual UTC start time. Only groups with appointments
are visible. When both are empty, the list shows one centered message.
Calendar selection survives
view changes, and tab changes preserve the active view and scroll.

Guests are directed to sign-in. Calendar allows Owner, Manager, Admin, Client
and Accounts. A fresh guard check is consumed once for the initial load.
Guests never fetch personal appointment data. Auth status/revision changes replace
the feature bloc, clearing private appointments and ignoring late results.
The active Calendar/List choice survives this transition. Resume updates today
and List classification without unexpectedly changing the selected month.

The October 29/30 display uses an injected fixture clock only in tests/previews.
The production clock uses the real current date; its today indicator is never
hardcoded to the Figma date. Native preview authentication uses memory-only test
tokens, not the user's keychain or real appointments.

## Schedule an Appointment

The clock, form, review, calendar, list, appointment details and share message use localised 12-hour UAE time. The clock supports dial and keyboard input. Requests still send 24-hour `HH:mm` values, so 3:25 PM is sent as `15:25`. Weekday hours remain 9:00 AM through 6:00 PM.

Calendar and List open the same [scheduling form](../lib/features/appointments/presentation/screens/appointment_schedule_screen.dart) from the gold calendar-plus button. The [Figma form](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1146-4153) links to Support and the [submission confirmation](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1147-4468). The prototype's **View Application** action returns to Calendar. The app selects the requested day and refreshes the appointments after a submission. A new service shows the returned application reference. For appointment-only and existing-application requests, the API returns no new reference. The confirmation shows the requested date and UAE time, meeting type, office location if applicable, and agent preference. The time remains subject to review. Closing the confirmation returns to the originating view without reopening the form.

The Appointments tab retains its sign-in and role checks. A new service request does not require an existing application. The [scheduling repository](../lib/features/appointments/data/repositories/appointment_schedule_repository.dart) reuses the profile for up to 30 seconds in the same sign-in session to prefill the form. For clients, the service and upload-limit requests run together only when the service picker opens.

- `GET /api/appointment-form` supplies service IDs, names, slugs and dialing codes.
- `GET /api/profile` prefills names and contact details. The public submission endpoint associates an account by email and mobile, so the app checks the entered contact details against the signed-in profile.
- `GET /api/service-form/upload-limits` can lower the mobile limit of 10 MB for one optional PDF, JPEG or PNG.

**Submit** sends a single multipart `POST /api/service-form` with `isappointment=1`, `app_type=indiv`, service ID, contact information, meeting method and UAE date and time. In-person requests can include a location. The form supports an optional document and up to 255 characters of notes. The biometrics service also receives a per-form submission key. A live submission can create a new application and pending appointment and trigger notifications.

Confirmation requires HTTP 200, `success: true` and `app_main_id`. Validation errors keep the draft open. An ambiguous response closes the submission path and asks the user to check their email and calendar before trying again. Form values and documents stay in memory.

The [scheduling tests](../test/appointment_schedule_test.dart) isolate all reads and writes with a mock HTTP adapter. Only the public option and upload-limit endpoints were checked against the development server for this change.

## Direct requests, linked applications and rescheduling

The full-screen scheduling form defaults to **Appointment only** for clients. The **Agent** field below Email opens a dialog. Tapping one name applies it immediately and closes the dialog. Dismissing the dialog keeps the previous choice. The request shows read-only contact information from the signed-in profile. The server identifies the client from the session. This path does not submit a service application. Choosing a new service enables editable contact fields, documents and notes. The agent selection stays in the appointment draft. The service picker also includes **Book for an existing application**.

For linked bookings, the [request form](../lib/features/appointments/presentation/screens/appointment_booking_screen.dart) uses the client’s own applications. The app asks for an application when several are available. For a new appointment, the user chooses a weekday and time from 09:00 through 18:00 UAE time, then a video call, phone call or office visit. Office visits require a location. These are requested times. The backend provides no confirmed slot inventory for this flow.

The [booking repository](../lib/features/appointments/data/repositories/appointment_booking_repository_impl.dart) rechecks the Client role, application link, session and time before writing. It sends one authenticated JSON request after review.

- A new request uses `PUT /api/appointments/0`. Only a linked request sends the application's numeric database ID in `application_id`.
- The rescheduling API remains implemented but has no entry point in appointment details. A change uses `PUT /api/appointments/{appointmentId}` after reloading the current calendar and matching the linked details, application database ID, time and status. The form keeps the application fixed. The server copies the original appointment into a new pending row and leaves the original active.
- Requests use `date`, `time`, capitalized `type` and a trimmed `location` for physical visits.
- The agent picker calls authenticated `GET /api/admin-users` on first open. It retains only positive IDs and names in the form, preserving API order. The list does not indicate availability. The backend should return a reduced response because Postman documents unnecessary staff fields.
- The review step shows the selected name. The PUT sends a single-element array in `admin_id`. **Any available agent** omits this field. An empty array would create no appointment. When requesting the original agent, the app also rechecks that assignment before submission.
- Agent selection applies to direct requests, existing applications and rescheduling. The separate `POST /api/service-form` endpoint has no documented agent field.
- Only HTTP 200 with boolean `success: true` confirms receipt. Explicit rejection returns to editing. An ambiguous response prompts the user to check Calendar and prevents automatic resubmission. After submission, Calendar selects the requested date and refreshes the shared List.

The supplied contract reports missing server-side ownership checks and no idempotency protection on this PUT. The backend must enforce ownership and handle duplicates before production rollout. A stale ID can create a new record if the appointment disappears between verification and submission.

## Backend verification

The [booking tests](../test/appointment_booking_test.dart) use an in-memory HTTP adapter. They cover request bodies, UAE hours, client and session checks, rejection and uncertain outcomes, Calendar and List refresh, and English and Arabic forms. No live appointment was created or rescheduled during this check.


The development server returned JSON with HTTP 401 for both unauthenticated GET
requests. Authorized responses were exercised with isolated HTTP fixtures based
on the supplied collection. On 24 December 2026, the [signed-in dev check](backend_home.md)
confirmed live Calendar access and empty Calendar and List views. A linked
appointment is still needed to check the detail endpoint live.

The focused suite passed 198 checks including Calendar, Home access, role
changes, session expiry, application identity, time boundaries and navigation.
The iPhone 16 Pro Max simulator passed English/light and Arabic/dark flows for
Calendar and List, opening details, empty results, retry and logout. The native
test target is `integration_test/appointments_backend_test.dart`.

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
