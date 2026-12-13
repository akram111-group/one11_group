# Share a suggestion

Source: [Figma 41:8841](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=41-8841).

Home's Suggestion action and Account's Share a suggestion row open the same
public sheet for guests and signed-in users. Existing Home visuals and the
approved five-tab navigation remain as context behind the modal.

The modal uses BaseSheet's root navigator, 50% backdrop, 28-unit top radius,
safe area, scroll view and keyboard inset. Normalized geometry is 24-unit page
insets, 4×40 drag handle, 80-unit icon circle with 44-unit original idea SVG,
21-unit title, 14-unit supporting text, 56-unit fields, 12-unit form gaps,
72-unit two-line suggestion field and 56-unit yellow action. Close has a
36-unit visual circle within a minimum 48-unit target. The total bottom inset
is at least the device safe area, aiming for 36 normalized units. Wide sheets
cap at the shared 600-unit width. English/Arabic, light/dark and enlarged text
use existing theme and responsive extensions.

## Form and API boundary

Required: first name, valid email and a nonempty suggestion. Mobile is optional;
when supplied, it accepts a leading plus and common spaces/brackets/hyphens with
7–15 digits. All values are trimmed before validation and submission; an empty
mobile becomes null. Contact details start blank rather than using sample data.
SuggestionRepository.send receives the immutable Suggestion entity and returns
Either<Failure, Unit>. PendingSuggestionRepository reports unavailable until the
API contract is supplied. No message is sent or stored locally as a replacement.

The sheet disables fields and blocks duplicate submits while sending. A failure
appears inline and preserves input. A successful repository response closes the
sheet and shows a localized acknowledgement. Close, back, backdrop and drag use
normal modal dismissal. Disposing the sheet prevents late responses from updating
UI or showing a success acknowledgement. Entry points guard repeated opening.
Test success and payload assertions use an explicit in-memory transport that
never sends a message externally.

## Original assets

Six unchanged, non-empty SVGs are in assets/icons/svg/suggestion. FlutterGen
references them; BaseSvgIcon retains their root geometry. No temporary asset
URLs are used at runtime.

| Asset | Figma layer | Original bounds | Normalized slot |
| --- | --- | --- | --- |
| idea | 41:8798 | 41.0734² | 44 |
| person | 41:8812 | 18.6697² | 20 |
| email | 41:8817 | 18.6697² | 20 |
| phone | 41:8822 | 18.6697² | 20 |
| send | 41:8832 | 16.8027² | 18 |
| close | 41:8794 | 14.9358² | 16 |

## Verification

The full host suite passes 698 tests, including 66 suggestion checks. Modal
layouts cover five viewport sizes (280×653, 320×568, 393×852, 568×320 and
768×1024), English/Arabic, light/dark and 1×/2×/3× text. Behavior checks cover
required fields, invalid contacts, trimmed submission, optional mobile, inline
failure/retry, duplicate submits, dismissal with a pending response, guest Account
entry and keyboard clearance. Analyzer is clean.

Native iPhone 16 Pro / iOS 18.6 checks pass for opening from Home, original asset
rendering, form entry, isolated submission, success acknowledgement, Arabic/dark
rendering and close. Captures: output/screenshots/suggestion-ios-{en,ar-dark}.png.
The Android dev debug APK builds. Android device visuals and the production send
endpoint remain unverified.

To review without sending messages, run integration_test/suggestion_preview.dart;
this target keeps PendingSuggestionRepository so Send reports the missing API.
