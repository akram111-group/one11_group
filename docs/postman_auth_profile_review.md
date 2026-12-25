# Latest Postman authentication and profile review — 21 December 2026

Source package: `/Users/macbookpro/Downloads/111Group postman 2/`, including
`111group-complete-api.postman_collection.json`, `AUTHENTICATION_GUIDE.md`,
`FRONTEND_INTEGRATION_GUIDE.md` and the endpoint-specific request descriptions.
Reviewed the 114 non-UAE-Pass scenarios under Getting Started, Authentication
and User Profile. Corporate registration is outside the client signup flow.
UAE Pass integration is explicitly excluded from this review.

API base: `https://app111.mutant.ae/api/`. The app uses native Sanctum Bearer
authentication. All requests accept JSON. It does not use browser-session auth.

## First Login and CSRF decision

**Login - Save auth_token** is `POST /api/login`, not a second save endpoint.
Its Postman test script copies `data.token` into the environment. The app's
equivalent is `SignInCubit` → `AuthenticationRequestCubit` → `AuthCubit.signIn`
→ `TokenStorage`, which awaits `FlutterSecureStorage` before returning success.
The role-specific “Login as … - Save …_token” helpers also use the same login
endpoint; they only select different test credentials and environment keys.

**Get CSRF Cookie - Save xsrf_token** is `GET /sanctum/csrf-cookie` on the site
root, outside `/api`. Its description explicitly says Bearer `/api/*` requests
do not need it. It establishes a web session for legacy session-guard routes.
None of the implemented flows below use those legacy routes, so adding it would
introduce an unnecessary web session dependency. It is not implemented for these
mobile flows. If a future feature uses a legacy session route, that feature needs
a separate cookie/CSRF contract; `/api/sanctum/csrf-cookie` is not the right URL.

## Endpoint coverage

Paths below are relative to `/api/`, except the explicitly marked CSRF helper.
“Implemented” means app/API wiring and local contract coverage; it does not mean
every scenario was accepted by the live server.

| Endpoint | App coverage |
|---|---|
| `POST login` | Implemented for email and mobile; username/password, areaCode only for mobile |
| `POST register` | Implemented, multipart required fields, optional photo/nationality at repository level |
| `PUT verify-otp` | Implemented; six-digit string, original identifier/areaCode; only a returned token authenticates |
| `PUT resend-otp` | Implemented for login and recovery; no password/OTP/Bearer in request |
| `PUT forgot-password` | Implemented for email and mobile |
| `PUT reset-password` | Implemented after successful recovery verification; original identifier and matching passwords |
| `GET logout` | Implemented; backend request and local token deletion, including offline failure handling |
| `GET profile` | Implemented; Account and Personal Details load it, empty success message accepted |
| `POST profile` | Implemented; multipart personal details/photo, omit unchanged photo, re-fetch canonical profile |
| `POST profile/nationality` | Implemented for Visa nationality, separate from the personal-details nationality field |
| `POST create-pin` | Implemented only after fresh profile confirms no PIN; re-fetch confirms configured state |
| `GET pin-reset` | Implemented to request the email link; does not reset or unlock by itself |
| `POST user-files` | Implemented; PIN opening and memory-only file list |
| `POST user-files/upload` | Implemented, one multipart file, size checks, unlocked-session guard |
| `POST user-files/delete` | Implemented, confirmed file selected from the unlocked list |
| `PUT change-password` | Implemented in the follow-up: authenticated own-password change with old_password |
| `POST change-pin` | Implemented in the follow-up: old_pin/new_pin flow for an existing PIN |
| `GET verify-pin-reset?token=...` | Implemented in the follow-up: explicit in-app confirmation and canonical PIN re-fetch |
| `GET /sanctum/csrf-cookie` (site root) | Not required for these native Bearer flows |
| `POST corporates/register` | Separate corporate onboarding; outside client signup scope |

`POST profile` also supports optional `nationality` and `job_title`; Personal
Details does not expose those controls. Community joining already handles its
occupation field through its own contract. Signup's optional photo/nationality
are supported in its repository but are not required by the current signup UI.
The calling-code picker currently contains nine countries; unsupported profile
calling codes produce a load error rather than silently substituting UAE.

## Signup documentation conflict

The general Authentication Guide says registration triggers OTP. The detailed
**Register - All Fields** request says the opposite: registration creates an
approved, unverified Client, returns `data: null`, issues no token and sends no
OTP; first login triggers verification. Its Frontend Behavior explicitly says
to open Login after registration. The app follows that detailed contract:

1. Registration succeeds → Sign in, without saving a token.
2. First login returns `data: null` → Verification, still unauthenticated.
3. Successful verification returns `data.token` → secure save → Home.

The conflicting general guide should be corrected or confirmed by the backend
maintainer. No undocumented automatic login or registration OTP call was added.

## Token and recovery handling

- Opaque `data.token` persists under `one11_session_tokens` in secure storage.
  No refresh token or expiry is invented. Startup restores the saved session.
- Bearer credentials attach only within the configured API origin/path.
  Public signup/login/verification requests do not attach the previous login.
- Current-session 401 clears its token. A delayed response cannot clear a newer
  session. A permission-denied 403 retains the valid login.
- Recovery verification sends `type: resetPassword` but does not replace the
  normal saved login token. Failed OTP cannot advance to the password-reset call.
  The public `reset-password` contract uses neither cookies nor Bearer tokens.
- Protected profile/file data is discarded on session changes. Profile models
  whitelist display/edit fields and do not retain raw OTPs, PIN hashes or reset
  link tokens.

## Verification and remaining acceptance

New `test/auth_postman_transport_test.dart` exercises the production Dio factory,
generated Retrofit clients, real loopback HTTP, repositories, auth cubits and
secure-storage mock together. Five tests cover both signup/login identifiers,
wrong-code retry/resend, verified token persistence/restoration, profile read and
same-value save/re-fetch, logout, current-session 401, and email/mobile recovery.
The local server deliberately returns session and XSRF cookies on responses;
subsequent requests contain no Cookie or X-XSRF-TOKEN headers and never call the
CSRF helper. Protected calls contain the saved Bearer token.

Results: all **5 new transport tests passed**, the full suite passed **3,266
tests**, static analysis reported no issues, and Git whitespace checks passed.
Logs are retained in `tmp/postman-auth-review-2026-12-21/` (ignored by Git).

Existing contract/widget tests also cover 400/404/422/429/5xx failures, invalid
success payloads, validation, disabled actions, localization, photos, stale
session races, Save Box and Visa nationality. This review makes no production
networking change because the reviewed Bearer contract already matches.

The subsequent implementation closes the three profile-security gaps identified
by this audit. See [Profile password and PIN security](backend_account_security.md)
for API wiring, screens, link delivery and backend deployment limits. The CSRF
decision above remains unchanged.

No live signup, OTP messages, password changes, PIN/file mutations or backend
authorization probes were performed for this review. The earlier authorized
live audit passed login/profile/save/avatar/logout; supplied recovery codes were
rejected. Successful live OTP verification/reset remains unconfirmed.

The supplied collection still documents server-side password-reset authorization,
logout revocation and Save Box authorization defects. Those require backend fixes;
passing client tests does not resolve them. See [the previous combined
audit](auth_profile_audit.md) for those production blockers.
