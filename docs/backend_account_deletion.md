# Delete my account

Connected the existing Figma Account action to the supplied Postman
`03 - USER MANAGEMENT / Delete User` contract. This endpoint is explicitly also
used by the web Profile page for self-deletion.

## API and scope

`DELETE /api/users/{id}` uses Sanctum Bearer authorization and Accept JSON, with
no body, cookies or CSRF helper. HTTP 200 with a nonempty message, null data and
no error envelope confirms the operation. The already-deleted success envelope
is accepted. This is **soft deletion**, not permanent data erasure: the supplied
contract flags linked applications and preserves records. The Owner-only
`DELETE /api/users/{id}/force` and staff restore operations are not integrated.

`AccountDeletionRepository.deleteOwnAccount()` takes no user ID. Its implementation
fetches `GET /api/profile`, requires a positive integer ID, then uses only that ID
for deletion. No route argument, arbitrary input, managed-user ID or old cached
profile can choose the target.

The operation checks the auth revision after profile loading and before deletion.
Its Retrofit request also carries an internal expected-session revision. The
shared auth interceptor checks that opt-in binding before and after reading the
token, preventing a new login during credential preparation from dispatching the
old profile's DELETE with a newer session. Other requests keep their existing
behavior. An old result cannot sign a newer user out.

## Confirmation and cleanup

Account → Delete my account opens an English/Arabic confirmation. The explanation
states that access is lost and records may be retained; permanent erasure is not
promised. The user must acknowledge the consequence before Delete is enabled.
Cancel makes no request. Duplicate taps and dismissal/Back are blocked while the
operation is in progress. The entire dialog scrolls on small/landscape screens
and at enlarged text sizes.

`DeleteAccountCubit` binds consent to the session that opened the dialog. After
remote success it awaits `AuthCubit.signOut()` and secure token deletion, then
replaces the navigation stack with Sign in. Existing session listeners discard
private profile/history/file state. No automatic login, logout request or restore
call is made after deletion.

If secure-storage cleanup fails after the server has confirmed deletion, the
dialog explains that only local sign-out remains. Cancel stays disabled and
Finish signing out retries local cleanup without a second DELETE. It refuses to
clear a newer login. Failed/ambiguous remote requests do not claim deletion or
automatically retry; the ordinary 401/session and error mapping still apply.

## Backend responsibilities

The supplied description states that the general DELETE route lacks an ownership
or staff-permission check. The app restricts its own operation to the current
profile, but the backend must enforce self-or-authorized-staff access itself.
Do not treat client ID selection as a server authorization fix.

The same documentation says tokens are not revoked, restore leaves application
flags set, and soft deletion retains data. Those server behaviors are unchanged.
No live account, application or file was deleted, restored or modified while
implementing or testing this feature. There were no cross-account probes.

## Verification

Automated repository tests exercise the generated client and shared interceptor
with synthetic responses, including exact own-ID routing, missing/malformed
profile, HTTP 401/403/404/422/429/500, malformed successes, timeout, duplicate taps,
account-switch races and cleanup retries. Widget checks exercise required consent,
Cancel, successful sign-out, failure correction, pending dismissal protection and
280×653 / 568×320 layouts in both languages/themes at 3× text.

- Full regression: **3,407 tests passed**.
- Focused account-deletion, Account, network and auth-transport checks:
  **153 passed**, including the credential-preparation session-switch regression.
- Native iPhone 16 Pro Max / iOS 18.6: **2 fixture-only scenarios passed**,
  English/light and Arabic/dark (3 reported completions including teardown),
  with a successful driver exit.
- Static analysis: **no issues**. Logs are retained under
  `tmp/account-deletion-2026-12-21/` (ignored by Git).
- The normal Firebase-enabled development iOS build passed, and the updated app
  was installed and launched on the simulator after fixture testing.

Real deletion remains untested until a disposable account is explicitly chosen
for that destructive acceptance step.

## Signing up again after deletion

The registration contract uses `email:rfc,dns|unique:users` and unique mobile;
both uniqueness checks include soft-deleted accounts. Soft deletion therefore
does not free the email or mobile for a new signup. Supporting reuse requires
an explicit backend lifecycle decision, such as an authenticated restoration
flow or revised deletion/registration policy. The mobile client must not silently
restore records or bypass registration validation.

In a simulator follow-up, the visible well-formed email received the backend
message "The email field must be a valid email address." A read-only DNS check
of its `euploading.com` domain returned NXDOMAIN for MX/A queries. One deliberately
incomplete validation-only register request (email only, all other required
fields omitted) returned HTTP 422 with that same email field error. Thus this
particular rejection is consistent with the documented DNS rule, independent of
the separate soft-deleted-identifier uniqueness restriction. No new account or
notification was created, and the user's populated simulator form was unchanged.
