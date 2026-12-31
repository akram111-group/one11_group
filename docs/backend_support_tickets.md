# Client support ticket integration

The mobile ticket contract comes from `111-group-support-tickets-mobile.postman_collection.json`. [Support screens](support_screen.md) describes the layout and navigation.

## Mobile endpoints

| Operation | Endpoint | Contract |
|---|---|---|
| Own history | `GET /api/mobile/support/tickets?page=1&per_page=20` | Latest activity first, My tickets uses `total`, Load more follows `last_page` |
| Create | `POST /api/mobile/support/tickets` | JSON `topic`, optional `subject` and `body`, or multipart with an additional `screenshot`. Success returns HTTP 201. |
| Detail | `GET /api/mobile/support/tickets/{id}` | Own mobile ticket with `messages` in chronological order |
| Screenshot | `GET /api/mobile/support/tickets/{id}/screenshot` | Authenticated image download on tap, displayed in memory |
| Reply | `POST /api/mobile/support/tickets/{id}/messages` | Multipart `body`, `attachment`, or both. Omit `body` for file-only replies. HTTP 201 returns `data` for the new message and `ticket` for the updated status. |
| Mark read | `POST /api/mobile/support/tickets/{id}/read` | Success requires the server to clear `has_new_reply` and set `unread_count` to zero. |
| Download | `GET /api/mobile/support/tickets/{id}/messages/{messageId}/attachment` | Authenticated stream, checked against the expected file size before saving. |

Tickets use the existing Support role check, Sanctum bearer and session revision checks. The app verifies the account ID, source and ticket ID. The backend supplies identity and contact details. The form sends one of `technical_issue`, `my_application`, `payments`, `account` or `other` and a trimmed message of up to 10,000 characters. JPEG, PNG and WebP screenshots are optional and limited to 5 MiB. No request sends the client name or storage metadata.

The list uses `last_message`, `has_new_reply` and `unread_count`. A GET does
not acknowledge new replies. A visible unread thread requests an acknowledgement
after rendering. A failed acknowledgement leaves the thread readable, and a
pull-to-refresh checks again. The list refreshes after closing the thread.

Use `status_label` for Open, Answered and Closed, with the original `status`
for older records. An explicit `can_reply: false` or Closed status blocks
sending. A successful reply to an Answered ticket reopens it. HTTP 409
disables the composer. Replies with neither text nor a file are rejected locally. HTTP 422 and
network errors leave the draft in place. Writes are never retried automatically.

The collection supplies PNG and PDF examples without an exhaustive allowlist
or size limit for replies. The mobile picker currently accepts PDF, JPG, PNG
and WebP up to 5 MiB. The download buffer is capped at 25 MiB. These are
mobile limits pending backend confirmation. The app uses the authenticated
API route derived from the ticket and message IDs rather than following
arbitrary attachment URLs. Staff-only suggestion management stays in the portal.

The server limits submission to ten requests per minute per user. Creation failures preserve the draft. The app never automatically retries a write. For an uncertain response, check My tickets before resubmitting. Logout clears the draft and private ticket state. Public CMS reads omit bearer credentials.

## Verification

On the development server, creating **T-62** with a subject and screenshot
returned HTTP 201. Its detail, list and screenshot requests returned HTTP 200.
The mobile BLoC sent one approved text reply with a synthetic PNG
to `POST /api/mobile/support/tickets/62/messages`. The server returned HTTP 201
and message ID 5. The refreshed conversation contained one matching reply.
T-62 appeared first in the list with the correct sender, subject, text and
timestamp. Both the original screenshot and the reply attachment downloaded
with HTTP 200 and matched the input bytes.

A separate screenshot-only test sent one multipart request containing just
`attachment` to the same ticket. HTTP 201 returned message ID 6. The refreshed
conversation contained exactly one matching PNG-only reply, the latest list
message included the attachment with no text, and the download matched the
original bytes (HTTP 200).

The ticket stayed Open and had no staff replies or unread messages. No live
read receipt or staff action was sent. Staff replies, read receipts, reopening
and closure are tested against simulated responses.

## Authorized live acceptance — 21 December 2026

The user requested live backend testing with the previously provided disposable
development account. Production Dio, generated Retrofit clients, profile and
support repositories called `https://app111.mutant.ae/api/` over real HTTPS.
Credentials entered the runner through hidden prompts/environment only; neither
credentials nor Bearer tokens were written to the repository or test report.
Secure storage was mocked only for this isolated test process, keeping the
simulator's keychain/session unchanged.

All nine requests returned **HTTP 200**: login, initial own-ticket list, profile,
one ticket create, refreshed own list, detail by ticket number, comments by
numeric ID, another read-only list, and logout. The returned creation result,
refreshed list and detail agreed on ID, number and message. Live timestamps and
response fields parsed successfully without a code change.

- Created ticket: **CT-20261221-ZS6MVS**, numeric ID **9**.
- Message clearly identifies a development API acceptance test and requests no
  support action. Exactly **one** create request was made, with no retry.
- Own list changed from **0 to 1** tickets.
- The comments endpoint returned a valid empty list (**0 comments**); populated
  live staff replies were not exercised.
- The live test passed. Sanitized request/status evidence and the secret-free
  runner are under `tmp/live-support-acceptance/` (ignored by Git).

The API accepted the create operation that normally sends a confirmation email;
the recipient inbox/delivery was not inspected. The test ticket remains because
there is no documented client ticket-delete endpoint. The visible simulator
remains the explicitly requested demo preview; this acceptance test was a
separate real-network repository run, not a simulator mock result.
