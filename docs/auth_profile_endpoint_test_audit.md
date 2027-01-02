# Authentication/profile endpoint test audit — 21 December 2026

Later follow-up: [own-account deletion](backend_account_deletion.md) integrates
the separate section-03 Delete User endpoint and records its newer regression
results. The 18-endpoint inventory below remains scoped to sections 01 and 02.

Scope: all 18 implemented client endpoints in Authentication and User Profile
from the supplied `111Group postman 2` collection. UAE Pass and corporate
onboarding are excluded as agreed. The First Login token-saving helpers use the
same login endpoint; the web-only CSRF helper is not required by this mobile
Bearer flow.

The sanitized endpoint inventory is checked in at
`test/fixtures/auth_profile_postman_endpoints.json`, with the source collection's
SHA-256 fingerprint. It contains method/path metadata only, no credentials.

## Connected HTTP coverage

`test/auth_postman_transport_test.dart` now exercises all 18 endpoints in a single
connected scenario through the production Dio factory and generated Retrofit
clients, using a real loopback HTTP server. The observed method/path set must
exactly equal the Postman inventory. A missing or unexpected endpoint fails the
test. Other cases cover both email/mobile login and recovery.

| Endpoint | Connected scenario |
|---|---|
| `POST /api/register` | Multipart signup; no token saved |
| `POST /api/login` | Unverified login leads to OTP; verified login saves token |
| `PUT /api/resend-otp` | Original identifier; no password, OTP or Bearer |
| `PUT /api/verify-otp` | Verification token becomes the secure login session |
| `PUT /api/forgot-password` | Isolated recovery request |
| `PUT /api/reset-password` | Verified recovery, no cookie/Bearer, login token preserved |
| `GET /api/profile` | Profile hydration and canonical re-fetches |
| `POST /api/profile` | Multipart details/photo; returned avatar path mapped correctly |
| `PUT /api/change-password` | Own-account current/new/confirmation fields; no user_id |
| `POST /api/create-pin` | Unset profile PIN checked first; configured state confirmed |
| `POST /api/change-pin` | Leading-zero current/new PIN strings; canonical re-fetch |
| `POST /api/profile/nationality` | Save/reload normalized two-letter country code |
| `POST /api/user-files` | Wrong PIN rejected without logout; correct PIN opens bare list |
| `POST /api/user-files/upload` | Locked uploads blocked; unlocked multipart file accepted |
| `POST /api/user-files/delete` | Locked deletions blocked; returned file ID deleted |
| `GET /api/pin-reset` | Reset email request contract; fixture sends no email |
| `GET /api/verify-pin-reset` | Nonempty token; reset status confirmed; replacement PIN created |
| `GET /api/logout` | Protected request followed by local token deletion |

All public requests omit Authorization. All protected requests carry the saved
Bearer token. Every request accepts JSON; no session or XSRF cookie is replayed
even though the fixture server sets both cookies on its responses. No CSRF-helper
request is sent. Endpoint-specific tests additionally cover field errors, business
rejections, throttling, missing/expired credentials, stale sessions, malformed
success bodies, wrong OTPs/PINs and retry behavior.

## Reproduced and fixed redirect defect

The production API client previously followed native HTTP redirects. The auth
interceptor scopes credentials on the original request, but it is not called for
the native client's automatic redirect. A local `GET /api/profile` returning
`302 Location: /outside-api` reproduced a second request carrying Authorization
outside the configured API path. The regression test failed before the fix.

The production Dio factory now sets `followRedirects: false`. These API contracts
return JSON directly; unexpected redirects become failures rather than forwarded
credential requests. The regression now passes and observes only `/api/profile`.
Password recovery already disabled redirects independently. Public avatar images
use their separate image loader and may still follow their normal file-view/CDN
redirects without the API Bearer client.

This was tested only against a local fixture, not by redirecting live tokens or
probing any backend authorization issue.

## Regression results

- Full unit/widget suite: **3,315 passed**.
- Focused transport, repository, token and error-handling suite: **181 passed**.
- Static analysis: **no issues**.
- iPhone 16 Pro Max / iOS 18.6: **13 native scenarios passed**, plus teardown
  (14 reported completions), with a successful driver exit. Coverage includes
  signup, sign-in, OTP, secure-session restoration, logout, profile editing,
  PIN setup, Save Box, community, Visa, and English/light + Arabic/dark recovery
  and account-security screens.

The first native run passed its assertions but disconnected while returning the
combined screenshot report. A repeat with `AUDIT_CAPTURE_SCREENSHOTS=false`
passed all scenarios and completed the driver normally. Visual audits still
capture screenshots by default; the optional flag avoids retaining PNG payloads
for functional sweeps. The rerun did not export screenshots.

Logs are retained in `tmp/all-endpoints-audit-2026-12-21/` (ignored by Git).
The normal Firebase-enabled development iOS build also passed and was installed
and launched on the audit simulator after testing.

## Acceptance limits

These checks verify client requests and behavior against the supplied contracts.
They do not prove real email/SMS delivery, current live server behavior or storage
provider operations. No real password/PIN was changed, reset email sent, account
created, community joined, or live file uploaded/deleted during this audit.

The earlier authorized live login/profile/save/avatar/logout checks passed, but
user-supplied recovery codes were rejected. Successful live OTP/recovery remains
unconfirmed. Existing documented backend reset authorization, token revocation
and Save Box issues still need backend fixes. HTTPS email links still require
domain association deployment for direct app opening; paste/custom-scheme flows
are implemented. See [account security](backend_account_security.md).
