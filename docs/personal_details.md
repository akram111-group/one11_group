# Personal details

Source: [Figma 61:26353](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=61-26353).

Account's profile card, Personal details and Email and mobile actions open this
protected route. It uses the existing responsive extensions, typography tokens,
reactive form controls and year-first birthday picker. Native safe areas replace
Figma's phone chrome. Content scrolls on short screens and with the keyboard;
names and phone controls stack for narrow screens or enlarged text. Wide layouts
cap the form at 480 logical units. English/Arabic and light/dark are supported.

First name, last name, email, birthday and national number are validated. Names
and email are trimmed; spaces are removed from phone numbers before saving.
Gallery selection accepts JPG/PNG up to 5 MB, supports cancellation and preserves
the selected preview until a successful save. Double saves are blocked. Failed
loads support retry; failed saves preserve edits. Successful saves return the
saved entity to Account and refresh its overview. Signing out removes private UI.

## Backend boundary

AccountRepository.getPersonalDetails and savePersonalDetails are ready for the
API contract. PersonalDetails contains names, birthday, email, DialingCountry,
national number and an optional avatar URI. ProfilePhotoUpload holds the optional
new image's filename and bytes in memory. PendingAccountRepository returns the
shared unavailable failure until endpoints are supplied; it never reports a fake
save or supplies sample identity. Example data and in-memory saves exist only in
explicit test fixtures. API integration must implement the actual phone/date
serialization and multipart upload contract when provided.

## Original assets

All seven SVGs are downloaded unchanged under assets/icons/svg/account_details.
BaseSvgIcon uses their original intrinsic bounds and the design's normalized
slots. The shared avatar supports a dynamic URI; the Figma sample is test-only.

| Asset | Figma layer | Slot |
| --- | --- | --- |
| back | 61:26373 | 20 |
| camera | 61:26388 | 15 |
| person | 61:26402 | 20 |
| calendar | 61:26412 | 20 |
| email | 61:26420 | 20 |
| chevron | 61:26431 | 14 |
| phone | 61:26434 | 20 |

The country indicator uses the existing DialingCountry flag and calling code.
Host tests do not render color emoji; native previews verify the flag.

## Verification

The full host suite passes 563 tests, including 67 Personal details checks and
two upload format/size boundary tests. Layout coverage includes 280×653,
320×568, 393×852, 568×320 and 768×1024, both languages, both themes and
1×/2×/3× text. Behavior checks cover birthday year mode, invalid inputs,
load retry, save failure preservation, normalized values, duplicate saves,
a late result after Back, protected access and photo cancellation/validation.
Analyzer is clean. The Android dev debug APK builds successfully.

Native iPhone 16 Pro / iOS 18.6 checks pass for Account navigation, birthday
selection, editing, save result/Account refresh and Arabic/dark rendering.
The country selector's flag, code and chevron were visually checked on iOS.
Native captures: output/screenshots/personal-details-ios-{en,ar-dark}.png.
Android device rendering and production API saves remain unverified.
