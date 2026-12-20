# Join the community

Source: [Figma 69:30807](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=69-30807).

Home's community invitation and Account's Join the community action open this
modal. Members must sign in first; guests are directed to the existing sign-in
screen without loading profile data. Opening twice is guarded. Closing or Later
dismisses without a membership update. Signing out closes the private modal.

The implementation composes BaseSheet, AccountAvatar, ProfilePhotoPicker,
ProfilePhotoUpload, BaseReactiveTextField and the shared button widgets. It uses
24-unit horizontal/top insets, a 48-unit members circle with 26-unit icon,
a 36-unit close circle inside a minimum 48-unit target, 20-unit heading,
13.5-unit description, a 48-unit avatar, 56-unit selectors and occupation field,
8-unit field gaps and a 20-unit gap before the actions. The bottom inset aims
for 32 units while preserving the device safe area. The source has no drag
handle. Sheets scroll with the keyboard and on short viewports; profile content
and actions stack on narrow screens or enlarged text. Arabic and dark mode use
the current application fonts and palette. The existing approved Home/nav layout
remains the modal's background.

## Backend boundary

CommunityRepository.getSetup returns CommunitySetup: the member's name, private
mobile display, optional avatar, optional selected nationality/community IDs,
occupation and server-supplied choice lists. Labels may include Arabic names.
There are no hardcoded production member identities, country lists or locations.
Unknown nationality defaults stay unselected. Community lookup selects the valid
active community or first returned option. Nationality and community are required; occupation is optional and trimmed. Communities are fetched for the selected country name through the supplied API.

CommunityRepository.join accepts CommunityMembershipInput (nationality ID,
community ID and optional occupation) plus an optional ProfilePhotoUpload. Phone,
email and the displayed name are not copied into the membership input. A new
photo is previewed locally and submitted only with Join; cancellation preserves
the existing preview. The shared picker validates JPG/PNG up to 5 MB.

CommunityRepositoryImpl now connects profile, nationalities, matching communities
and multipart join. See [backend_community.md](backend_community.md) for the current
Figma-based scope, payload rules, privacy mismatch and validation evidence.
Join only reports success after a successful repository response. Loading has
retry UI, failed joins preserve edits and show an inline message, duplicate
requests are blocked and late responses after dismissal do not update UI.
Success closes the sheet and shows a localized acknowledgement. Profile data
and membership/catalog persistence remain the backend's responsibility. No
community directory or chat screen is invented by this modal implementation.

## Original assets

Eight unchanged, non-empty SVGs are local in assets/icons/svg/community. FlutterGen
references and BaseSvgIcon preserve root bounds. The avatar is dynamic; the exact
Figma sample avatar (822b5d388c11003a) reuses the existing Account image in explicit
test fixtures only. No temporary Figma URL appears at runtime.

| Asset | Figma layer | Original bounds | Slot |
| --- | --- | --- | --- |
| members | 69:30741 | 24.2706² | 26 |
| close | 69:30745 | 14.9358² | 16 |
| nationality | 69:30767 | 18.6697² | 20 |
| nationality_chevron | 69:30775 | 14.9358² | 16 |
| community | 69:30778 | 18.6697² | 20 |
| community_chevron | 69:30785 | 14.9358² | 16 |
| occupation | 69:30788 | 18.6697² | 20 |
| join | 69:30798 | 16.8027² | 18 |

## Verification

The regression suite passes 767 tests. The community suite has 69 checks,
including 60 layouts across five viewports, English/Arabic, light/dark and
1×/2×/3× text. Behaviors include guest privacy, Account entry, selectors, required
selections, optional occupation, failed load/retry, failed join/retry, dismissal,
duplicate submits, late responses, sign-out, photo handling and keyboard clearance.

Native iPhone 16 Pro / iOS 18.6 checks pass for profile rendering, location
selection, editing, isolated joining, Arabic/dark and close. Captures:
output/screenshots/community-ios-{en,ar-dark}.png. The Android dev debug APK
builds. Android device rendering and production API joining remain unverified.

The explicit preview target integration_test/community_preview.dart uses a sample
profile and an in-memory repository. It does not create a real membership.
