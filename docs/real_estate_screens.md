# Real Estate

## Source coverage

Figma file `6P42Tv6IjXyov7F36NPMnS`:

| Supplied node | Screen/content |
|---|---|
| `60:23404` | Country browser, search, five country cards and adviser action |
| `60:24012` | Greece listing with filter controls and property cards |
| `60:24453` | Status bar inside the extended listing; enclosing `60:24449` supplies all four cards |
| `61:25583` | Property detail: cover, price, features, residency note and fixed enquiry action |
| `61:25821` | Extended detail: full description, facts, location panel, property desk and disclaimer |

Original source assets: 56 SVG icons and nine photos, all non-empty, unchanged and local. See [real_estate_assets.md](real_estate_assets.md) for every source variable, frame, slot and original root geometry. Native device chrome replaces Figma's drawn status bars and phone shells.

## Navigation and interaction

- Home's Real Estate card and Services > Real Estate open `/real-estate`.
- Country search matches English/Arabic country names and configured city search terms. Clearing restores all choices; keyboard dismissal retains the query.
- Country selection opens `/real-estate/countries/:countryId`. Back retains the browser's search and position.
- Quick filters and the shared filter sheet use the same All / For sale / For rent / Apartment / Villa / House selection. Dismissing the sheet retains the selection. Counts reflect visible results.
- Property photos and card information open `/real-estate/properties/:propertyId`. Back preserves listing filters and position.
- Saved properties persist on the device through a separate bookmarks repository; the listing reloads bookmark state after returning from details. Failed saves retain confirmed state.
- The detail cover supports a dynamic image list. The gallery displays only available images and supports zoom. Figma labels the examples as having two or three photos but supplies one cover per property; the source count remains on the card/hero, and the viewer explicitly explains the missing additional photos. No unrelated photo is reused as another view of the same property.
- Sharing uses the native share sheet with the selected property's title, price, location, reference and canonical URL when supplied. No guessed property URL is created.
- Open map launches a location search for the public neighbourhood/city, not an invented exact address.
- Ask about this property and the property desk open the existing Support screen with an editable property-specific draft. Opening this screen does not send a message or create an enquiry automatically.

## API boundary and reference data

`RealEstateRepository` separates country, catalogue and property-detail requests. Its injectable design implementation contains only the five country summaries and four Greek property examples in Figma. Full editorial details/reference are supplied only for Curve Park 6; the other properties do not borrow its description or facts. Other countries currently have no supplied property listings and show an empty state. Unknown country/property IDs return not-found failures.

The source country's example count can differ from the four sample listing records. Prices, programme names and eligibility badges reproduce the design reference; they are not live listings or verified current programme rules. Replace the design binding with API-backed inventory and approved content when contracts are supplied. No property purchase, booking, immigration assessment or backend mutation is implemented.

`PropertyBookmarksRepository` is currently local device storage, separate from any future authenticated account synchronisation. Neither catalogue requests nor local bookmarks require test credentials. Loading, error/retry, retained-content refresh, empty/no-results and late-response disposal use shared RequestCubit/state components.

## Styling

Poppins, shared Arabic font resolution, centrally scaled typography, responsive wMin/hMax spacing and typed theme colours follow the app foundation. Country thumbnails are 64 square; listing covers keep the source 322.053:201.633 ratio, and detail covers keep 366.86:275.378. Content caps at 480; the fixed enquiry action respects the bottom safe area. Facts, country cards and metrics adapt to narrow widths and large text. Photo counters retain left-to-right numeric order in Arabic. Smaller source controls keep at least 48-unit touch targets.

## Validation

308 focused widget checks pass: 300 combinations across five sizes (280×653, 320×568, 393×852, 568×320, 768×1024), English/Arabic, light/dark, text scale 1/2/3 and browser/list/detail/gallery/filter sheet; eight interaction/data tests cover navigation, search, filtering, bookmarks, source isolation, gallery availability, failures and late responses. Checks include final detail content clearing the fixed action.

Static analysis is clean. Android dev debug APK builds. Native iPhone integration passes country selection, all property cards, filtering, gallery, detail scrolling and Support handoff in English/light and Arabic/dark. Native captures are under `output/screenshots/real-estate-*.png`; `integration_test/real_estate_preview.dart` opens the public preview.

The full regression run has 2,566 passes and six existing failures in Services/Appointments List at 568×320 with 3× text. These are the previously recorded whole-card-clearance assertions for the enlarged shared navigation; this Real Estate change does not alter those layouts. No Real Estate check fails. Physical Android/device-handler execution and live backend inventory remain unverified.

Update, 15 December: those six layout failures were resolved in the subsequent [full app audit](app_design_audit.md). Real Estate passed its native flow on the physical Samsung. Live backend inventory remains pending.
