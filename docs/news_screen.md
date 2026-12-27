# News listing

Source: [Figma 49:11779](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=49-11779).
Implemented on feature/design. Home's News shortcut pushes the public News route;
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
It retains the previous catalogue while refreshing and emits separate empty and failure states. The bundled NewsDesignContent contains only the five Figma
reference articles; these headlines and October 2026 dates are design content,
not fetched or verified live news. No endpoints or external article URLs are
invented. Article IDs, country, publication DateTime, both localized titles,
optional summaries, image URI and featured role are typed separately from UI.
Asset and remote image URIs are supported; image failures use a bounded fallback.
DateFormat uses the article's publication date and current locale, never today.

All/United States/Canada/Malta/United Arab Emirates filters use country enums.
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
| Featured Caribbean photo | 49:11719 | caribbean.png | 900×282 → cover aspect 329.521:185.764 |
| Canada thumbnail | 49:11733 | canada.png | 900×1285 → 84² cover |
| Malta tax thumbnail | 49:11745 | malta_tax.png | 900×1663 → 84² cover |
| UAE visa thumbnail | 49:11755 | uae_visa.png | 616×880 → 84² cover |
| Malta residency thumbnail | 49:11765 | malta_residency.png | 900×1261 → 84² cover |
| Back arrow | 49:11695 | back.svg | 18.6697² → 20² |
| Canada chevron | 49:11742 | canada_chevron.svg | 14.9358² → 16² |
| Malta tax chevron | 49:11752 | malta_tax_chevron.svg | 14.9358² → 16² |
| UAE visa chevron | 49:11762 | uae_visa_chevron.svg | 14.9358² → 16² |
| Malta residency chevron | 49:11772 | malta_residency_chevron.svg | 14.9358² → 16² |

## Verification

64 News widget checks pass: a 60-case matrix of five viewport sizes (280×653,
320×568, 393×852, 568×320, 768×1024), English/Arabic, light/dark and 1×/2×/3× text;
original image mapping and rendered slot dimensions; offscreen country filtering,
publication dates/reset; empty/retry/failed refresh; Home shortcut and Back.
The end of the final card scrolls above the bottom safe area even when large
text makes a card taller than the viewport. Native iPhone integration checks
English top/bottom, Canada filtering, the offscreen UAE chip, Arabic dark mode
and Back to Home. Captures are in output/screenshots/news-ios*.png.

The combined listing/article regression suite passed 1,438 tests. Analysis is clean. The Android dev debug
APK builds; an Android device was not connected for runtime verification.
