# Home backend integration

The latest [backend reference](api_reference/HOME_INTEGRATION_REFERENCE.md) supersedes earlier collection assumptions about bearer support and static Home photos. Base URL: `https://app111.mutant.ae/api/`.

## Services and presentation

- `GET services?quick_access=1&limit=4` supplies cards in server order. Refresh adds `fresh=1`.
- `GET services?search=<query>&limit=10&page=<page>` supplies debounced (350 ms), paginated search. Clearing restores already-loaded cards; load-more deduplicates IDs and stale requests cannot replace newer queries.
- Both endpoints allow guests. The existing auth interceptor attaches an unlocked signed-in bearer token when available, allowing backend assignment rules. Locked biometric tokens are not attached. No cookie manager or new login mechanism is added.
- API names use English/Arabic with English fallback. Backend `mobile_image` takes precedence over `image`; relative file paths resolve through `open-file`. Missing/failed images have neutral placeholders.
- Per the user's latest choice, all cards use backend images in a separate contained illustration area above readable text. Known services no longer replace API images with bundled photos. Card heights accommodate large text, Arabic and landscape.
- The hero, shortcut icons/labels, headings, action labels and non-numeric subtitles stay localized app content. Hero Sign in is visible only to guests.
- The hero shows the original Figma values of 12 programmes, 40+ countries and 15 years of experience in both languages. These are temporary static values pending backend confirmation. Separate numerical service subtitles remain hidden.
- Quick Access and search use the [shared Services destinations](services_screen.md#interaction-and-data). Real Estate appears once even when both identifiers appear across search pages. Server route strings are never executed.
- Home reloads service data and resets community/search state when sign-in state changes. Repositories reject results from an earlier auth revision. Errors never substitute design fixture content.

## Access and community

Calendar allows Owner, Manager, Admin, Client and Accounts. Support additionally allows CorporateOwner/Manager/Admin/Accounts and PartnerOwner/Manager/Admin/Accounts. Fresh profile roles determine access; missing roles deny access. Route guards protect direct navigation, and Calendar shortcut/bottom-tab activation explicitly checks access because mounted tab switches bypass route guards. Guests are sent to sign-in; access is checked again afterward.

Authenticated `GET user-community/browse` supplies joined/active IDs and eligible communities. Guests never call it. The banner invites guests to sign in, shows Join community without membership, and Open community with membership. Join uses the existing backend form. Open launches the new community browser showing eligible communities, member counts and joined/active badges, with refresh and Join actions. Membership reloads after joining or returning. Private browser content clears on logout. No nearby discovery, member directory or social feed is invented.

News and Suggestion use separate production repositories: see [backend_news.md](backend_news.md) and [backend_suggestion.md](backend_suggestion.md).

## Remaining scope

Calendar and List now share authenticated `GET calendar` results. Selecting a linked event opens the [appointment details sheet](appointments_screens.md) using `GET appointment-details`. Book and Request a new time use the [client request flow](appointments_screens.md#client-booking-and-rescheduling). [Service details](services_screen.md) now cover Document Attestation and Visa Application from Home, search and Services. Keep 12 programmes, 40+ countries and 15 years hardcoded for now.

## Verification

Production clients/repositories run against isolated HTTP adapters in repository, widget and native tests. Fixtures never write live accounts or suggestions. The opt-in anonymous read-only check exercises Home quick access/search plus News listing/categories/first detail against the development backend:

```sh
flutter test test/home_live_backend_test.dart --dart-define=RUN_HOME_LIVE_READS=true
```

This passed after the latest contract changes. Final validation:

- Full offline suite: **3,554 passed**, one opt-in live check skipped.
- Opt-in public development Home/News client check: **passed**.
- Native iPhone 16 Pro Max / iOS 18.6: English/light and Arabic/dark community, News detail and Suggestion validation/corrected-success scenarios **passed** using isolated HTTP adapters.
- Calendar bottom-tab guest sign-in continuation and allowed-role resume: **passed**.
- `flutter analyze`: **no issues found**; `git diff --check`: **clean**.
- Normal development app restored to Home on the simulator; live Home illustrations and News listing visually reviewed.

Design repositories remain explicit fixtures only. See [Suggestion verification](backend_suggestion.md) for the separate live check.

## Signed-in development check

With an authorized Client signed in on the dev simulator, run the opt-in test
on that device. It uses the app's existing session and reports counts only.

```sh
flutter test integration_test/home_signed_in_live_test.dart --flavor dev --dart-define=RUN_SIGNED_HOME_READS=true -d <simulator-id>
```

The test compares guest and authenticated Quick Access with fresh responses
both with and without the four-card limit. It checks Community browse and
setup, reads Calendar and requests details only for an existing linked event. An identical four-card result does not establish assignment visibility.
A calendar with no linked event leaves appointment detail unverified. This
check makes no bookings, membership changes or ticket submissions.

### Live results on 24 December 2026

The signed-in dev test passed on iPhone 16 Pro running iOS 18.6. The session
was authorized for Calendar. Both Calendar views loaded and the API returned
zero events. No linked appointment was available for a detail check.

Quick Access returned the same four service IDs for guests and this session,
including with the limit omitted. The fixture test verifies that assigned cards
appear on login and disappear on logout. A known assignment is still needed to
verify a positive result on the live server.

Before joining, Community browse returned zero available or joined communities and no active ID.
The banner showed Join the community. Setup loaded 239 nationality options and
zero initial community choices. The subsequent [live membership check](backend_community.md)
confirmed that Home changed to Open community after joining Canada and that
the community browser kept Canada active after refresh.
