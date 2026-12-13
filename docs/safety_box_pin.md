# Safety Box PIN editor

Source: [Figma 61:26749](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=61-26749).

The Account Safety Box PIN row opens a protected full-screen editor. It shares
AccountEditorScaffold with Personal details: normalized 24-unit content margins,
26-unit title, 14.5-unit description, 40-unit back circle and 56-unit pill action.
The native safe area replaces the Figma phone frame/status icons. Wide forms cap
at 480 logical units; short screens and keyboards scroll. English, Arabic,
light/dark and enlarged text use the existing responsive/theme structure.

Each PIN group is one native secure numeric TextField beneath four decorative
cells. Cells are equal width, have a 12-unit gap, 56-unit minimum height, 14-unit
radius and a 1.5-unit border. Focus adds the source gold border and 4-unit halo to
the current cell. Four new-PIN digits advance to confirmation. PINs read left to
right in both languages; labels and surrounding content follow the app direction.
Paste filters non-digits and limits to four. Backspace uses native editing.
Both PINs must contain four matching digits before saving. The weak-code advice
is displayed as designed; no unprovided backend policy is invented.

## API boundary

AccountRepository.saveSafetyBoxPin accepts transient SafetyBoxPin and returns a
server-reported SafetyBoxPinStatus or Failure. Production remains unavailable
until the API contract is supplied. No PIN is written to preferences, secure
storage, logs or analytics. SafetyBoxPin redacts diagnostics. Confirmation is
used only in the screen and is not sent to the repository. Controllers are
cleared after success/sign-out and disposed on exit. Failed saves retain input;
double saves and late responses to disposed screens are guarded. Account reloads
after a successful save. Saving a PIN does not unlock the Safety Box or grant
access to its documents. Existing PIN verification/rotation requirements must
follow the future server contract.

## Assets

The only static UI SVG is back layer 61:26708. Its Figma asset hash
6053f131f562d299 is identical to the existing Personal details back asset, reused
unchanged from assets/icons/svg/account_details/back.svg. Its intrinsic size is
18.6697 square, rendered through BaseSvgIcon in the normalized 20-unit slot.
Masked dots are native form text, not substituted image assets.

## Verification

The regression suite passes 629 tests. The final PIN-specific suite passes 69
checks including 60 layout combinations (280×653, 320×568, 393×852, 568×320,
768×1024; English/Arabic; light/dark; 1×/2×/3× text). Behavior coverage includes
numeric paste, focus progression, mismatches, save failure/retry, duplicate saves,
late responses, guest protection, sign-out, keyboard clearance and a server state
that does not confirm PIN setup. Analyzer is clean.

Native iPhone 16 Pro / iOS 18.6 checks pass for Account navigation, masked entry,
confirmation validation, saving with an isolated repository, Account state refresh
and Arabic/dark rendering. Captures are output/screenshots/safety-box-pin-ios-en.png
and safety-box-pin-ios-ar-dark.png. Android dev debug APK builds successfully;
Android device visuals and production API saving remain unverified.
