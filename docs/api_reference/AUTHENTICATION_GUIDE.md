# Authentication Guide

How identity works in the 111 Group API, read from the auth controllers, the Sanctum config and the routes.

## Section E answers (login identifiers)

- **Email and mobile share one endpoint and one field.** `POST /api/login` takes a single `username` field. The controller inspects it: if it validates as an email it is treated as an email; otherwise it is treated as a mobile number and the `areaCode` field is used alongside it (ProfileController login path). There is **no** separate login endpoint per identifier, and **no** account-selection step.
- So: **both email and mobile, through one identifier field.** Not separate endpoints.
- **Additional mechanism:** UAE Pass (OAuth-style redirect/callback) is the only alternative sign-in. There is no social login, no magic link, and no refresh-token endpoint.

## Token model

- Primary auth is **Laravel Sanctum**. A successful `POST /api/login` returns a personal access token; send it as `Authorization: Bearer <token>`.
- The same `auth:sanctum` guard also accepts the **first-party session cookie**, which is why most `/api/*` requests in this collection set `protocolProfileBehavior.disableCookies` — so a stray session cookie cannot silently authenticate a request that is meant to test the bearer token.
- A handful of legacy routes use the **session guard** (`auth`) and need a CSRF token; the collection's **Refresh CSRF Cookie** step handles that.
- Always send `Accept: application/json`. Without it, an unauthenticated call is redirected to `/login` as HTML instead of returning `401 {"message":"Unauthenticated."}`.

## Registration and OTP

1. `POST /api/register` creates a Client account and triggers an OTP (email or SMS depending on the identifier). An **unverified** user receives `200` with the OTP sent and **no token yet**.
2. `PUT /api/verify-otp` with the code returns the token. `PUT /api/resend-otp` re-sends it.
3. Registration is rate-limited (`throttle:register`, 5/min). Login is effectively unthrottled (a very high limit).

## Password reset

- `PUT /api/forgot-password` sends an OTP; `PUT /api/verify-otp` (password-reset flow) validates it; `PUT /api/reset-password` sets the new password.
- **Security finding (confirmed at runtime):** `PUT /api/reset-password` is public and does not verify that the OTP step happened — it changes the password from `username` + new password alone. See [KNOWN_LIMITATIONS.md](KNOWN_LIMITATIONS.md). Documented, not fixed.

## UAE Pass

- `GET /api/uae-pass/redirect/...` returns the authorize URL; `GET /api/uae-pass/callback` handles the return.
- Web flow exchanges the `code` with UAE Pass server-side.
- **Mobile flow (`isMobile=true`) trusts a caller-supplied identity JSON in the `token` field** and issues a Sanctum token for the matching account without verifying it against UAE Pass (UaePassService.php:68-120). Confirmed at runtime. Documented, not fixed.
- `POST /api/uae-pass/manual-linking` links a UAE Pass identity to an existing account and is public.

## Logout and token lifetime

- `GET /api/logout` ends the session but **does not revoke the bearer token** — the token keeps working afterward. To invalidate a token you must delete its `personal_access_tokens` row or rotate the password.
- Tokens have no explicit expiry set in the Sanctum config observed; treat them as long-lived.

## Roles

After authentication, authorization is by Spatie role plus in-controller checks plus (UI-only) frontend access rights. Many signed-in endpoints have no server-side role check. See [ROLES_AND_PERMISSIONS.md](ROLES_AND_PERMISSIONS.md).
