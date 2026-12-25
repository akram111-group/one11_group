# Face ID and fingerprint sign-in

Implemented after inspecting `mutant_biometrics`:

- `features/auth/data/services/biometric_login_service.dart`
- `features/profile/presentation/widgets/profile_biometric_login_tile.dart`
- `features/auth/presentations/screens/sign_in_screen.dart`
- `core/presentation/blocs/auth/auth_bloc.dart`
- The reference repository's authenticated-session saving and cache clearing.

The shared pattern is explicit opt-in, an OS biometric-only prompt, an in-memory
unlocked session, account/token checks around the asynchronous prompt, secure
local preference storage and ordinary password fallback. No password is stored
for Face ID, no biometric data is collected by Flutter, and no backend biometric
endpoint is invented. The pinned [local_auth 3.0.2 documentation](https://pub.dev/packages/local_auth/versions/3.0.2)
was checked for enrollment discovery, biometric-only authentication and errors.

## User flow

1. Sign in normally, including OTP if the backend requests verification.
2. Account → Sign in with Face ID / fingerprint / biometrics enables the option
   only after a fresh profile lookup and successful OS authentication.
3. Closing and restarting the app leaves the enrolled token locally locked.
   Guest Home stays public. Private actions lead to sign-in.
4. Sign in offers the device-appropriate biometric button only with an enrolled,
   nonexpired saved session and an available enrolled biometric sensor.
5. A successful prompt unlocks the saved token. `GET /api/profile` must still
   succeed and return the same account ID before biometric sign-in succeeds.
   Existing private-action continuation callbacks are preserved.
6. Turning the setting off removes biometric gating for future launches while
   keeping the current session. Logout, current-session 401 and account deletion
   clear the token record and its biometric metadata together.

Cancellation stays silent and keeps password sign-in available. Lockout, missing
hardware/enrollment, invalid session and authentication failures have localized
English/Arabic feedback. Face ID, fingerprint and Android strength-class labels
are selected from available biometric types. The app uses `biometricOnly: true`;
the feature does not silently fall back to the device PIN/passcode.

As in the reference, setup requires a session unlocked by ordinary sign-in in
the running app. An older automatically restored, unenrolled session is asked
to sign in again before enabling. No biometric opt-in is enabled automatically.

## Session and storage adaptation

The 111 API returns opaque Sanctum tokens and provides no refresh endpoint or
documented expiry. The reference's JWT/expiry/refresh assumptions and Sumsub
checks were not copied into this API contract.

`TokenStorage` retains the existing `one11_session_tokens` secure-storage key.
An opted-in record adds only a positive `biometricUserId`. The token is not copied
to a second preference or stored in plain preferences. The in-memory unlocked
token is never serialized. Diagnostic snapshot strings are redacted.

`TokenStorage.read()` returns null for a locked enrolled session. Auth restoration,
route guards and the shared Bearer interceptor therefore cannot use that token
before local authentication. Only `BiometricLoginService` uses the separate
snapshot reader to prepare its prompt. UI visibility alone is not the gate.

The service validates auth revision, storage revision, saved token and account
binding around asynchronous operations. Account switching, logout, disabling or
token replacement invalidates an old prompt. Duplicate taps cannot open multiple
prompts. Profile/network failure after a successful local prompt re-locks the
session; a delayed result cannot lock or sign out a newer account.

A new password/OTP login saves a new session without inheriting the old biometric
binding. Enable the option again for that new saved session. This conservative
adaptation is needed because the 111 login result only guarantees a token, not
a verified account identity alongside it. It avoids carrying another session's
opt-in into a replacement token.

Without biometric opt-in, existing saved-session restoration remains unchanged.
This preserves the approved guest/public Home behavior and existing users' flow.
The app stays unlocked when merely backgrounded within the same running process,
matching the inspected reference; it does not add an unsolicited inactivity lock.

## Platform setup and acceptance limits

Existing setup was checked: `NSFaceIDUsageDescription` on iOS, Android
`USE_BIOMETRIC`, `FlutterFragmentActivity` and AppCompat themes. The existing
pinned local_auth and secure-storage libraries were reused; dependencies were
not upgraded.

Tests use synthetic tokens, in-memory secure storage, a fake authenticator and
fixture profile data. Native fixture tests exercise UI and state transitions,
not a real OS Face ID match. Actual device enrollment, iOS permission dialogs,
real face/fingerprint matching and platform lockout require a physical-device
acceptance check. No live account enrollment, credential change or backend
security bypass was performed.

For physical-device acceptance, install a release build of the dev flavor. An
iOS debug build may require launching through Flutter/Xcode again after it is
terminated, so it is unsuitable for checking independent cold-start behavior.
Sign in normally, enable the option and complete the real OS prompt, terminate
and reopen the app, then use the biometric button on sign-in. Also check prompt
cancellation, password fallback, loss of network, disabling the option and
logout. Simulator fixture results do not establish that those real-device checks
passed.

Validation completed:

- `flutter analyze`: no issues found.
- Full `flutter test` regression: 3,448 tests passed.
- Recheck after device signing setup: all 3,448 tests passed again and static
  analysis remained clean. The dev-flavor release build installed and launched
  on the connected physical iPhone. A separate `devicectl` restart also launched
  successfully without the Flutter debugger. Real biometric recognition and
  end-to-end account access still require the device owner's acceptance check.
- Native simulator audit: both English/light and Arabic/dark scenarios passed,
  covering opt-in, locked-session access, cancellation, successful unlock and
  disabling the option. The authenticator and backend were fixtures as described
  above.
