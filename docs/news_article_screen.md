# News article

Source: [Figma 49:12013](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=49-12013).
Every News listing card now opens its own public /news/:articleId route. The
listing stays mounted, preserving country selection and scroll position on Back.
Repeated taps cannot stack duplicate detail routes.

## Layout

The original News Caribbean image is reused unchanged: the listing and article
frames reference the same 3727b3b6b2d0bea5 export. The article uses the source
366.86:275.378 cover aspect ratio, distinct from the listing's wider crop. The
image extends behind the native status bar. Back/Save/Share overlay it using
48-unit touch targets and 40-unit white circles, with original 20-unit SVGs.
Save uses the existing gold color when selected. Controls sit below the actual
OS top inset and mirror their arrangement in RTL; photos never mirror.

Article content has responsive 24-unit margins and 20 units above metadata.
Poppins tokens are normalized to the 393×852 reference viewport: country label
12.5 semibold, reading time 12.5 medium, headline 24 bold at 1.25 line height,
publication line 13 light, body 16 light at 1.65, advisor button 16 bold. Headline,
metadata and body wrap without fixed heights or clipped lines. Country/reading
time wrap as a group at narrow widths and large text. Paragraph gaps are 16,
CTA gap 32, bottom gap 48 plus the real safe area. The CTA is a themed native
ElevatedButton with an expanded label and original trailing arrow, because the
shared BaseElevatedButton centers its icon group rather than placing the arrow
at the source's trailing inset.

The scroll viewport avoids the bottom system inset while the hero can extend
behind the top status bar. Status icons are light over the photo and dark over
light article content; dark theme keeps light status icons. Wide viewports keep
the content capped at 480, so light theme uses dark status icons outside the
centered photo. Scroll and viewport-metric updates recalculate this contrast.
Existing Arabic family/glyph fallback and localized dates are retained.

## Data and actions

NewsRepository.getArticle(id) returns a NewsArticleDetail: selected article,
immutable bilingual paragraphs, optional reading time and optional canonical URL.
`NewsDetailsBloc` accepts an article ID and an optional preview. Its fetch handler emits loading, successful, empty or failure states and ignores superseded responses. Unknown IDs return NotFound
instead of another story. Only the featured article has full body text and a
3-minute duration in the supplied Figma frame; the other four use their own
headline, country, date and image with no invented body or duration. Live content
and canonical links await the API. The source's second and third paragraphs refer
to immigration/party legislation despite its Caribbean headline; this editorial
inconsistency is preserved as design reference copy, not verified reporting.

NewsBookmarksRepository separates saved state from article content. Its current
local implementation persists article IDs with SharedPreferences; saving/removing
is disabled while pending, exposes selected state, and retains the actual prior
state on storage failure. Reopening restores the saved state. This is device-local
storage, not a claimed server/account synchronization.

Share reuses AppShareUtils and the native share sheet with a valid iPad origin.
It includes the selected localized title, publication metadata, available summary
and canonical URL only when supplied. No article URL is invented. Duplicate share
requests are blocked; dismissing or failing leaves the page usable. Tests capture
share calls without sending anything externally.

Talk to an advisor opens the existing Support route with a localized editable
draft naming this article and topic Other. Nothing is submitted automatically.
Support's initial guest restoration preserves this draft, while actual sign-out
still clears private drafts/history. Default Support entry points retain empty
forms. Returning from Support restores the article's scroll position.

## Original detail icons

All five SVGs are unchanged in assets/icons/svg/news, used through BaseSvgIcon
with their original root dimensions and finite rendered slots. The drawn status
bar signal/battery/time are supplied by the OS.

| Slot | Figma node | File | Root → slot |
| --- | --- | --- | --- |
| Reading time | 49:12024 | reading_time.svg | 12.1353² → 13² |
| Advisor arrow | 49:12047 | advisor_arrow.svg | 16.8027² → 18² |
| Back | 49:12072 | article_back.svg | 18.6697² → 20² |
| Save | 49:12076 | save.svg | 18.6697² → 20² |
| Share | 49:12079 | share.svg | 18.6697² → 20² |

The hero image slot is 49:12054; its export and native dimensions are recorded in
[news_screen.md](news_screen.md). Every static export is present and nonempty.

## Verification

68 article checks cover 60 combinations of five viewport sizes (280×653,
320×568, 393×852, 568×320, 768×1024), English/Arabic, both themes and 1×/2×/3×
text. They verify image aspect, reachable controls and bottom-safe CTA, plus
bookmark persistence/removal/failure, share contents/duplicate prevention/failure,
advisor draft/return, correct selected story and retained country, error retry,
unknown ID, status contrast and resizing with retained saved state.
Native iPhone integration checks listing → article, Save, full scroll/CTA,
Support draft, return, Arabic dark mode and Back. Top, bottom and Arabic dark
captures are in output/screenshots/news-article-ios*.png.

Final validation: all 1,438 regression tests pass; Flutter analysis reports no
issues; the Android dev debug APK builds; and the iPhone native flow passes.
Android runtime testing remains pending a connected device or emulator.
