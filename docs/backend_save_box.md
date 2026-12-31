# Save Box and PIN dialog integration

Sources: supplied `02.03 - Save Box PIN Dialog` and `02.04 - Save Box` collections.
Uses protected Retrofit endpoints, repositories, Blocs and the existing shared
PIN field, theme, English/Arabic localization and Home introduction sheet.

The [updated mobile section](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/-Updated--111-Group-App-UI-Improvement-4--Copy-?node-id=1106-5311) covers PIN setup, verification, files and sheets.

## Flow and contracts

- Home opens the protected Safety Box screen directly after authentication.
  Profile data determines whether to show PIN setup or PIN entry. Setup
  returns to verification without reusing the new PIN or opening any files.
- The entered four-digit string, preserving leading zeroes, is sent to
  `POST /api/user-files` as `{pin: ...}`. The success response is a bare array.
  HTTP 403 displays the invalid-PIN response and leaves files locked; it does
  not clear the login token. HTTP 401 expires the matching login session.
- The file list is held only in memory. The PIN is cleared after successful
  entry and is not retained for refreshes, preferences, diagnostics or uploads.
- Forgot PIN checks the device owner before calling `GET /api/pin-reset` with
  no body. Only an explicit absence of device credentials permits email-only
  recovery. Cancellation leaves the email unsent and files locked.
  The user taps the link in the email to confirm the reset and create a new PIN.
  See [PIN recovery](backend_account_security.md#emailed-reset-links).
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
- Reset/open/upload/delete cannot overlap through the Bloc. Picker cancellation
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

## File actions

The authenticated file list drives the menu. The app resolves a selected ID
to its original server path only while the vault is unlocked in that session.
View, Download and Share request bytes via the documented public
`GET /api/download-file?file=...` route. Requests omit credentials and refuse
arbitrary redirects. A valid signed HTTPS storage redirect is supported.
The PIN and the file list are never persisted by the Bloc. The public route
still needs server-side access control before release.

View passes recognized PDF, PNG and JPEG bytes to the device viewer.
Download opens the native save dialog. Share exports a file via the share sheet.
File size is displayed only when provided. Upload accepts one file from Camera,
Photos or File. Camera and Photos show a thumbnail and stream the selected
image at the resolution supplied by the picker. All three sources require
explicit confirmation and use the same size limit and multipart endpoint.
Cancelling a picker sends nothing. A session change discards pending results.
PIN reset links are handled by the Account security flow.

## Original verification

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
