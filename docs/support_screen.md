# Support

The client API is now connected. See [ticket integration](backend_support_tickets.md)
for current contracts, validation, attachment limitations and test results.

[Support](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1106-845),
[My tickets](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1106-8750)
and [Ticket details](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1106-8785)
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
The mobile API accepts an optional JPEG, PNG or WebP screenshot up to 5 MiB.
The gallery selection can be removed before submission. Cancelling selection
preserves the draft. The app sends the selected topic and message as separate
fields and lets the server associate the signed-in identity.

My tickets shows the server total and up to 20 records at a time. Load more
appends additional pages. Selecting a card opens the numeric ticket ID and
shows its current status, topic, message and submission time. When a screenshot
is available, View screenshot retrieves it using the authenticated API.
Pull down to refresh the ticket. The app formats numeric references as #T-123
and keeps the numeric ID for API calls. The account supplies the sender avatar.
The attachment chip shows the filename when provided and its size after download.

The reply bar follows the prototype. Tapping its field, paperclip or Send explains
that replies are unavailable. It collects no draft and sends no request.
The mobile API still needs a subject, conversation messages, reply submission
with attachments, unread tracking, and a definition for Answered. The app
preserves the server's In progress and Resolved states. The populated Figma
examples appear only in the [preview test](../test/support_ticket_design_test.dart).

Duplicate submission, stale history refreshes and late responses after Back are
guarded. Sign-out resets private history, clears the draft/attachment and
invalidates pending submission results. Screenshot selection also checks the
session revision before accepting an asynchronously selected file.

## Contact configuration

The app reads `GET /api/cms/public/footer` for email, WhatsApp chat and
the Facebook, Instagram, TikTok, X, WhatsApp channel, Telegram and YouTube links.
A successful empty response hides missing destinations. If the request fails,
the existing support email is the fallback. Calls, office address, hours and
directions retain their approved local configuration because the CMS has no
dedicated fields for them. The WhatsApp phone is used for chat only.

## Original assets

Twenty-three unchanged, non-empty SVGs are in assets/icons/svg/support. FlutterGen and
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
| new_reply | 1088:317 | 7² | 7.5 |
| ticket_image | 1106:8821 | 18² | 19 |
| reply_attachment | 1106:8843 | 19² | 20 |
| ticket_back | 1106:8769, 1106:8803 | 20² | 21 |
| staff | 1106:8829 | 14² | 15 |

## Verification

The focused tests cover English and Arabic, both themes, large text, retained
drafts, both Back actions, sign-out and session replacement, validation,
ticket history, reply previews, ticket details and error recovery.
The iPhone 16 Pro simulator runs `integration_test/support_backend_test.dart`
with isolated authentication and an in-memory HTTP adapter. It uses the
generated client and the production repository without creating a live ticket.
