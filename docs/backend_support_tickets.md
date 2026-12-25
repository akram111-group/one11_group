# Client support ticket integration

Implemented from the supplied collection sections 12.08, 12.09 and 99.25,
the retained workflow W14, and Figma Support frame `70:31214`.
See [retained API references](api_reference/README.md).

## Connected endpoints

| Operation | Endpoint | Contract |
|---|---|---|
| Own history | `GET /api/contact-us/tickets` | `data` list, empty message allowed |
| Create | `POST /api/contact-us/tickets` | JSON `name`, `message` only |
| Detail | `GET /api/contact-us/tickets/{ticket_number}` | CT-number, not numeric ID |
| Staff replies | `GET /api/contact-us/tickets/{id}/comments` | Numeric ID returned by the detail response |

All calls use production Dio/Retrofit, scoped Sanctum Bearer authorization and
Accept JSON. No cookies, CSRF helper, management endpoint or client comment write
is added. Injection replaces the unavailable placeholder with
`SupportRepositoryImpl`, following the existing datasource/repository/cubit split.

Creation resolves `name` from a fresh signed-in Account overview. Topic is a Figma
UI choice, not a backend field: it is retained in the single message as
`[Topic: Technical issue]\n...` using stable labels. History decodes that prefix;
tickets from other clients without one keep no topic. It never substitutes the
selected topic for the client's name. Required message validation reserves space
for that prefix within the API's 5000-character limit. Invalid input never fetches
profile or posts a ticket.

## UI behavior and contract differences

Support entry requires sign-in and an allowed profile role. When a session
expires on an open screen, the next login must pass the Support role check
before loading tickets or continuing submission. Denied access hides the form
and ticket history. The repository checks the current profile for list, detail
and creation, reusing the same profile for the sender name. Each HTTP request
including the comments read is bound to the checked session revision.

The existing sign-in callback returns to Support. Submit is disabled until topic
and a nonblank, valid-length message are provided. Duplicate requests are guarded.
Success clears the draft, opens My tickets and refreshes the server list/count.
Selecting My tickets refreshes it, including after an uncertain submission.

Figma includes screenshot attachment, but this API has no file field. The live
repository reports attachments unsupported; the UI displays an explanatory note
and does not open the picker or discard a selected file silently. Repository
calls supplying a screenshot are rejected before HTTP. Existing explicit visual
fixtures can still show the original Figma screenshot control.

History cards offer View ticket. The read-only bottom sheet fetches the selected
ticket by number, verifies the returned number, then fetches its comments by the
returned numeric ID. It shows status, available timestamps, the optional staff
note and staff replies, with retry/refresh and close controls. Missing timestamps
stay absent rather than using the current date. No client reply box is added:
posting comments requires Owner/Accounts according to the detailed endpoint,
although the workflow summary only says "reply". This detail sheet extends the
existing Support styles; no dedicated Figma detail frame was supplied.

Only documented statuses `open`, `in progress`, `resolved` are mapped. The W14
summary's "closed" is not silently treated as a valid API status.

## Failures and privacy

- 401 follows the shared current-session expiration logic; 403/404/422/429 retain
  the valid session and expose the appropriate failure. Stale results cannot
  hydrate another session or make a follow-up comment request after sign-out.
- Private lists and open details clear on sign-out. Disposed screens ignore late
  results. No ticket content is persisted locally.
- Malformed envelopes, duplicate identities, mismatched detail numbers,
  cross-ticket comments and unknown statuses fail instead of inventing success.
- Models whitelist ticket fields and staff display names; raw nested User models
  and their OTP/PIN/token fields are not retained or logged by this integration.
- The documented create endpoint saves before sending mail. A mail error can
  return 500 after saving, and a connection loss can leave the outcome unknown.
  The client never automatically retries creation. It preserves the draft and
  tells the user to check My tickets before retrying. Malformed successful
  responses receive the same uncertainty treatment. Server idempotency/outbox
  handling is still needed for a complete backend solution.

## Reference reconciliation

The detailed create description says confirmation email goes to the caller;
staff are not notified. W14's external-dependency summary says staff notification.
No staff-notification promise is shown. Backend must resolve that discrepancy.

The collection documents excess sensitive fields in embedded User responses.
Client field selection does not remove those fields from the backend response;
server serialization must be fixed before production acceptance. No authorization
bypass or cross-account probe was attempted. The initial fixture checks sent no
real tickets; the later authorized live test is recorded below.

## Verification

- Full unit/widget regression: **3,354 passed**.
- Focused support repository/screen checks: **113 passed**.
- Coverage includes exact JSON/route bindings, scoped Bearer headers, cookie
  omission, profile-derived name, optional dates, status mapping, error handling,
  malformed bodies, unsupported attachments, disabled buttons, read-only detail,
  sign-out clearing and delayed-session results.
- Native iPhone 16 Pro Max / iOS 18.6: **3 scenarios passed** (4 completions
  including teardown): the existing Support UI, plus generated-client create,
  list, detail and comments in English/light and Arabic/dark. The driver exited
  successfully. Scenarios use the production repository with a synthetic
  adapter, never a live service.
- Static analysis: **no issues**. Evidence is retained in
  `tmp/support-tickets-2026-12-21/` (ignored by Git).
- The normal Firebase-enabled development iOS build passed and was installed
  and launched on the simulator after the fixture tests.

The fixture checks do not establish mail delivery, emailed ticket-monitor HTTPS
app opening, attachment support or client reply support.

## Ticket detail layout refinement

The detail sheet now sizes to short content and caps long content at 90% of the
available height. Header controls stay above the scrollable body; bottom safe
areas are respected. A status badge, message card and staff reply cards replace
the vertically centered text block. Missing dates remain absent. English/Arabic
helper copy describes updates without exposing backend implementation details.

The focused support suite passed **122 checks**, including the short-sheet height
regression and long-ticket layouts at 280×653 and 568×320, both languages/themes
and 3× text. Static analysis is clean. These focused checks supplement the earlier
full regression; the full suite was not rerun for this layout-only refinement.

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
