# Sign-in and account verification backend integration

Branch: `backend/auth`. Sources: the supplied Postman Login collection and its
related Verify OTP / Resend OTP documentation under Authentication.

The [21 December review](postman_auth_profile_review.md) checks the newer
`111Group postman 2` package, explains First Login's token-save script and the
web-only CSRF helper, and lists implemented and missing profile endpoints.

## Endpoints

All requests use JSON, `Accept: application/json`, the configured `/api/` base
URL, and `AuthInterceptor.skipAuth`. No previous Bearer token or CSRF/cookie
login flow is attached to these public mobile requests.

| Action | Method/path | JSON fields |
| --- | --- | --- |
| Email login | `POST login` | `username`, `password` |
| Mobile login | `POST login` | `username`, `password`, `areaCode` |
| Verify email code | `PUT verify-otp` | `username`, `otp` |
| Verify SMS code | `PUT verify-otp` | `username`, `otp`, `areaCode` |
| Resend email code | `PUT resend-otp` | `username` |
| Resend SMS code | `PUT resend-otp` | `username`, `areaCode` |

Email identifiers are trimmed. Passwords are preserved exactly. Mobile numbers
remain numeric strings with leading zeroes; the selected calling code loses its
leading `+`. `areaCode` is omitted entirely for email, since the API applies
`sometimes|required` and rejects an explicitly empty/null value. Wire names
override the generator's default snake_case policy.

The request/repository layers reject missing/malformed identifiers and mobile
requests without a numeric calling code before any network request. These same
checks protect verification/resend from the documented server fallback when a
numeric username is submitted without its area code.

## Response handling

- A successful 200 containing a nonempty `data.token` becomes
  `SignInAuthenticated`. The shared AuthBloc stores the opaque Sanctum token in
  secure storage; it is subsequently sent as a Bearer token on scoped protected
  requests. No refresh token or expiry is invented.
- A 200 with a message and `data: null` becomes
  `SignInVerificationRequired`. It opens Verification with the original email
  or mobile/calling-code pair. No password is passed to that route, no token is
  written and the account is not marked authenticated from an OTP prompt.
- 400 invalid-credentials/unapproved-account and 404 user-not-found responses
  display the server message. The documented 400 with `data: 503` is treated as
  failed SMS delivery, retaining email-login guidance while removing Twilio
  diagnostic text.
- 422 `username` errors attach to the active email/mobile field, with matching
  `password` and `areaCode` mapping. Edits revalidate the controls. Other network,
  cancellation, throttling and server failures use shared failure mapping.
- Empty/malformed success responses cannot create an authenticated session.
  Verification requires a returned token even when its message says successful.

The Postman unverified-account example files repeat the verified token example.
The response branches follow the documented actual `data` shape, not the example
scenario name or HTTP 200 alone.

## Verification UI and lifecycle

Verification uses shared auth styles, English/Arabic strings, an LTR six-digit
code field, native one-time-code autofill and Arabic/Persian digit normalization.
Verify and Sign in stay disabled until their required controls are valid.
Wrong-code errors retain the code and allow correction. Resending clears the
old entry after a successful response; it does not perform another login.
Verify and resend cannot overlap or duplicate a pending operation. There is no
invented OTP-expiry timer or reset-password session flag in this login flow.

`SignInBloc` and `VerificationBloc` own their request states and discard stale
responses. Each authentication Bloc captures the current session revision in `onEvent`.
`AuthBloc.saveSession` reports storage failures to the handler.
Only an authenticated outcome saves the token and finishes autofill. Successful
authentication replaces login/verification history with Home, so Back does not
return to a password/code form. Cancelling verification keeps the user signed out.

This follows the reference project's request models → Retrofit datasource →
repository → presentation state → UI structure and keeps One11's existing Bloc
conventions. UAE PASS remains a separate endpoint integration. Profile loading/editing is now
covered in [backend_profile.md](backend_profile.md). Backend logout is covered in [backend_logout.md](backend_logout.md).

