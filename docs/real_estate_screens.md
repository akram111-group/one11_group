# Real Estate

## Source coverage

[Section 4 · Real Estate](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1106-3361) in the updated 111 Group design contains three screens.

| Frame | Screen |
|---|---|
| `1106:3362` | Country browser, search and advisor action |
| `1106:3482` | Filterable listings and property cards |
| `1106:3908` | Property details, gallery, location and fixed enquiry action |

Original source assets: 56 SVG icons and nine photos, all non-empty, unchanged and local. See [real_estate_assets.md](real_estate_assets.md) for every source variable, frame, slot and original root geometry. Native device chrome replaces Figma's drawn status bars and phone shells.

## Navigation and interaction

- Home's Real Estate card and Services > Real Estate open `/real-estate`.
- Tap the search field to choose from the app's full country directory. The sheet matches English and Arabic names, country codes, common abbreviations and city or community terms from available properties. Typing filters locally. Clearing shows all choices again.
- Selecting a row closes the picker and opens `/real-estate/countries/:countryId`. Back returns to the country cards. A country without inventory keeps its name and flag and hides the count and filters. Choose another country opens the picker again. Talk to an advisor opens the general property enquiry draft.
- A filter with no matches keeps the filters available. Show all properties restores the full list for the current country. If the entire catalogue is empty, the country search and advisor action remain available.
- Quick filters and the shared filter sheet use the same All / For sale / For rent / Apartment / Villa / House selection. Dismissing the sheet retains the selection. Counts reflect visible results.
- Property photos and card information open `/real-estate/properties/:propertyId`. Back preserves listing filters and position.
- The app omits the Figma favorite controls by request. No saved-property data is read, written or deleted.
- Swipe horizontally when the API supplies multiple images. Tap the detail image or photo counter to open the full-screen gallery. Pinch to zoom. Closing the gallery keeps the selected image on the detail screen. A single cover stays static.
- The design fixtures sometimes label a single supplied cover as a set of two or three photos. The viewer explains the missing images in those examples.
- Sharing uses the native share sheet with the selected property's title, price, location, reference and canonical URL when supplied. No guessed property URL is created.
- Open map searches for the supplied community or falls back to the country. Verify location data before treating a result as a precise property address.
- Ask about this property and the property desk open the existing Support screen with an editable property-specific draft. Opening this screen does not send a message or create an enquiry automatically.

## API boundary and reference data

The 111 Group Postman collection documents public country filtering with `GET /api/properties?country={code}&page={page}&per_page=50` and details with `GET /api/properties/{slug-or-id}`. The app first reads the unfiltered pages to group countries, then requests the selected country. Search, status and property type filters run locally. The list response supplies a single `photo` and omits the gallery total. The detail response supplies `photos`. The app removes duplicate URLs before counting photos. Cards can swipe if the list supplies an array in future.

The public `GET /api/countries` endpoint returned only Greece on development. The picker uses the existing `country_picker` directory, enriched with listing counts from the property catalogue. The main browse cards continue to reflect available inventory. A public request for `country=AE` returned an empty page.

At review time the development API returned six apartments for sale in Greece. The catalogue, country filter and all six detail requests succeeded. Only Riviera Suites Faliro supplied two images. The other five supplied one each. The app requests a gallery only when opening a property. Managed photos use `GET /api/open-file?file={path}` so the card and gallery can reuse a cached image.

The public sample omitted currency, residency eligibility and programme thresholds. Three community values were blank and three used a test label. The app marks missing currency, falls back to the country for empty locations and omits unconfirmed eligibility. Enquiries open editable Support drafts.

`PropertyCountriesBloc`, `PropertyListingBloc` and `PropertyDetailsBloc` handle their own requests, preserve content on refresh and ignore superseded responses.

## Styling

The supplied Real Estate frames show populated listings. The empty state uses an original illustration in `assets/icons/svg/real_estate/empty_listings.svg`. The content stays centered below the header and scrolls on small displays or with large text.

Poppins, shared Arabic font resolution, centrally scaled typography, responsive wMin/hMax spacing and typed theme colours follow the app foundation. Country thumbnails are 64 square; listing covers keep the source 322.053:201.633 ratio, and detail covers keep 366.86:275.378. Content caps at 480; the fixed enquiry action respects the bottom safe area. Facts, country cards and metrics adapt to narrow widths and large text. Photo counters retain left-to-right numeric order in Arabic. Smaller source controls keep at least 48-unit touch targets.

## Validation

`test/real_estate_screen_test.dart` covers five viewport sizes, both themes, English and Arabic and three text scales. Catalogue tests cover pagination, hidden prices, missing currency, gallery counts, country filtering, slug and numeric ID lookups. The country cache uses an environment-specific key. Gallery tests cover swiping in both directions for English and Arabic, opening at the selected photo and restoring the page on close.

`integration_test/real_estate_design_test.dart` uses design fixtures to exercise the three screens, gallery, filters and Support navigation on the simulator. Screenshots in `output/screenshots/real-estate-*.png` show Figma examples. Prices and eligibility messages in these examples are for layout verification only.
