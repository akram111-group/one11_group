# Profile password and Save Box PIN security flows

The subsequent [all-endpoint test audit](auth_profile_endpoint_test_audit.md)
connects all 18 client auth/profile endpoints and documents the API redirect fix.

Implemented 21 December 2026 from the `111Group postman 2` collection, section
`02 - USER PROFILE / 02.01 - Profile [Client Portal]`. UAE Pass is excluded.

## APIs and ownership

| Action | Endpoint | Exact payload |
|---|---|---|
| Own password change | `PUT /api/change-password` | `old_password`, `password`, `password_confirmation` |
| Existing PIN change | `POST /api/change-pin` | `old_pin`, `new_pin` |
| Confirm emailed PIN reset | `GET /api/verify-pin-reset` | required query `token` |

All use the existing `Accept: application/json` and scoped Bearer interceptor.
No CSRF/session cookie is needed for these own-account flows. Password change
always requires the current password; it never sends `user_id` or uses the
backend's administrative password-changing branch. Forgot-password recovery
continues using its separate verified-OTP → public reset-password workflow.

`ProfileRemoteDataSource` provides generated Retrofit methods.
`AccountSecurityRepositoryImpl` validates responses, checks the current auth
revision and maps failures. `AccountSecurityBloc` blocks duplicate requests.
`AccountSecurityScreen` renders the three modes with shared account styles and
English/Arabic strings. Secrets use transient value objects/controllers; their
diagnostic string representations are redacted. No passwords, PINs or reset
tokens are written to preferences or secure storage.

## App behavior

- Account → Password opens current/new/confirmation fields. Current password is
  8–100 characters; new password follows the documented ASCII lower/upper/digit
  policy, 8–100 characters, with exact confirmation. Values are not trimmed.
- Account → Save Box PIN opens the change form when profile says a PIN exists;
  otherwise it opens the existing create-PIN flow. Change requires the current
  PIN, a new four-digit PIN and matching confirmation. Leading zeroes survive;
  Arabic and Persian input normalizes to ASCII. Confirmation stays in the UI
  because the backend ignores `confirm_pin`.
- All new submit buttons stay disabled until required input is valid. Inputs
  and Back are blocked during submission. Wrong current password/PIN and 422
  field errors remain correctable. Editing clears stale password server errors.
- Successful password/PIN change clears inputs and returns to Account. The app
  keeps the current Sanctum session, matching the documented backend behavior.
- PIN change re-fetches profile and requires configured PIN presence before
  reporting success. Reset confirmation requires a successful response and a
  re-fetch showing the signed-in account's PIN is absent before offering setup.
  No PIN hash or profile reset-token field is used to authorize an action.
- Current-session 401 clears auth and removes the private editor. A delayed
  result cannot report success or fetch a new account's profile after a session
  change. Other failures preserve editable input; 5xx diagnostics are hidden.

## Emailed reset links

Tap “Forgot PIN?” on the locked Safety Box, then open the emailed link
(`https://app111.mutant.ae/portal/profile/?token=...` in development).
There is no manual entry for links or tokens.
The parser accepts only the configured HTTPS origin and `/portal/profile`
with or without the final slash, or `one11group://pin-reset?token=...`.
Tokens must be 60 ASCII alphanumeric
characters, matching the supplied reset-link contract. Empty, malformed,
duplicate-token, credential-bearing, fragment and foreign-origin URLs are
rejected before a request. The missing-token API variant is never called.

Opening a link only presents a confirmation screen. The user must sign in if
needed, then explicitly confirm using the link emailed to that account. Login
and OTP return to the same screen without automatically submitting the token.
Forgot PIN requests system authentication before the app requests an email.
Confirm PIN reset verifies again before consuming the link, even when the user
arrives directly from a link. Both accept biometrics or the device passcode,
PIN or pattern. This is independent of biometric sign-in.
Only an explicit `noCredentialsSet` response permits email-only verification.
Missing biometric hardware or enrollment alone does not imply an unlocked
device. Cancellation, failed verification, lockout and unexpected errors leave
the server token unused. Every retry checks the device again.
The app checks the signed-in session revision before and after the prompt and
binds the verification request to that session. Requesting the email, changing
a known PIN and creating a first PIN are separate operations.
After explicit confirmation and a successful profile check, the app opens
the guarded new PIN form. Completing setup rebuilds the Account stack
with fresh profile data and removes the reset/credential forms from history.

The `one11group` scheme is registered for iOS and Android. AppLinks handles cold
and warm link delivery and suppresses duplicate delivery while a reset screen
opened from a link is active. Link values are not logged or persisted.

### Development domain deployment

The dev flavor declares iOS Universal Links and Android App Links for
`app111.mutant.ae`. Staging and production do not claim this domain.
Serve the two [development files](pin-reset-links/dev/) directly under
`https://app111.mutant.ae/.well-known/` using their exact names. Both need
HTTP 200, `Content-Type: application/json`, no redirect, no authentication
and no Vue fallback. Keep the email URL on that host without a tracking redirect.
The Android fingerprint is for this development signing certificate only.
Never publish these files on the production domain.

Check the [Apple association](https://app111.mutant.ae/.well-known/apple-app-site-association)
and [Android association](https://app111.mutant.ae/.well-known/assetlinks.json)
before retesting on a device. Allow time for platform caches to refresh.
Use a fresh email and test with the app closed and already running.
On older Android devices a profile URL without a token may launch the app.
The app ignores that URL for PIN recovery. Until the domain is verified,
the mail client may open the reset link on the website.

## Backend limits and validation

The collection documents that PIN-reset tokens are not bound to the authenticated
caller or expiry, and that missing-token calls can affect another account. The
app rejects missing tokens and requires explicit confirmation, but only a backend
ownership/expiry check can secure that server behavior. Existing logout/reset/
Save Box server authorization issues also remain backend responsibilities.

Automated tests use generated clients and synthetic fixtures, including exact
payloads, public cookie omission, leading zeroes, malformed responses, wrong
credentials, 401/403/422/429/5xx errors, stale sessions and invalid reset links.
Widget tests cover disabled inputs, mismatch validation, correction/retry,
sign-in continuation, explicit reset confirmation, new-PIN navigation and small
English/Arabic light/dark layouts. Native fixture tests cover all three screens
in English/light and Arabic/dark. No real passwords or PINs are changed and no
real reset email is requested by these tests.

Validation results: the full regression suite passed **3,313 tests**; the focused
security and existing PIN-setup run passed **86 tests**, including the final reset
→ replacement PIN → fresh Account navigation. Static analysis reported no issues.
The combined native run passed security screens in English/light and Arabic/dark,
login/OTP/session/profile/logout, and email recovery screens in both languages.
Logs and build evidence are retained in `tmp/account-security-2026-12-21/`
(ignored by Git); native screenshots are in `output/app-audit/ios/`.

A final native security-only run also passed both language/theme flows through
reset confirmation, replacement PIN creation and the refreshed Account screen
(three reported completions including teardown). No live credentials were used.

The normal Firebase-enabled development iOS build passed and was installed. A
native custom-scheme link was opened on the simulator and visibly reached the
masked-token confirmation screen. Confirmation was not pressed; Back returned
to Home and discarded the screen input. The normal app remains running.
