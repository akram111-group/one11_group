# Suggestion submission

Production `SuggestionRepositoryImpl` uses generated `POST submit-suggestion`, a public endpoint with `Accept: application/json` and no bearer attachment. Existing Home and Account dialogs share this repository.

From Account, the sheet starts with the first name, email and mobile from the
loaded profile. From Home, it reads the authenticated profile once and fills
only untouched fields. Contact display works independently of the country
picker in Personal Details. A missing calling code leaves the national number
intact. A failed read offers a retry without clearing the user's edits.
The message stays blank. Edits apply only to this submission. Guests start
with an empty form and make no profile request.
The app clears the form on sign-out and sends nothing until the user taps Send.

The form maps first name to `name`, email to `email`, message to `body`, and optional mobile to normalized numeric `mobile`. Values are trimmed; mobile formatting characters are removed. Empty optional mobile is omitted. Name is required and limited to 255 characters; email and body are required and mobile is validated before sending.

Only the documented HTTP 201 envelope with a positive submission ID confirms success. HTTP 422 validation keys map back to the form controls, retain entered values and permit correction. Busy submission prevents duplicates and disables controls; failures do not close the sheet or silently retry. Success closes the sheet and shows the existing localized confirmation.

Repository tests and EN/AR HTTP-driven UI tests cover validation failure followed by corrected success. The automated regression suite uses isolated HTTP responses. `PendingSuggestionRepository` remains only an explicit offline fixture.

## Development backend check on 24 December 2026

The empty form returned HTTP 422 with field errors for `name`, `email` and
`body`. On the signed-in iPhone 16 Pro simulator, Home sent the approved
test using the production repository. The outgoing request omitted mobile,
authorization and cookies. The server returned HTTP 422. A separate incomplete
validation request confirmed that the backend rejected the example.com QA
address even though it passed the local email format check.

With explicit approval, a follow-up using the signed-in profile email and no
mobile number returned HTTP 201 and a positive submission ID. The simulator
showed the localized success message. The app sent one POST during this run,
without authorization or cookies. No additional live submission was made to
check dismissal. The first test asserted that the sheet was gone on the same
frame as the success message and found it still mounted.

A simulator replay using a delayed local HTTP 201 response reproduced the
overlap. After the dismissal animation settled, the sheet was gone, the
success message remained visible and the signed-in session was unchanged.
The replay intercepted all writes locally. No app change was needed.
