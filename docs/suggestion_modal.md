# Share a suggestion

[Updated Figma frame 1106:990](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1106-990)

Home's Suggestion action and Account's Share a suggestion row open the same
public sheet for guests and signed-in users. Existing Home visuals and the
approved five-tab navigation remain as context behind the modal.

The modal uses BaseSheet's root navigator, 50% backdrop, 28-unit top radius,
safe area, scroll view and keyboard inset. Normalized geometry is 24-unit page
insets, 4×40 drag handle, 80-unit icon circle with 44-unit original idea SVG,
21-unit title, 14-unit supporting text, 56-unit fields, 12-unit form gaps,
75-unit two-line suggestion field and 56-unit yellow action. Close has a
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
Either<Failure, Unit>. The production repository uses the [public suggestion API](backend_suggestion.md).
The offline preview alone uses PendingSuggestionRepository.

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
| idea | 1106:1184 | 41.0734² | 44 |
| person | 1106:1193 | 18.6697² | 20 |
| email | 1106:1199 | 18.6697² | 20 |
| phone | 1106:1205 | 18.6697² | 20 |
| send | 1106:1216 | 16.8027² | 18 |
| close | 1106:1219 | 14.9358² | 16 |

## Verification

The iPhone 16 Pro test opens the sheet from Home, checks the public POST
with an in-memory HTTP adapter and verifies success. It also checks Arabic
number input and closing without sending. RTL layouts keep the contact icons
on the right while phone numbers and addresses retain left-to-right order.
The Mutant OPTIONS response permits POST. No new live suggestion was sent.
See output/screenshots/suggestion-ios-{en,ar-dark}.png.
