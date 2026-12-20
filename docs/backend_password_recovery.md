# Forgot and reset password integration

Forgot Password opens from Sign in. Email and mobile/calling-code modes request
an OTP, verify it, then accept a strong matching password and confirmation.
Continue is disabled until each step is valid; pending work blocks duplicates.
English/Arabic strings and Arabic/Persian digit normalization are included.

## API flow

1. Public `PUT forgot-password`: username and mobile areaCode only.
2. Public `PUT verify-otp`: same identifier, six-digit OTP and
   `type: resetPassword`. Resend uses `PUT resend-otp` without code/type.
3. Public `PUT reset-password`: original username, mobile areaCode when applicable,
   password and password_confirmation. No Bearer token, cookie, OTP or user_id.
4. Clear temporary recovery state and replace the route stack with Sign in.

This follows the supplied `01.05` / `01.04` / `01.06` collections. The earlier
implementation used own-account change-password and a server session cookie;
this revision uses the explicitly requested reset-password contract instead.
Recovery now works without session cookies. The verification token remains only
in memory as a client workflow gate; it is never persisted or sent to reset.
The isolated Dio client never attaches global login credentials, follows no
redirects, and closes when recovery is disposed. Global AuthCubit/TokenStorage
are untouched. Recovery intentionally does not survive app restart.

Password rules match the API: 8–100 characters with uppercase, lowercase and a
number, plus matching confirmation. HTTP 422 errors attach to password controls
and clear on edit; 404 and other failures remain visible and retryable. A failed
reset does not discard verification; success clears it to prevent resubmission.

## Backend security limitation

The supplied reset-password documentation explicitly states that the public
endpoint does not check OTP, a reset token or a server session. The app's OTP
prerequisite is a UI/workflow safeguard; it does **not** fix the server-side
authorization defect. Backend enforcement tying a one-time reset authorization
to the account is required before production use. Existing sessions/tokens also
remain valid after a change according to the documentation.

## Validation

Local HTTP adapters cover email/mobile request payloads, public headers, OTP
prerequisites, missing cookies, invalid identifiers, failed verification/retry,
404/422/429/500 reset responses, weak/long/mismatched passwords, and cleanup.
The widget flow covers Arabic OTP digits, disabled invalid fields, inline server
validation, correction/retry, no saved auth token, and final Sign in navigation.
Automated tests do not send real messages or change real passwords. In the
separate authorized disposable-account audit, the live forgot-password endpoint
returned success. Both attempts using user-supplied codes were rejected with
HTTP 400; the latest response was `OTP does not match!`. No password reset was
attempted. Successful live verification/reset remains unconfirmed. See
[the combined audit](auth_profile_audit.md).

Reset collection validation: **12 focused tests passed**, static analysis
reported no issues, and the Firebase-enabled iOS simulator build passed and
was installed. Logs are under `tmp/reset-password-2026-12-20/` (ignored by Git).
