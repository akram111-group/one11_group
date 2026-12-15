# Services catalogue

Source: [Figma 48:11043](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=48-11043).
Also verified against the full catalogue in [Figma 48:11258](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=48-11258) and the supplied screenshot. Both frames use the same 25 illustration exports and normalized card geometry.
Native status bars and safe areas replace the drawn device chrome; 48:11261 is only that status-bar layer.

The existing Services tab now displays the catalogue: 25 services grouped into
Citizenship & immigration (9), Documents & information (3), Wealth & property (2)
and Legal services (11). Home's View Services action opens the same tab. The
existing five-tab balanced navigation is retained, including the Services label
and active state, following the user's earlier instruction. The separate floating
Services button and older four-tab bar in this source are intentionally superseded.

The page uses 20-unit margins, a 30-unit bold title, a 56-unit search field and
horizontally scrolling category chips. Normal-size cards follow the source:
two featured cards, then four compact columns; gaps are 10, section gaps 28,
card radius 16, featured height 108 and compact height 104. Labels are 14/10
semibold with 1.25 line height. Original illustrations remain unchanged.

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

Search and the All/Immigration/Documents/Wealth/Legal filters work together.
Search trims spaces, ignores case and supports English and Arabic titles,
keywords and section names. Arabic diacritics/alif variants are normalized.
Empty results offer Clear filters, resetting both query and category. Clearing
only the search field retains the category. The generated reactive form and
shared BaseReactiveTextField are reused. Category controls expose selected state
and an explicit accessibility action; decorative illustrations are excluded
from card descriptions, which use the full service title.

Tab switches and returning from a service route preserve query, category and
scroll. Pull to refresh uses the shared request cubit. Failed refreshes retain
content and filters; first-load errors offer Retry. ServiceCatalogue and item
keyword collections are immutable. ServicesRepository.getCatalogue is the API
boundary; its bundled design implementation supplies only public reference
catalogue metadata, IDs, categories, images, featured flags and action roles.
Remote image URIs are supported with an error fallback. No endpoint is invented.

Every card passes its typed CatalogueService to a selection handler. Visa
Information opens the existing Visa checker; Back returns to Services. The
remaining detail pages await their separate designs and currently use the shared
unavailable-page message. Visa Application is kept distinct from Visa Information.
Shipping & Maritime is the source legal-service label, not a shipment portal.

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
The API boundary is prepared; live backend integration and remaining service detail
pages are pending their endpoints and designs.

Follow-up review: every rendered card label and illustration is checked against
its card bounds throughout the 60-case size/language/theme/text-scale matrix.
A rendered typography check confirms Poppins and Figma-normalized sizes/weights
at 393×852. Small-screen keyboard/clear-button and live rotation/resizing checks
pass, including retained category/search state. No production change was needed.
Arabic uses the existing app family/platform glyph fallback because the supplied
Figma frames contain only English typography. The full-suite count above refers
to the earlier 1,303-test run before these three additional Services checks.