## Testing

HTTP-adapter contract tests exercise the generated Retrofit code, exact JSON
payloads, public headers, both login outcomes, field/status failures, SMS delivery
fallback, malformed tokens, verification and resend. They open no network socket.
Widget tests cover the complete new-account flow, direct verified login, error
display, code normalization, resend clearing, responsive/RTL/theme/text-scale
layouts, and late-result/session replacement protections.

Native tests install explicit sign-in/verification fixtures. The end-to-end OTP
case restores the simulator's original secure-storage session and preferences
after testing. No live credentials, email/SMS delivery, or real account login is
performed by the automated checks. Results are recorded after the final run.

### Results — 19 December 2026

- Code generation completed successfully for models, routes, forms and injection.
- Static analysis: **no issues**.
- Full unit/widget/behaviour suite: **3,150 passed**, zero failures.
- Native iPhone 16 Pro Max / iOS 18.6: **all five authentication flows passed**,
  including signup and the new-account login, wrong OTP, resend, code re-entry
  and verified-token storage flow. The driver exited successfully.
- An initial native run exposed automation focus sequencing at the date picker
  and code re-entry. The tests now settle/dismiss the keyboard and focus the
  target before typing/tapping. The corrected focused and full native runs pass;
  the unsuccessful runs are not counted as passes.
- The normal Firebase-enabled dev simulator build passed and was restored.
- English/Arabic have matching **472** message keys; Git whitespace checks pass.

Logs and the compact native screenshot report are retained locally under
`tmp/login-backend-2026-12-19/` (ignored by Git). Profile and live backend acceptance
remain separate: the automated login/OTP checks use fixtures, not a real account.

## Session audit against mutant_biometrics

Both apps persist tokens with `FlutterSecureStorage`. One11 stores its session
under `one11_session_tokens`, independently of theme/language preferences.

| Stage | One11 behavior |
| --- | --- |
| Signup success | Creates the account, opens Sign in; no token is issued or saved |
| Login requiring verification | Opens OTP; no authenticated session is created |
| Verified login / successful OTP | Awaits secure token persistence before navigating Home |
| App startup | Restores the saved session from secure storage immediately |
| Protected API request | Adds `Authorization: Bearer <token>` within the configured API origin/path |
| Current-session HTTP 401 | Clears the matching session; an old response cannot clear a newer login |
| Sign out | Deletes the local session token and retains language/theme |

Unlike the reference API, this API returns an opaque Sanctum token without a
refresh token or expiry. One11 does not copy the reference's fallback expiry or
refresh flow. Persisted authentication is a local session state; the server can
reject/revoke the token on a subsequent protected request.

The audit fixed two reproduced regressions: the root app previously left the
session unknown until a protected feature was opened, and sign-out during an
in-flight token save could still report successful login to the screen. Startup
now restores the session, and a superseded save reports cancellation instead.
Both regression tests failed before their fixes and passed afterward.

UAE PASS remains a pending endpoint integration. Profile loading/editing is
covered in [backend_profile.md](backend_profile.md). Logout now calls the backend and removes this device's local
session; the documented backend endpoint does not revoke Sanctum tokens.
See [backend_logout.md](backend_logout.md) for the implemented logout flow.

Audit validation: **3,152 unit/widget tests passed**, including both reproduced
regressions; static analysis reported no issues. The focused iOS 18.6 OTP flow
also passed with real simulator Keychain storage, dependency/root reconstruction,
automatic session restoration and local sign-out with preferences retained. This
reconstructs application state in-process; it is not an OS process-relaunch test.
Original simulator session/preferences are restored after the test. No live
account or external OTP delivery was exercised. Audit logs are retained in
`tmp/auth-session-audit-2026-12-19/` (ignored by Git).

Password recovery is now integrated; see [backend_password_recovery.md](backend_password_recovery.md) for its separate temporary session.
