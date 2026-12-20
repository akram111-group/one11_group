# Verification collection review

Source: supplied Postman `01.04 - Verification [Public Website]` collection,
reviewed 20 December 2026. Login verification and resend were implemented with
sign-in; this review checks the complete collection against that implementation.

## Implemented login verification

- Public JSON `PUT /api/verify-otp`: `username`, six-digit string `otp`, and
  `areaCode` for mobile. Email omits `areaCode`; regular login omits `type`.
- Public JSON `PUT /api/resend-otp`: `username` and mobile `areaCode` only.
  No password, previous code, Bearer token or session cookie is attached.
- Empty/invalid identifiers, missing mobile calling code, and incomplete codes
  are rejected locally. Leading zeroes are retained. Arabic/Persian digits from
  the UI are normalized to ASCII.
- Only a successful verification response containing a nonempty `data.token`
  authenticates the user. Secure storage completes before navigation to Home.
- Documented 400 messages remain visible and retryable. Resend failures retain
  the entered code; a successful resend clears it and stays on Verification.
  SMS delivery diagnostics are removed while retaining email-login guidance.
- Verify/resend disable one another while pending. No OTP expiry or resend
  cooldown is invented. Disposed or superseded requests cannot replace a newer
  session. Profile retrieval remains a separate pending endpoint integration.

## Password recovery dependency

The `Verify OTP - Password Reset Flow` scenario adds `type: resetPassword`.
According to the supplied documentation, its reset authorization is stored in
the server session and requires cookies on the subsequent password request.
The current mobile login verification uses Bearer tokens without a cookie jar.
This password-recovery variant is **not implemented** by the regular login flow;
it must be connected with Forgot Password / Set New Password and the documented
session-cookie lifecycle. A returned login token alone does not establish that
the password reset window will work.

## Validation

Expanded contract tests cover error/retry behavior, public requests with an
existing saved session, missing identifiers/calling codes, and SMS delivery
failures. Widget/lifecycle tests cover resend failure recovery and mutual
exclusion of verify/resend requests. Requests use local HTTP adapters or explicit
repository fixtures; no real OTP email/SMS or account verification is performed.
The prior native login/OTP/session/logout audit also exercised the existing OTP
screen with simulator Keychain storage. This review adds tests, with no change
to the production verification implementation.

Results: **102 focused tests passed**, static analysis reported no issues, and
Git whitespace checks passed. Logs are retained in
`tmp/verification-review-2026-12-20/` (ignored by Git).
