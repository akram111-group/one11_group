# Support

The client API is now connected. See [ticket integration](backend_support_tickets.md)
for current contracts, validation, attachment limitations and test results.

Source: [Figma 70:31214](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=70-31214).

Home's Support shortcut and Account's Technical support row open the public
Support route. Back returns to the previous page. The screen composes the shared
AccountEditorScaffold with Support-specific spacing: 16 units before the heading,
4 before its description, 24 before contacts and 40 at the bottom. Existing
Personal details and PIN spacing defaults remain unchanged. Native safe areas
replace Figma's drawn phone chrome. The content caps at 480 logical units,
scrolls with the keyboard and supports Arabic, dark mode and enlarged text.

Contact rows, pill tabs, topic chips, message field, screenshot action, yellow
Open ticket button, Visit us card and all seven social icons follow the supplied
frame. Topic chips wrap; social buttons wrap on small screens. Touch targets may
add space around the source's smaller visual controls. The Visit us image is the
designed gray panel with a location marker, not an invented live map.

## Ticket flow

The form requires a topic and a nonblank message. Message whitespace is trimmed.
An optional JPG/PNG screenshot uses the existing validated gallery picker, up to
5 MB; cancellation preserves the draft and the attachment can be removed. Image
bytes remain in memory until submission and are not persisted locally.

SupportRepository.createTicket accepts SupportTicketInput and an optional
SupportScreenshot, returning the server-created SupportTicket. getTickets returns
the member's ticket records. SupportRepositoryImpl connects the supplied client
endpoints; no successful receipt, reference or ticket count is invented. Topics
are retained as a prefix in the API's single message field. The API has no file
field, so production shows an attachment-unavailable note instead of the picker.

Contacts and the new-ticket draft are public. Private tickets load only when
signed in. My tickets prompts guests to sign in. Opening a valid new ticket also
requires sign-in, with the existing callback returning the user to Support.
Success clears the draft and screenshot, opens My tickets and refreshes its
server-backed count. Failures preserve the draft and show inline feedback.
History supports loading, retry and confirmed empty states; simple read-only
records show the returned reference, available date, message and status. View
ticket opens a read-only detail sheet with staff replies. A client reply action
is excluded because the backend restricts comment writes to Owner/Accounts.

Duplicate submission, stale history refreshes and late responses after Back are
guarded. Sign-out resets private history, clears the draft/attachment and
invalidates pending submission results. Screenshot selection also checks the
session revision before accepting an asynchronously selected file.

## Contact configuration

Call (+971 4 385 1115), email (info@111group.ae), office address and hours are copied
from Figma. LauncherUtils opens the dialer, mail composer or directions search
only after a tap. Directions use an HTTPS Google Maps search for the given public
address; no map API key or location permission is required.

The user explicitly approved leaving WhatsApp and social destinations ready for
configuration. SupportContactConfig.links is intentionally empty in production.
Unconfigured actions show a localized message; they never open guessed accounts.
Both WhatsApp controls use the same SupportContact.whatsapp entry. The other keys
are facebook, instagram, tiktok, x, telegram and youtube. Supply official HTTP(S)
URIs through this injectable configuration when available. Invalid links and
unavailable device handlers produce a localized failure message.

## Original assets

Eighteen unchanged, non-empty SVGs are in assets/icons/svg/support. FlutterGen and
BaseSvgIcon retain their original root bounds. Back layer 70:31073 uses exactly
the same 6053f131f562d299 asset as Personal details, reused in its 20-unit slot.
Native status bars replace the source signal/battery artwork. All visible source
assets were checked at their rendering callsites and in native captures.

| Asset | Figma layer | Root bounds | Slot |
| --- | --- | --- | --- |
| call | 70:31086 | 22.4037² | 24 |
| call_chevron | 70:31095 | 14.9358² | 16 |
| whatsapp | 70:31098 | 22.4037² | 24 |
| whatsapp_chevron | 70:31105 | 14.9358² | 16 |
| email | 70:31108 | 22.4037² | 24 |
| email_chevron | 70:31115 | 14.9358² | 16 |
| attachment | 70:31149 | 14.9358² | 16 |
| ticket | 70:31153 | 18.6697² | 20 |
| location | 70:31170 | 20.5367² | 22 |
| clock | 70:31179 | 13.0688² | 14 |
| directions | 70:31184 | 15.8693² | 17 |
| facebook | 70:31192 | 18.6697² | 20 |
| instagram | 70:31195 | 18.6697² | 20 |
| tiktok | 70:31198 | 18.6697² | 20 |
| x | 70:31201 | 18.6697² | 20 |
| social_whatsapp | 70:31204 | 18.6697² | 20 |
| telegram | 70:31207 | 18.6697² | 20 |
| youtube | 70:31210 | 18.6697² | 20 |

The explicit integration_test/support_preview.dart target supplies three sample
tickets and an in-memory create operation. It never sends a real support enquiry.

## Verification

The full regression suite passes 841 tests, including 74 Support checks. Layout
coverage is 60 combinations across 280×653, 320×568, 393×852, 568×320 and
768×1024, English/Arabic, light/dark and 1×/2×/3× text. Behavior checks cover
validation, ticket creation/count refresh, failed creation preservation, history
retry/empty states, guest privacy and return from sign-in, duplicate requests,
late results after Back/sign-out, screenshot handling, contact configuration,
launcher failures, keyboard clearance and both entry points/Back navigation.

Native iPhone 16 Pro / iOS 18.6 checks pass for rendering, form submission with
isolated data, history, Visit us/social layout and Arabic/dark. Captures are
output/screenshots/support-ios-{en,form,history,visit,ar-dark,ar-dark-visit}.png.
The Android dev debug APK builds successfully. Actual support requests, phone/mail
handlers on a physical device, configured social links and Android device visuals
remain unverified.
