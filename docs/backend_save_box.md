# Save Box and PIN dialog integration

Sources: supplied `02.03 - Save Box PIN Dialog` and `02.04 - Save Box` collections.
Uses protected Retrofit endpoints, repositories, Cubits and the existing shared
PIN field, theme, English/Arabic localization and Home introduction sheet.

## Flow and contracts

- Home checks PIN presence through authenticated profile data. Missing PIN
  routes to Account setup. Configured PIN opens the protected Save Box route.
- The entered four-digit string, preserving leading zeroes, is sent to
  `POST /api/user-files` as `{pin: ...}`. The success response is a bare array.
  HTTP 403 displays the invalid-PIN response and leaves files locked; it does
  not clear the login token. HTTP 401 expires the matching login session.
- The file list is held only in memory. The PIN is cleared after successful
  entry and is not retained for refreshes, preferences, diagnostics or uploads.
- `GET /api/pin-reset` sends no body. It shows a check-email confirmation and
  does not clear the PIN or unlock files. The user must follow the emailed link
  to confirm reset, then create a new PIN. No profile reset token is consumed.
- `POST /api/user-files/upload` streams one picked file as multipart key `file`.
  Client checks that it is nonempty and smaller than 25 MiB. The response's
  `files` array replaces the list. The server controls total storage quota;
  responses do not expose sizes needed for an accurate client-side total.
- `POST /api/user-files/delete` sends only an ID from the unlocked file list,
  after explicit confirmation. Its `files` array replaces the list.
- The app blocks upload/delete until PIN opening succeeds, even though those
  backend endpoints do not enforce PIN. Failures preserve the existing list.
- Lock, route disposal and normal background/hidden lifecycle clear access and
  files. A native file-picker handoff is exempt from background locking while
  the picker is active. Reopening the screen requires PIN again. Session changes
  invalidate pending responses and prevent old access being reused.
- Reset/open/upload/delete cannot overlap through the Cubit. Picker cancellation
  sends no upload. Provider/storage diagnostics from 5xx responses are masked.

## New PIN dependency

The existing Account PIN setup now calls `POST /api/create-pin` only after a
fresh profile reports no configured PIN. It sends the four-digit PIN string
after UI confirmation and re-fetches profile to confirm creation. It refuses
to overwrite an existing PIN. Changing an existing PIN with its old PIN is a
separate `02.01` flow and is not implemented by this creation operation.

## Backend limitations and separate work

The collection flags defective PIN checking, missing PIN enforcement on upload
and delete, public file access, incorrect aggregate quota checks on S3, and
deletion that may leave physical files behind. These require backend fixes;
client workflow gates do not secure server access. The app sends the user's PIN
normally and never substitutes a profile hash or exploits alternate endpoints.
Live unlock acceptance requires confirming correct PIN handling on the backend.

This implements the supplied list/upload/delete and reset-email endpoints.
File preview/download/share and in-app consumption of the emailed reset link
are separate flows; no public-download workaround is added here. No file is
automatically opened inline and filenames are rendered as plain text.

## Verification

HTTP adapter tests exercise generated requests and response shapes, wrong PIN,
missing auth, public list wrappers being rejected, file size guards, file-ID
membership, lock/session races and reset requests. UI tests cover wrong PIN,
reset without unlock, confirmed/cancelled deletion, cancelled/successful picker
selection, list replacement, screen reopening and background/resume locking.
PIN creation tests verify profile gating and canonical status re-fetch.

The native iOS test uses the actual generated HTTP requests with local fixtures:
login/OTP → profile → wrong PIN → correct PIN → file list → confirmed deletion
→ lock → reset-email confirmation → logout. It does not send real email,
upload files, delete real files or probe backend security issues.

Results: **3,231 unit/widget tests passed**, analysis reported no issues, and
the focused native iOS flow passed. A lifecycle assertion was corrected to
inspect the UI after resume, when Flutter can render the locked state. Original
simulator login/preferences are restored by the test. Logs are retained under
`tmp/save-box-backend-2026-12-20/` (ignored by Git).
