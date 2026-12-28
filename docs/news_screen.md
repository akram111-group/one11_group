# News listing

[Updated Figma frame 1106:694](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1106-694)
Home's News shortcut pushes the public News route;
Back returns to the existing Home tab and scroll position. There is no duplicated
bottom navigation on this standalone page. Device chrome is supplied by the OS.

## Layout and typography

The Figma device viewport is normalized from 366.86×795.33 to 393×852.
The page uses responsive 20-unit margins, a 48-unit Back target with a 40-unit
circle and original 20-unit arrow, a 30-unit bold title, and 14.5-unit light
supporting text. The country pills have 48-unit touch targets, 36-unit visual
height, 13.5-unit semibold labels, 8-unit gaps and horizontal scrolling.

The featured card has radius 22, a 329.521:185.764 cover image, 16-unit content
insets, 12-unit semibold metadata, 17-unit bold title at 1.375 line height and
13-unit light summary at 1.625. Normal-size title/summary previews are limited
to three/two lines with clipping, as in Figma. Compact cards use radius 16,
12-unit padding, 84-unit square cover thumbnails with radius 12, 14-unit gaps,
11.5-unit semibold metadata, 14-unit bold titles at 1.375 and original 16-unit
chevrons. Cards are separated by 12 units; bottom spacing is 48 plus SafeArea.

Poppins is loaded from the existing bundled font files and resolved through
AppTypography using the shared spMin convention. Width/height/radius values use
the project's responsive extensions. Content is centered and capped at 480 units.
Narrow screens and enlarged text stack compact cards and show full titles and
summaries, allowing card height to grow instead of overflowing. Arabic uses the
app's existing family/platform glyph fallback, localized dates and RTL layout.
Photographs are never mirrored; directional SVGs are mirrored in RTL. Both
existing color themes are supported.

## Data and behavior

`NewsListBloc` loads the full catalogue through `NewsRepository.getCatalogue`.
The list retains its previous catalogue while refreshing. The first story
uses the featured card. Its excerpt starts at the first content paragraph
after any repeated publisher line and headline. Other cards load their body
on demand. See [the API and caching notes](backend_news.md).

Country filters use backend category IDs in order of first appearance in the
feed. Only categories with stories are included. All also shows uncategorized
stories. Country flags appear in article metadata, while chips use text only.
The five original articles remain available as design fixtures for tests.

Changing country resets vertical scrolling; the chip row scrolls horizontally
to expose the last country. Pull to refresh retains the current filter and
content, and reports a failed refresh through the shared message service.
An initial failure centers the message and retry action below the heading.
The filter row stays hidden until categories are available. Only an empty
filtered result offers All as a reset action. Cards expose the
full title, metadata and available summary as an accessible tap target. Selection
opens the correct article ID in the detail route, preserving listing filters
and scroll on Back. See [news_article_screen.md](news_article_screen.md).

## Original assets

All exports are downloaded unchanged. Photos live in assets/icons/png/news;
Figma's .png download endpoints supplied JPEG payloads, retained without conversion.
SVGs live in assets/icons/svg/news and use BaseSvgIcon with their original root
sizes, wrapped in finite slots. The drawn time/signal/battery are replaced by OS UI.

| Slot | Figma node | Local asset | Export size / display |
| --- | --- | --- | --- |
| Featured Caribbean photo | 1106:735 | caribbean.png | 900×282 → cover aspect 329.521:185.764 |
| Canada thumbnail | 1106:745 | canada.png | 900×1285 → 84² cover |
| Malta tax thumbnail | 1106:756 | malta_tax.png | 900×1663 → 84² cover |
| UAE visa thumbnail | 1106:767 | uae_visa.png | 616×880 → 84² cover |
| Malta residency thumbnail | 1106:778 | malta_residency.png | 900×1261 → 84² cover |
| Back arrow | 1106:713 | back.svg | 18.6697² → 20² |
| Canada chevron | 1106:752 | canada_chevron.svg | 14.9358² → 16² |
| Malta tax chevron | 1106:763 | malta_tax_chevron.svg | 14.9358² → 16² |
| UAE visa chevron | 1106:774 | uae_visa_chevron.svg | 14.9358² → 16² |
| Malta residency chevron | 1106:785 | malta_residency_chevron.svg | 14.9358² → 16² |

## Verification

See [News integration checks](backend_news.md#verification) for the current
simulator and automated coverage.
