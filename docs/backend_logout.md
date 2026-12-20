# Logout integration

Source: supplied Postman `01.07 - Logout [Client Portal]` collection.
Follows the same datasource → repository → presentation state structure used
for signup/login and in `mutant_biometrics`, with One11's endpoint contract.

## Contract and behavior

- `GET /api/logout`, `Accept: application/json`, scoped Bearer authentication.
  No request body, query parameters, device ID, or CSRF/cookie login flow.
- HTTP 200 requires a nonempty message and `data: null` without error fields.
- HTTP 401 is treated as already signed out. The local token is removed.
- Other server/network failures still clear the local session and return to
  Sign in. A localized/shared error explains the unsuccessful server request.
- A secure-storage deletion failure is reported; the UI does not claim logout
  completed or navigate to Sign in while the local session remains authenticated.
- Confirmation is required. While pending, the row shows progress and is disabled;
  repeated taps do not issue duplicate requests.
- A delayed logout response cannot clear a newer authenticated session.
- Navigation replaces the route stack with Sign in. Theme/language preferences
  remain intact. The account widget and its profile state are disposed.

`LogoutCubit` coordinates remote logout and local cleanup. `AuthCubit.signOut`
remains a local primitive for HTTP 401 expiry and test/session restoration;
automatic expiry does not recursively call the logout endpoint.

## Backend limitations and remaining integrations

The supplied documentation explicitly says that this endpoint ends the web
session **without revoking Sanctum personal access tokens**. Mobile logout
deletes the app's token copy; actual server token revocation requires a backend
change. The client does not claim that a successful response revokes the token.

The collection also provides public `GET uae-pass/logout/{isMobile}/{isWebView}`.
It returns a URL and does not clear local authentication. UAE PASS login is not
integrated yet, so its logout redirect is deferred with that flow; the documented
inverted host selection also needs confirmation before choosing mobile flags.

Push-device deregistration is documented as a frontend step, but no deregistration
contract is supplied here and the app does not yet register devices with the
backend. It remains part of the push registration integration.

## Validation

Contract tests exercise generated Retrofit requests through a socket-free HTTP
adapter, including the method/path/headers, missing token, 200, 401, 403, 429,
500, connection errors, timeouts and malformed responses. Lifecycle tests cover
duplicate requests, newer sessions and secure-storage deletion failure. Account
widget tests cover confirmation/cancellation, successful/offline cleanup,
navigation, progress and disabled repeat taps. Native login/OTP/logout testing
uses the actual generated logout endpoint with a local HTTP adapter and the
simulator's real Keychain; it never calls the live logout endpoint.

Results (19 December 2026): **3,167 unit/widget tests passed**, static analysis
reported no issues, and the focused native iOS login/OTP/logout flow passed.
The normal Firebase-enabled development simulator app was rebuilt, installed
and launched. Logs are retained locally under `tmp/logout-backend-2026-12-19/`
(ignored by Git). Live backend acceptance remains to be checked with an account.
