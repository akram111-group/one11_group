# Authentication/profile Figma and Postman gap review — 21 December 2026

This is a fresh read-only implementation audit. No startup behavior or production
feature code was changed by this review.

## Sources checked

- Latest supplied `111Group postman 2/111group-complete-api.postman_collection.json`.
  Re-enumeration found **94 client scenarios / 18 unique method-path pairs** in
  Authentication and User Profile after excluding UAE Pass and corporate signup.
  The set exactly matches `test/fixtures/auth_profile_postman_endpoints.json`:
  no missing or unexpected endpoints.
- Live Figma Screens page `0:1`, plus design context/screenshots for
  [Sign in](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/?node-id=27-5270),
  [Signup](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/?node-id=27-5594),
  [Account](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/?node-id=63-27271),
  and [Personal details](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/?node-id=61-26450).
- Follow-up guest-access decision: inspected design context/screenshots for
  [Home](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/?node-id=46-10641)
  and [Safety Box introduction](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/?node-id=23-4332).
  Home explicitly offers View Services and Sign in. Safety Box says it is
  available once signed in and offers Sign in to open / Create a free account.
- Current routes, Welcome, App session restore, auth storage/interceptor, auth
  navigation handlers, profile model/repository, and Account action handlers.

## Implemented client API flows

Email/mobile login, signup, OTP verification/resend, forgot/reset password,
secure token save/restore, logout, profile load/edit/photo, Visa nationality,
own-password change, PIN create/change, PIN-reset email request/explicit token
confirmation, and Save Box list/upload/delete are integrated. The latest
[endpoint test audit](auth_profile_endpoint_test_audit.md) records 3,315 passing
unit/widget checks, 181 focused checks and 13 passing native scenarios.

Endpoint coverage is not the same as completion of every Figma action or live
backend acceptance. UAE Pass remains excluded by user instruction.

## Startup and token routing — corrected Figma decision

**Guest Home is intentional, not a missing authentication gate.** The earlier
version of this audit incorrectly classified signed-out startup to Home as a
gap. The user clarified that the decision must follow Figma; the guest Home
and Safety Box designs confirm public browsing with authentication on private
actions. Do not force Sign in at application launch merely because no token is
stored.

`App._restoreSession` reads secure storage through `AuthCubit.restore`.
`WelcomeScreen._start` independently waits three seconds and unconditionally
replaces Welcome with Home. Therefore **both saved-session and signed-out users
currently land on Home**. Existing Welcome tests explicitly assert guest Home.
Home's Account/Sign in action adapts to auth state; private editors and Save Box
have their own auth handling. Explicit logout replaces the stack with Sign in.

The design-aligned behavior is:

| Session result | Required destination |
|---|---|
| Restored usable local token | Home with authenticated Account/private actions; no forced login |
| No token, empty/corrupt stored token, or known-expired token | Guest Home, with Sign in and Create account entry points |
| Storage restoration still pending | Public Home may open; private actions must wait for the auth result |
| Secure-storage read error | Keep public browsing available and show a recoverable error; do not grant private access |
| Token rejected with a current-session 401 | Clear that session; keep public browsing available and require sign-in for private access |
| An old request fails after a newer login | Preserve the newer session |
| PIN reset deep link | Preserve the confirmation destination and sign-in continuation |

Token presence alone cannot prove server validity. Sanctum provides no refresh
or token-inspection endpoint in these flows, so a locally restored opaque token
may be rejected by the first protected call. Current-session 401 clearing and
stale-session protection already exist. A mandatory global redirection to Sign in
for every 401 is not required for guest Home. Preserve background/foreground and
deep-link behavior; private sign-in continuations should return to the requested
action after authentication.

Follow-up validation: **267 existing tests passed** across Welcome, Home,
Safety Box introduction, authenticated Home actions and token/network handling.
They cover guest startup to Home, guest sign-in/signup entry points, returning
from authentication to Home, and authenticated Account navigation. Log:
`/private/tmp/one11-guest-home-decision-tests.log`. No production routing change
was required for this decision.

## Remaining integration and design gaps

| Item | Evidence and remaining work |
|---|---|
| Terms of Service / Privacy Policy | Visible on Figma signup/sign-in. Production handlers currently show the unavailable message. Approved destinations/content need wiring. |
| Face ID / biometric sign-in | Closed in the follow-up: local biometric opt-in, gated saved-session restoration and sign-in are implemented using the reference pattern. See [biometric sign-in](backend_biometric_sign_in.md) for validation and physical-device acceptance limits. |
| Notifications | Account bell and preference exist in design. Backend preference/push/device registration and notification inbox are not connected by the current profile integration. |
| Delete my account | Closed in the follow-up: the collection's general Delete User request explicitly supports own-account soft deletion. Own-profile ID resolution, consent and session cleanup are now implemented; see [account deletion](backend_account_deletion.md). |
| Signup explanatory copy | Figma and the current translation promise an immediate mobile code. Detailed registration docs instead say no OTP/token until first login. Resolve the general-guide conflict with backend and align app copy. |
| OTP / recovery / password and PIN security designs | UI/API flows exist, but no dedicated OTP, forgot/reset-password, change-password, change-PIN or PIN-reset-confirmation frames were identified in the current Screens page. Shared app styles are used; exact designer approval remains outstanding. |
| HTTPS PIN-reset email links | Paste and custom-scheme confirmation exist. Direct HTTPS-to-app opening still requires iOS/Android domain association and server association-file deployment. |
| Save Box file viewing | List/upload/delete exist. In-app preview/download/share remain outside the completed integration. |
| International calling codes | Picker currently supports nine countries. Other profile codes fail explicitly rather than silently replacing the country; broader international support remains. |
| Account summary metadata | Figma's payment-overdue count, password-changed age and unread-notification indicator are not populated by the current profile mapper. They need appropriate API sources; sample design values must not be invented. |

The Personal Details design contains name, DOB, contact fields and optional photo;
these are connected. The Account screen now has a single Personal details row
for editing these fields. Optional profile nationality/job-title fields and signup photo/nationality
are not exposed as extra controls by those Figma forms; their absence is not a
missing required control from the inspected design.

## Acceptance still outstanding

The earlier authorized live login/profile/save/avatar/logout checks succeeded.
Successful live OTP/recovery is unconfirmed because supplied codes were rejected.
No new real messages, account changes, password/PIN mutations or file operations
were performed in this review.

Documented backend recovery authorization, Sanctum logout revocation and Save Box
authorization/storage issues still require backend fixes. Client tests cannot
establish that those server defects are resolved. See the endpoint audit and
feature-specific backend documents for the existing evidence and limitations.
