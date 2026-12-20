# Client registration backend integration

Branch: `backend/auth`. Contract source: the supplied 111 GROUP Postman collection,
`01 - AUTHENTICATION / 01.02 - Registration [Public Website] / Register Client`.

## Endpoint and configuration

`POST /api/register`, public, `multipart/form-data`, `Accept: application/json`.
The dev API base URL is `https://app111.mutant.ae/api/`; Retrofit uses the relative
path `register`, retaining `/api/` exactly once. The dev URL is configured in the
ignored `env/dev.env` and generated through Envied. Staging/production retain
their previous placeholder configuration. A fresh checkout must set its local
dev environment and run `bash scripts/generate.sh`.
After changing an existing env file, run `dart run build_runner clean` before
generation: the pinned Envied generator can otherwise retain its cached value.
Flavor tests compare generated URLs with their local env declarations to detect
this mismatch.

The datasource marks this request with `AuthInterceptor.skipAuth`; an existing
session token is not attached. This endpoint neither issues a token nor sends
OTP. The app does not authenticate the newly created account. First login is a
separate integration and will initiate verification according to its contract.

## Structure

Following `mutant_biometrics`, the implementation uses a Freezed request model,
an `AuthRemoteDataSource` interface and Retrofit implementation, a domain
repository interface, an injectable repository implementation and shared
failure mapping. One11's existing `CreateAccountCubit` and request states keep
presentation and session lifecycle handling consistent with the current app.
Backend field names and multipart construction stay in the data layer.

## Payload and form

| Wire name | Input and handling |
| --- | --- |
| `name` | Required first name, trimmed, maximum 150 characters |
| `lastName` | Required last name, trimmed, maximum 150 characters |
| `email` | Required, trimmed; syntax checked locally, DNS/uniqueness checked by the server |
| `areaCode` | Selected calling code with its leading `+` removed |
| `mobile` | Required numeric string; leading zeroes preserved; no invented country-specific length restriction |
| `dob` | Required calendar date formatted `yyyy-MM-dd` without UTC conversion |
| `password` | Required 8–100 characters with ASCII lowercase, uppercase and digit; never trimmed |
| `password_confirmation` | Required, must match password exactly; never trimmed |
| `nationality` | Optional repository payload, omitted when absent |
| `profileImage` | Optional streamed multipart file, omitted when absent |

The source Figma form's full-name field is replaced by explicit first/last-name
inputs. Date of birth and password confirmation are added using the existing
shared date picker, field styles, password visibility and English/Arabic
localisation. The mobile form submits the required fields; optional nationality
and photo are supported by the data/domain contract without adding optional
pickers to this screen. Existing client consent remains required and is not
sent as an undocumented API field. Request models avoid password-bearing
generated string representations; this integration adds no request-body logging.
Continue stays disabled until every required control is valid and consent is
accepted; it also stays disabled while submitting or during the rate-limit
cooldown. Its state updates as fields are completed, cleared or corrected.

## Response cases

| Case | Behaviour |
| --- | --- |
| 200 `{message: ..., data: null}` | Localised account-created message, finish autofill and return to the existing Login route without duplicating it; no OTP-sent message or session creation |
| 422 `errors` map | Preserve all field messages; attach the first message for each matching visible control; edits revalidate and clear that control's server error |
| Existing email/mobile | Same generic field mapping; no hard-coded assumptions about backend message wording |
| Weak password/mismatched confirmation | Local validation plus server field-error support |
| 400 transaction/upload/notification exception | Generic failure; raw exception/SQL/configuration text is not displayed |
| 429 | Display the backend message and a localised countdown; disable submission and guard direct Cubit calls for at least 60 seconds, respecting a longer numeric `Retry-After` |
| Timeout/offline/cancellation/server error | Existing shared failure mapping; no automatic retry of account creation |
| Unexpected/empty success envelope | Failure; never treat it as successful account creation |

The documentation repeats an email-duplicate 422 example under several other
scenario names. Those are illustrative copies, not authoritative mobile/password
error messages. Mapping follows the actual `errors` keys and values received.

The loading guard prevents duplicate taps; closed/stale requests retain the
shared lifecycle/session protections. Cooldown timers are cancelled on dispose.
Manual registration is separate from UAE PASS registration; pending provider
methods remain unavailable until their own contracts are integrated.

## Validation

Contract tests run the real Retrofit, multipart, repository and auth-interceptor
code through an in-process HTTP adapter. They cover exact camelCase wire names,
required/optional fields, image bytes, public credentials, success, field failures,
400/429, malformed success, existing-session preservation and form rules. Widget
tests cover inline errors, editing, cooldown disposal, duplicate prevention,
Login navigation and the existing responsive/theme/language matrices.

The native signup test installs an explicit in-memory registration fixture and
exercises the new fields/date picker and successful Login handoff. This keeps
automated tests from creating users or notifying Owners. These fixture checks
do not establish live backend acceptance. Final run results are recorded below.

### Results — 19 December 2026

- Code generation completed successfully after refreshing the Envied cache.
  The generated dev URL is `https://app111.mutant.ae/api/`; staging/prod remain
  placeholders and their source/generated consistency checks pass.
- `flutter analyze`: no issues.
- Complete unit/widget/behaviour suite: **3,068 passed**, zero failures.
- iPhone 16 Pro Max / iOS 18.6: **all four native authentication flows passed**,
  including signup's separate names, DOB picker, confirmation, fixture success
  and return to Login. The driver exited successfully.
- `git diff --check`: passed.
- The normal Firebase-enabled dev simulator build is restored after testing.
  No real registration, owner notification or live login/OTP exchange was
  performed. UAE PASS registration and login/OTP remain separate work.

Local logs and the compact native report are retained under
`tmp/registration-backend-2026-12-19/` (ignored by Git).
