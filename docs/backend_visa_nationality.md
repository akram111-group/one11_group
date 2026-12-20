# Default passport nationality

Source: supplied `02.02 - Visa & Passport Information [Client Portal]` Save My
Visa Nationality requests. This collection contains a nationality preference
endpoint, not passport-file upload, passport-number/date editing or visa rules.

## Integration

- Signed-in Visa selector loads `visa_nationality` from authenticated
  `GET /api/profile` (the empty profile success message is valid).
- Choosing another passport sends JSON `POST /api/profile/nationality` with
  exactly `{nationality: "AE"}` or the selected two-letter country code.
  Lowercase inputs normalize to uppercase. Bearer authentication and Accept
  headers use the existing protected Retrofit/interceptor flow.
- The server's `data.visa_nationality` is authoritative. No profile country-name
  nationality, community membership, destination or residency data is modified.
- Save progress disables selectors and Check. The previous passport remains
  until success; failures show a localized/shared error and allow retry.
- Guest choices are local and issue no profile/nationality requests. Destination
  and residency selections remain local for all users.
- Saved null/unknown codes do not silently default a signed-in user to UAE.
  Unsupported codes leave the passport unselected until a supported choice is
  made. The existing bundled country catalogue is still separate backend work.
- Missing or country-name inputs fail locally. The client accepts two ASCII
  letters; it does not pretend the backend validates a full ISO country list.
- HTTP 401 uses existing matching-session cleanup. Session revision checks
  reject stale responses and disposed screens receive no late success.
- No additional token/profile preference is persisted locally. A newly opened
  Visa screen re-fetches the backend default. Same-screen refresh preserves valid
  working selections; there is no global cached authUser/permissions object.

Uses ProfileRemoteDataSource → VisaNationalityRepository → VisaSelectionCubit →
existing Visa selectors and English/Arabic feedback. Existing guest design
defaults remain intact. Visa eligibility/rules and country-catalogue APIs remain
separate integrations; this endpoint does not make those rules live data.

## Checks

Local HTTP adapters and injected widget tests cover saved defaults, lowercase
normalization, exact protected JSON requests, guest behavior, missing/unknown
codes, invalid country-name input, canonical responses, 422/server failures and
retry, duplicate-save blocking, fresh-screen persistence and session replacement.
Native iOS fixtures exercise saved passport loading and a real generated save
request between profile loading and the existing Save Box/logout flow.
No real profile nationality changes are performed by automated tests.

Results: **3,247 unit/widget tests passed**, static analysis is clean, and the
native iOS flow passed. Picker automation was corrected to search for countries
outside the initially rendered list. The normal Firebase-enabled iOS simulator
build passed. Evidence is retained locally in
`tmp/visa-nationality-backend-2026-12-20/` (ignored by Git). Live acceptance remains
pending with a real signed-in account; no real preferences were changed.
