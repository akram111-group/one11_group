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
  session. Profile retrieval is integrated on Account/Personal Details entry; see backend_profile.md.

## Password recovery dependency

The `Verify OTP - Password Reset Flow` scenario adds `type: resetPassword`.
It is now connected through Forgot Password using a separate in-memory reset
workflow and the public reset-password endpoint. See
[backend_password_recovery.md](backend_password_recovery.md) for its backend
limitations, validation and live acceptance limits.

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
