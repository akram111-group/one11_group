# Authentication and profile audit — 2026-12-20

See the [21 December Postman review](postman_auth_profile_review.md) for the
newer source package, endpoint coverage and native Bearer/CSRF validation.
The later [account-security implementation](backend_account_security.md) closes
the own-password, existing-PIN and in-app PIN-reset gaps listed in this historical
audit. Its HTTPS email-link association still needs external domain setup.

Scope: registration, sign-in, login verification, forgot/reset password, secure
session handling, logout, personal details, profile photo, Visa nationality,
community joining and Save Box/PIN. Compared API contracts with the supplied
Postman collections and the available Figma screens. Live acceptance used only
the explicitly authorized disposable development account.

## Fixes

- Authenticated Home now displays Account and opens the Account tab. Signing out
  restores Sign in.
- Recovery email and OTP inputs stay left-to-right in Arabic. OTP accepts Arabic
  and Persian digits, normalizes them and limits input to six digits. Recovery
  controls block edits while a request is running.
- Personal Details Save remains disabled while required fields are invalid.
- Relative profile/community photo paths use the documented file-view endpoint,
  preserving support for absolute HTTP(S) CDN image URLs. The live account's
  `profileImage` path returned HTTP 206 and `image/jpeg` through that endpoint.

## Live acceptance

| Check | Result |
|---|---|
| Unauthenticated profile | HTTP 401 |
| Existing verified account login | HTTP 200; token issued |
| Authenticated profile | HTTP 200 |
| Same-value personal-details save | HTTP 200; re-fetch preserved submitted fields |
| Own profile photo through file-view redirect | HTTP 206; JPEG |
| Community nationality and browse lookups | HTTP 200 |
| Forgot-password request | HTTP 200; two requests sent |
| User-supplied recovery codes | Both HTTP 400; latest response `OTP does not match!` |
| Password reset | Not attempted after failed verification |
| Logout | HTTP 200; private local audit token/profile files removed |

Successful live signup/new-account OTP, recovery verification/reset, photo
upload, community membership changes, PIN creation/reset, and Save Box mutations
are **not confirmed**. Existing-account credentials cannot verify new signup;
the audit preserved existing account data and did not alter files or memberships.
Visa nationality was unset, so its live write was skipped to preserve that state.

## Automated and design coverage

The full host suite passed **3,261 tests**. It covers API request contracts,
validation and disabled actions, token persistence/restoration, stale-session
races, expired sessions, inline errors, recovery gating, profile re-fetch,
community selection, Visa nationality, PIN setup and protected file workflows.
These API tests use local fixtures and do not prove live server acceptance.

Static analysis reported no issues. The focused native iPhone simulator audit
passed all 11 flow tests (12 reported completions including teardown): sign-in,
signup, Account, Personal Details, PIN setup, Save Box, community, Visa, combined
login/verification/session/profile/logout, and two recovery language/theme flows.
Recovery screenshots were visually inspected. Native fixtures never send real
OTP messages. Logs are in `tmp/auth-profile-audit-2026-12-20/` and screenshots in
`output/app-audit/ios/` (both ignored by Git).
The normal Firebase-enabled development simulator build also passed and was
installed after the audit harness. No live account credentials were found in
tracked or unignored project files.

Figma provides sign-in, signup, Account, Personal Details, PIN/Save Box, Visa and
community layouts. Signup extends the design to collect backend-required first
and last names, DOB and password confirmation. OTP, forgot-password and reset
screens have no supplied Figma frames, so they follow shared app styles; exact
designer approval is still outstanding for those screens.

## Remaining work and backend blockers

These are documented backend contract issues, not newly attempted bypasses:

- The reset-password contract documents no server enforcement of OTP/reset
  authorization. Backend must enforce a verified, expiring recovery credential.
- Logout does not revoke issued Sanctum tokens according to the supplied docs.
- Save Box docs flag defective PIN checking, missing PIN enforcement on
  upload/delete, public file access, quota accounting and physical deletion
  issues. Client workflow gates cannot resolve server authorization defects.
- Community member responses include contact information beyond the visibility
  described in Figma. Backend privacy alignment is required.

App features still separate or unavailable: authenticated password change,
changing an existing PIN with its old PIN, in-app PIN-reset confirmation, Save
Box preview/download/share, UAE PASS integration, actual biometric sign-in,
push/notification backend preferences and account deletion. Visa requirement
content still uses the existing design data source.

Successful live OTP recovery and backend authorization fixes are required before
calling the entire flow production-ready. See the feature-specific backend docs
for request fields, response handling and implementation details.
