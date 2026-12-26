# Services catalogue

Source: [Figma 48:11043](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=48-11043).
Also verified against the full catalogue in [Figma 48:11258](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=48-11258) and the supplied screenshot. Both frames use the same 25 illustration exports and normalized card geometry.
Native status bars and safe areas replace the drawn device chrome; 48:11261 is only that status-bar layer.

The Services tab displays the backend catalogue. The original 25-card Figma
catalogue is retained for design tests. Home's View Services opens the same tab. The
existing five-tab balanced navigation is retained, including the Services label
and active state, following the user's earlier instruction. The separate floating
Services button and older four-tab bar in this source are intentionally superseded.

The page uses 20-unit margins, a 30-unit bold title, a 56-unit search field and
horizontally scrolling category chips. Normal-size cards follow the source:
two featured cards, then four compact columns; gaps are 10, section gaps 28,
card radius 16, featured height 108 and compact height 104. Labels are 14/10
semibold with 1.25 line height. Remote illustrations fit inside the original slots.

Narrow screens and large text reduce the number of columns. Text is measured
with the current locale/font/text scale, and each row grows to its tallest label.
Long API titles remain fully readable with clearance from artwork. In short
landscape viewports with large text, cards use a horizontal image/label layout
to keep targets reachable above the navigation. Images retain source slot aspect
ratios. Content is capped at 480 units and the scroll reserves the actual bottom
navigation height, including safe areas. Services has its own scroll controller,
so Home and Services do not change each other's position. Both themes and Arabic
RTL are supported without mirroring illustration artwork.

## Interaction and data

The production repository requests `GET /api/services` and `GET /api/services/category`
in parallel. It omits limit and page to request the complete grouped catalogue.
No popular or quick-access query flag is sent. The backend's `is_popular` flag
selects larger cards. Each group preserves server order within its two card sizes.
Images prefer `mobile_image`, then `image`. Missing images use a neutral icon.
Arabic service and filter names fall back to English when empty.

The local All filter appears only alongside available categories. Initial
failures show a centered message and retry action below search. The empty
state offers a reset only when a search or category is active.
Category chips follow API order and use the supplied IDs.
The virtual `information` category covers `country-dictionary` and
`visa-information` even with null category IDs. Other unmatched rows appear in
a localized Other services section without adding a synthetic filter.

Search waits 350 ms after typing. It sends trimmed `search` and optional
`category` together and keeps backend matches for programme countries.
The category list is reused while filtering. Clear search preserves the selected
filter. Clear filters resets both. Pull to refresh reloads both endpoints and sends
`fresh=1` to the service list. Refresh errors retain previous content, and an
initial failure offers Retry. Loading and artwork use shared shimmer and pulse
widgets. Changing sessions resets the catalogue and discards late responses.

Home search, Quick Access and Services share [service navigation](../lib/features/services/presentation/service_navigation.dart). Citizenship by Investment, Real Estate and Visa Information open their dedicated screens. When the backend returns both `real-estate` and `real-state-2`, the original wins across catalogue categories and Home search pages. The second identifier alone still opens the property browser. Names are never used to merge services. The backend records remain unchanged.

Country Dictionary uses `GET /api/active-country-dictionaries`. Both English and Arabic names are searchable. A country opens its acquisition, loss and reference text, with English fallback where needed. The generic detail URL for this service returned HTTP 500 during development checks.

Other service cards open a shared page using `GET /api/services/{slug}` without credentials. It renders plain text, including the introduction, overview and steps when present. A failed request offers retry. Arabic uses the catalogue title where available and body direction follows the server content. Server route strings are ignored. Contact an adviser opens an editable Support draft subject to sign-in and role checks.

Only Document Attestation and Visa Application start [individual and family applications](applications_screens.md). Visa also opens the requirements checker. Additional service forms remain separate work.

## Original image mapping

All PNGs are unmodified Figma exports, 112×104, in assets/icons/png/services.
The first two use 78×72 cover slots at top 4/end 7.5 inside featured cards.
Others use 58×54 cover slots centered at top 2 inside compact cards. Image sizes
use responsive finite bounds, with the source's cover fit and unchanged bytes.

Dark-mode refinement, 15 December: the original images now sit on rounded
`#F3F4F6` image surfaces with high-quality filtering. This blends the rough pale
edges present in Figma's own dark variant without recolouring or replacing the
artwork. Image slot sizes and typography are retained.

Featured rows now reserve the complete artwork height, an explicit gap and the
measured title height in both themes. This prevents the new opaque image surface
from covering the Citizenship label; sizes and font metrics remain shared.

| Service | Figma image node | PNG |
| --- | --- | --- |
| Citizenship by Investment | 48:11090 | citizenship.png |
| Visa Application | 48:11095 | visa_application.png |
| Residency by Invest. | 48:11100 | residency_investment.png |
| Immigration | 48:11105 | immigration.png |
| Visa Information | 48:11109 | visa_information.png |
| Passport Renewal | 48:11113 | passport_renewal.png |
| Newborn Citizenship | 48:11117 | newborn_citizenship.png |
| Post Citizenship | 48:11121 | post_citizenship.png |
| St Kitts Biometrics | 48:11125 | st_kitts_biometrics.png |
| Document Attestation | 48:11135 | attestation.png |
| Translation | 48:11139 | translation.png |
| Country Dictionary | 48:11143 | country_dictionary.png |
| Real Estate | 48:11152 | real_estate.png |
| Private Wealth | 48:11156 | private_wealth.png |
| Corporate / M&A | 48:11165 | corporate.png |
| Employment Law | 48:11169 | employment.png |
| Intellectual Property | 48:11173 | intellectual_property.png |
| Tax & Revenue | 48:11177 | tax.png |
| Dispute Resolution | 48:11181 | dispute_resolution.png |
| Arbitration | 48:11185 | arbitration.png |
| Competition Law | 48:11189 | competition.png |
| Data Protection | 48:11193 | data_protection.png |
| Regulatory | 48:11197 | regulatory.png |
| Shipping & Maritime | 48:11201 | shipping_maritime.png |
| Tech, Media & Telco | 48:11205 | technology_media.png |

Search 48:11066 uses the unchanged assets/icons/svg/services/search.svg,
18.6697² → 20, through BaseSvgIcon. Navigation uses the existing original Home
navigation icons and balanced layout required by the user.

## Verification

69 Services checks cover all original cards, five viewport sizes (280×653,
320×568, 393×852, 568×320, 768×1024), both languages/themes and 1×/2×/3× text.
They check the final card remains above navigation, combined bilingual filtering,
reset, Visa routing/Back, tab state/scroll retention, failed-load retry, refresh
retention and long API titles without artwork overlap. Existing Home tab tests
now expect the implemented Services page. Native integration covers default,
documents, bottom/legal and Arabic/dark rendering plus search and navigation.

Validation completed: 69 Services checks and the full 1,303-test suite pass;
Flutter analysis is clean, the Android dev debug APK builds, and the iPhone 16 Pro
native integration passes search clearing, filters, tab retention and Visa navigation.
English top/bottom, Documents and Arabic dark top/bottom captures are saved under
output/screenshots/services-ios*.png. Android was build-verified, not device-tested.
## API verification

`test/services_backend_test.dart` covers production injection, request parameters,
mapping, optional bearer headers, stale responses, errors and Arabic filter UI.
Run `flutter test test/home_live_backend_test.dart --dart-define=RUN_HOME_LIVE_READS=true`
for anonymous development checks. At verification the guest catalogue returned
26 rows and the Legal, Immigration and Information filters. Counts can change.
Signed-in assignment visibility still needs a live account with assigned services.
