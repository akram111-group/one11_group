# Profile loading and editing

Sources: supplied `02 - USER PROFILE / 02.01 - Profile [Client Portal]` Get My
Profile and Update My Profile requests. Implements the existing Account and
Personal Details screens through Retrofit datasource → selected profile model →
AccountRepository → Cubits, following the existing authentication structure.

## Requests and UI

- `GET /api/profile`: authenticated with the stored Bearer token. Accepts the
  documented empty success message; validates status/data rather than requiring
  the nonempty message used by login endpoints.
- Maps first/last name, email, calling code, mobile, optional birthday and photo,
  UAE PASS link presence and PIN presence. Missing PIN information stays unknown;
  null PIN means not configured. Hash contents are never retained in the model.
- Optional photo response aliases: usable `profileImage` first, then `image`, as
  requested. Relative HTTP(S) URLs resolve against the API base. Unsupported or
  malformed values fall back to the existing initials avatar. The trimmed
  Postman response omits this field, so live response acceptance is still needed.
- `POST /api/profile`: multipart name, lastName, email, mobile, areaCode and
  calendar date dob. Optional `profileImage` is a real file upload; omitting a
  photo omits the key entirely, preserving the backend's existing image.
- Only displayed fields are submitted. Nationality/job title, role/status and
  permissions are not overwritten with defaults or copied from the raw response.
- Re-fetches GET after save because the POST returns no profile and may retain
  a UAE PASS-linked email. Returning to Account triggers its existing refresh.
- Maps documented HTTP 400 email/mobile conflict messages to their fields and
  preserves 422 validation maps. Inputs retain edits and allow correction.
- Session revision checks prevent old responses populating a newer login. HTTP
  401 uses the existing interceptor's matching-session token cleanup. No raw
  profile JSON, OTP, token or PIN hash is persisted in a profile cache.

## Scope and response limits

This integration covers profile reads and personal details/photo updates.
Account statistics absent from the response remain unavailable, and no
biometric/push enrollment is inferred. Preference writes remain unavailable.
New PIN creation is now integrated as a Save Box dependency (see backend_save_box.md); Visa/Passport, Save Box files,
PIN reset/change and authenticated password-change screens are separate flows.
The reset-password flow is documented in `backend_password_recovery.md`.
Own-account password change, existing PIN change and in-app PIN reset confirmation
are now implemented; see [backend_account_security.md](backend_account_security.md).

Birthday may be absent from the trimmed profile response and remains blank until
provided. Personal Details currently supports the existing calling-code list;
an unsupported server calling code reports a load error instead of silently
defaulting the user to UAE. Live acceptance on 2026-12-20 confirmed the
`profileImage` key with a relative `files/` path. Relative photo paths now use
`GET /api/open-file?file=...`, whose redirect returned the account's JPEG image.
Absolute HTTP(S) CDN URLs remain supported; `image` remains a compatibility alias.

Profile reload after login occurs when Account/Personal Details is opened.
There is no persistent global user/permissions cache or eager login-time fetch.
If the update succeeds but its mandatory re-fetch fails, the UI reports a
failure and retains edits; reloading the profile resolves the canonical state.

## Verification

Local HTTP adapter tests exercise generated requests, authentication, multipart
fields/photo omission, canonical re-fetch, conflict/validation mapping, 401,
missing tokens, session replacement and both photo field names. Account and
Personal Details widget tests exercise field correction and existing UI flows.
Native testing uses a socket-free HTTP fixture with the actual profile repository
and secure token storage. No live profile reads/uploads or CometChat updates
are performed by automated tests.

The separate, explicitly authorized disposable-account audit successfully read
the profile and saved its existing personal details without changes, then
reloaded and confirmed those values were preserved. No live photo was uploaded.
See [the combined audit](auth_profile_audit.md) for current results and limits.

Results: **3,213 unit/widget tests passed**, static analysis is clean, and the
focused native iOS login → profile → logout flow passed. Evidence is retained
under `tmp/profile-backend-2026-12-20/` (ignored by Git).
