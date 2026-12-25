# Community membership integration

## Figma-based scope decision

The user delegated scope to the mobile Figma design. The Screens page metadata
and [Join the community modal, 69:30807](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=69-30807)
show a client membership form with nationality, community, occupation and photo.
No community directory, announcements feed or staff/admin management screens
were found. This integration implements that modal and its required client APIs.
It does not add the management portal, member directory, notification/read/like
screens or a new navigation destination without a mobile design.

## Endpoints and payloads

- Authenticated `GET profile`: display the caller's name, private mobile, photo,
  existing country-name nationality, active community and job title.
- `GET user-community/nationalities`: use each option's `value` country NAME,
  with the server label for display. Do not send demonyms or visa ISO codes.
- `GET user-community/communities?nationality=<country name>`: load whenever the
  nationality changes, clear stale community choices and preselect the first
  available option. Existing valid profile selections are retained initially.
- `POST user-community/join`: multipart `nationality`, optional numeric
  `social_community_id`, `job_title` and an optional real `profileImage` upload.
  The `__default__` lookup placeholder is represented by omitting
  `social_community_id`; it is never sent as a value to Join.
- Country and community must come from the loaded options. The designed mobile
  form requires nationality even though the API can infer it for some VIP users.
- Existing job title is prefilled because omitting it clears it on the backend.
  Edited occupation is trimmed and limited to 150 characters. An intentionally
  blank field sends an empty job_title; photo omission preserves the old image.
- No name, mobile, email, user ID, role or unrelated profile fields are submitted.

## State and feedback

Profile and nationality options load independently in parallel. Community
lookups follow the selected nationality. Changing nationality preserves typed
occupation and the local photo preview; choosing the same nationality preserves
the current community unless retrying a failure. Pending requests block duplicate
actions. Failed lookups clear incompatible choices and allow retry. HTTP 422
field errors attach to the matching controls; message-only errors remain visible.

A successful join requires a valid user/membership response, then re-fetches
profile. The modal closes with localized acknowledgement. When launched from
Account, Account re-fetches its profile too, reflecting a changed photo.
Closing/Later does not join; private data stays behind the existing auth gate.
Revision checks reject results after a different login and avoid re-fetching a
new user's profile for an older join. No raw user model, PIN/OTP/reset/chat token
or membership/profile cache is persisted. Each modal gets its own repository.

Memberships accumulate on the backend. This flow changes the active community.
There is no Leave action. The [Home integration](backend_home.md) adds a
community browser with membership status and counts. It offers no directory
of individual members.

## Backend alignment and acceptance limits

Figma promises that only name, photo and occupation are shown publicly, but the
documented member-list API also returns email and mobile. That backend response
needs privacy filtering before the wider community experience can meet the
design promise. The mobile join flow does not call or display that directory.
Join/profile responses also expose sensitive fields in the supplied documentation;
the client selects only needed fields and does not retain the raw user model.

No live join, profile/photo write or external service was exercised by automated
checks. If Join succeeds but the required profile re-fetch fails, the UI reports
a failure and preserves edits; reopening loads the canonical backend state.
Relative avatar paths resolve using the existing API-base convention and need
live response/storage validation, just like the profile integration.

## Checks

Socket-free contract tests cover country-name IDs, dependent choices, default
community omission, exact multipart payloads, photo upload, errors, refresh,
missing profile nationality and stale-session rejection. Existing Figma modal
tests plus new edit-preservation tests cover English/Arabic, themes, responsive
layouts and the input/selection workflow. The native iOS test exercises the real
generated lookup/join requests with local fixtures, then profile refresh and
the other authenticated flows. It never changes a real membership.

Results: **3,260 unit/widget tests passed**, static analysis reported no issues,
and the native iOS join/profile-refresh flow passed. The normal Firebase-enabled
simulator build passed. Logs are retained in
`tmp/community-backend-2026-12-20/` (ignored by Git).

## Live membership verification on 24 December 2026

On the signed-in iPhone 16 Pro dev build, the tester selected Canada for both
nationality and community, leaving the occupation and photo unchanged. One Join
submission succeeded. Home changed to Open community. The browser displayed
Canada as active on initial load and after Refresh communities. The account
remains a member. The mobile browser did not request a member directory.
