# Typography, spacing and corner-radius audit

Completed 2026-12-10 for the One11 Figma file. The saved typography measurement
pass is from 2026-12-09; layout/viewport checks were completed on 2026-12-10.

## Scale and scope

The main phone mockups are uniformly scaled by **0.9334859848**. Their content
viewport measures **366.86 × 795.33**, equivalent to **393 × 852** app units.
The matching "Join the community" text is 18 px in the unscaled reference
(`69:30243`) and 16.8027477 px in the scaled mockup (`69:30622`). Their padding and
radius change by the same factor. This corroborates the viewport normalization.

The outer Figma frame and phone shell are presentation artwork. They are not the
app's design viewport. Do not use their 42/52-unit rounded corners for app cards.
A few unscaled/legacy components coexist with the main scaled mockups; applying
the factor indiscriminately to those would be wrong.

There are no named local text styles. The typography pass inspected **2,295 text
layers / 2,302 styled segments**, producing **125 observed combinations** including
legacy Inter frames, board headings and annotations. **31 reusable English text
tokens** were curated from actual screen content. Every token has matching source
node evidence in `design_tokens.json`; names and Material-role assignments are app
mappings, not designer-published style names.

## Typography examples (normalized units)

| Token | Size | Weight | Line height | Tracking |
| --- | --- | --- | --- | --- |
| hero | 36 | Bold 700 | 37.8 | -0.72 |
| pageLarge | 30 | Bold 700 | 45 | -0.30 |
| pageStatus | 28 | Bold 700 | 35 | -0.28 |
| pageTitle | 26 | Bold 700 | 32.5 | -0.26 |
| articleTitle | 24 | Bold 700 | 30 | -0.24 |
| sectionTitle | 21 | Bold 700 | 26.25 | -0.08 |
| modalTitle | 18 | Bold 700 | 22.5 | -0.08 |
| button | 16.5 | Bold 700 | 24.75 | -0.08 |
| input | 16 | Light 300 | AUTO | -0.08 |
| bodyLarge | 16 | Light 300 | 24 | -0.08 |
| body | 14 | Light 300 | 22.75 | -0.08 |
| tab | 13.5 | SemiBold 600 | 20.25 | -0.08 |
| caption | 12.5 | Light 300 | 18.75 | -0.08 |
| tag | 12 | SemiBold 600 | 18 | -0.08 |

`typography_tokens.dart` owns the complete set. `AppStyles extends TextTheme`
continues the reference-project structure: Material roles, `context.headings`,
`context.body` and existing named groups remain available. They now map to audited
styles instead of the starter's generic weights and line heights. Field helpers
use `context.textStyles.input` so entering text does not inherit a heading style.

The existing ScreenUtil `spMin` convention scales font size and tracking. The
line-height ratio stays fixed; platform text scaling is still applied by Flutter.
AUTO line height is represented by a null TextStyle.height, not an invented ratio.

Only English typography is specified by the design file. Arabic retains Nunito and
platform Arabic glyph fallback, and Latin negative tracking is removed. This does
not establish a designer-approved Arabic typography specification.

## Spacing and radii

The layout pass inspected **7,373 frames**, including **495 GRID containers**.
Padding, item gaps, and grid row/column gaps were counted separately. Zero values
are retained as counts. The shared spacing scale includes:

`2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 24, 28, 32, 36, 40, 44, 48, 64`

Existing dimension fields/aliases stay compatible. Added semantic conveniences:
`pageInset` (24), `compactPageInset` (20), `fieldInset` (16), `fieldGap` (12),
`cardInset` (14), and `modalInset` (20). These are shared defaults inferred from
representative layouts; different screen types have different outer margins.

| Shape | Radius | Source |
| --- | --- | --- |
| Field | 16 | Label `23:4147` |
| Search | 14 | Label `64:27752` |
| Card | 22 | Service button/card `23:4200` |
| Media container | 18 | Container `23:4202` |
| Dialog/card | 22 | Community section `69:30614` |
| Navigation top corners | 26 | Navigation `23:4262` |
| Section corners | 28 | Section `23:4076` |

Search fields show a normalized minimum control height of 56. Shared cards,
fields, dialog shapes and field spacing now use the corresponding tokens.
Legacy radius aliases remain available; their original numeric values are retained.

Very large Figma radii (including 15,661,281) are CSS pill/circle artifacts. Use
StadiumBorder or the existing pill/round alias, not those literal dimensions.
Phone-shell corners and board-label typography are deliberately excluded from
app token defaults. Large bottom paddings reserved for floating navigation are
not a substitute for device safe-area/inset handling.

## Evidence files

- `figma_typography_inventory.json`: all 125 measured combinations and sample nodes.
- `figma_layout_inventory.json`: complete padding, gap and radius histograms.
- `figma_grid_spacing_inventory.json`: GRID row/column gap measurements.
- `figma_viewport_geometry.json`: content viewport and phone-shell dimensions.
- `figma_token_roles.json`: focused component/text ancestry and geometry.
- `design_tokens.json`: normalization and curated typography provenance.

The audit reads the Figma design; it does not modify the design file or implement
all screens. Per-screen composition, approved variants, interactions, responsive
behavior and remaining component states still need review during feature work.

## Validation

Responsive implementation follows the reference project: page insets use `.w`,
bounded control insets use `.wMin`, and vertical padding/gaps use `.hMax`.
Feature typography resolves through AppStyles/AppTypography using `.spMin`;
raw reference sizes stay in the central token definitions, not widget overrides.
The welcome photo composition also uses its available layout width/height to
preserve artwork proportions. Actual safe-area and keyboard insets are not
scaled a second time.

On 2026-12-10, `flutter analyze` reported no issues and all **51 Flutter tests
passed**. Token checks compare representative typography and layout values with
the saved Figma measurements, verify English/Arabic theme resolution, and ensure
input AUTO line height survives style merging. The existing suite also covers
settings, light/dark themes, RTL and enlarged text. `git diff --check` passed.
Native device/build checks were not rerun for this token update.
