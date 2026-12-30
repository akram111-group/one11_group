# Client support ticket integration

The mobile app uses the supplied 111 Group Footer, Support & Homepage Statistics collection. [Support screens](support_screen.md) describes the layout and navigation.

## Mobile endpoints

| Operation | Endpoint | Contract |
|---|---|---|
| Own history | `GET /api/mobile/support/tickets?page=1&per_page=20` | Newest first, My tickets uses `total`, Load more follows `last_page` |
| Create | `POST /api/mobile/support/tickets` | JSON `topic` and `body`, or multipart with an additional `screenshot`. Success returns HTTP 201. |
| Detail | `GET /api/mobile/support/tickets/{id}` | Numeric ticket ID, mobile source and signed-in account |
| Screenshot | `GET /api/mobile/support/tickets/{id}/screenshot` | Authenticated image download on tap, displayed in memory |

Tickets use the existing Support role check, Sanctum bearer and session revision checks. The app verifies the account ID, source and ticket ID. The backend supplies identity and contact details. The form sends one of `technical_issue`, `my_application`, `payments`, `account` or `other` and a trimmed message of up to 10,000 characters. JPEG, PNG and WebP screenshots are optional and limited to 5 MiB. No request sends the client name or storage metadata.

The client displays `open`, `in_progress`, `resolved` and `closed`. The mobile contract has no reply endpoint. Staff suggestion management stays in the portal. The existing web suggestion submission is separate. Legacy CT-number tickets belong to the former contact-us flow.

The server limits submission to ten requests per minute per user. Creation failures preserve the draft. The app never automatically retries a write. For an uncertain response, check My tickets before resubmitting. Logout clears the draft and private ticket state. Public CMS reads omit bearer credentials.

## Verification

The development server returned HTTP 200 for public footer settings and homepage statistics, and HTTP 401 for an anonymous ticket list request. The local tests use synthetic accounts, JSON, multipart and binary responses. No live ticket was submitted during migration. The historical acceptance below covers only the previous contact-us API.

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
