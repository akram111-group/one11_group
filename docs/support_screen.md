# Support

The client API is now connected. See [ticket integration](backend_support_tickets.md)
for current contracts, validation, attachment limitations and test results.

[Support](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1106-845),
[My tickets](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1106-8750)
and [Ticket details](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1106-8784)
are linked in the updated prototype.

Home, Account, Visa and News use the guarded Support screen. Guests sign in
before entry. Back from details returns to history. Back from history returns
to the draft. Back from the form returns to the caller. The screen composes the shared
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
In attachment-enabled fixtures an optional JPG/PNG screenshot uses the existing validated gallery picker, up to
5 MB; cancellation preserves the draft and the attachment can be removed. Image
bytes remain in memory until submission and are not persisted locally.

SupportRepository.createTicket accepts SupportTicketInput and an optional
SupportScreenshot, returning the server-created SupportTicket. getTickets returns
the member's ticket records. SupportRepositoryImpl connects the supplied client
endpoints; no successful receipt, reference or ticket count is invented. Topics
are retained as a prefix in the API's single message field. The API has no file
field, so production shows an attachment-unavailable note instead of the picker.

My tickets opens a dedicated layout with the ticket count from the list response.
Contacts, the new-ticket form and office details remain on the first screen.
Switching layouts keeps the draft. Successful submission clears it and refreshes
history. Tapping a card opens the full-screen conversation. The newest available
reply appears on the card. The original message and staff replies use distinct
surfaces. Dates come from the API and use local time. The app shows the first
lines of the message on the card when a separate subject is absent. The
conversation is read-only for clients and supports pull-to-refresh.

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

Twenty unchanged, non-empty SVGs are in assets/icons/svg/support. FlutterGen and
BaseSvgIcon retain their original root bounds. Back layer 1106:864 uses exactly
the same 6053f131f562d299 asset as Personal details, reused in its 20-unit slot.
Native status bars replace the source signal/battery artwork. All visible source
assets were checked at their rendering callsites and in native captures.

| Asset | Figma layer | Root bounds | Slot |
| --- | --- | --- | --- |
| call | 1106:874 | 22.4037² | 24 |
| call_chevron | 1106:881 | 14.9358² | 16 |
| whatsapp | 1106:884 | 22.4037² | 24 |
| whatsapp_chevron | 1106:891 | 14.9358² | 16 |
| email | 1106:894 | 22.4037² | 24 |
| email_chevron | 1106:901 | 14.9358² | 16 |
| attachment | 1106:936 | 14.9358² | 16 |
| ticket | 1106:941 | 18.6697² | 20 |
| location | 1106:951 | 20.5367² | 22 |
| clock | 1106:959 | 13.0688² | 14 |
| directions | 1106:964 | 15.8693² | 17 |
| facebook | 1106:969 | 18.6697² | 20 |
| instagram | 1106:972 | 18.6697² | 20 |
| tiktok | 1106:975 | 18.6697² | 20 |
| x | 1106:978 | 18.6697² | 20 |
| social_whatsapp | 1106:981 | 18.6697² | 20 |
| telegram | 1106:984 | 18.6697² | 20 |
| youtube | 1106:987 | 18.6697² | 20 |
| ticket_back | 1106:8803 | 20² | 21 |
| staff | 1106:8829 | 14² | 15 |

## Verification

The focused tests cover English and Arabic, both themes, large text, retained
drafts, both Back actions, sign-out and session replacement, validation,
ticket history, reply previews, ticket details and error recovery.
The iPhone 16 Pro simulator runs `integration_test/support_backend_test.dart`
with isolated authentication and an in-memory HTTP adapter. It uses the
generated client and the production repository without creating a live ticket.
