# One11 colors: Figma light and dark

Audited 2026-12-09 from:
https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement

The file has **no local variable collections or local paint styles**. However,
matching light/dark screen variants exist. Colors below were read from actual
paints and checked against the payment/application variants, not inferred from
a seed color or generated from the reference app's palette.

| Role | Light | Dark |
| --- | --- | --- |
| Brand / primary | `#E7BD05` | `#E7BD05` |
| Text on gold | `#1A1408` | `#1A1408` |
| Screen background | `#FFFFFF` | `#2C2C2A` |
| Card / field / neutral chip | `#F3F4F6` | `#3D3D3B` |
| Main text / icons | `#0E0F12` | `#FAF8F2` |
| Supporting text | `#4B4D55` | `#E0DFD8` |
| Muted text / icons | `#4B4D55` | `#B4B3AC` |
| Raised / selected neutral surface | `#F3F4F6` | `#4A4A48` |
| Border | `#0E0F12` at about 12% | White at about 16% |
| Subtle border | `#0E0F12` at about 7% | White at about 10% |
| Success background | `#E3F3E8` | `#27452F` |
| Success text / icon | `#1F6B3F` | `#9FDCB3` |
| Warning background | `#FBF3CC` | `#5C4E10` |
| Warning text / icon | `#5C4E10` | `#E7BD05` |
| Error background | `#FDE4E1` | `#4A2823` |
| Error text / icon | `#A3321F` | `#F0A090` |
| Information background | `#E4ECF7` | `#27364A` |
| Information text / icon | `#2B4F7E` | `#9FC0EA` |

The welcome screen keeps a gold background in both variants. Black device shells,
outer mockup backgrounds and thumbnail artwork are not app scaffold colors.

On 15 December the user requested the readability refinements: light-mode muted
and account-supporting text now use the existing Figma `#4B4D55` paint. Accent
labels use `#5C4E10` in light mode and `#E7BD05` in dark mode. The raw `gray500`
paint remains `#868892` in the source palette/inventory; its low-contrast role is
not used for small active captions. See [visual_polish.md](visual_polish.md).

## Evidence and coverage

Payment: light frame `64:27887`, dark frame `70:34387`.
Applications: light frame `65:28725`, dark frame `70:35098`.
Welcome: light frame `31:6377`, matching variant `56:16446`.

The complete audit inspected **11,528 layers** over both pages and found **77
RGBA paint colors** and one gradient signature. It includes solid fills/strokes,
text paint segments, shadow colors and gradient stops. Paint visibility and paint
opacity are included; inherited layer/group opacity is not flattened. Image pixels
are not sampled. Counts describe paint occurrences, including duplicate variants
and mockup artwork, rather than unique semantic design tokens.

`figma_color_inventory.json` retains exact RGBA values, counts, sample node IDs,
gradient stops, coverage and extraction errors (none). The single gold gradient
belongs to the thumbnail, not a global app background.

## Flutter structure

The implementation follows the supplied `mutant_biometrics` AppColors class:

- `AppColors extends ColorScheme` with a public const constructor.
- Constructor fields hold One11 custom roles and all 77 observed literal paints.
- `_lightColorScheme()` and `_darkColorScheme()` each explicitly assign values.
- `AppColors.getAppColors(brightness: ...)` selects the active palette.
- `app_theme.dart` passes AppColors directly as Material's `colorScheme`.
- Typed `context.colors` exposes both inherited Material roles and custom fields.
- There is no AppPalette class, ThemeExtension wrapper, or mutable global cache.

Use `context.colors` directly when an API accepts ColorScheme. Use
`context.colors.gold500` for the stable brand paint, and semantic roles such as
`surface`, `onSurface`, `secondaryText`, `muted` and `outline` for adaptive content.
Status badges use `successContainer` / `onSuccessContainer`, `warningContainer` /
`onWarningContainer`, `errorContainer` / `onErrorContainer`, or `infoContainer` /
`onInfoContainer`.

The additional `copyWith` override retains custom fields when Material code copies
an AppColors. Flutter returns a base ColorScheme during theme animation;
`AppColors.fromColorScheme` preserves those interpolated Material roles and restores
custom fields from the active brightness palette. Custom-only fields switch by
active mode, as in the reference's brightness-based color access; they are not
independently interpolated through a ThemeExtension.

The semantic names are application mappings: Figma does not publish these as named
tokens. Additional Material roles (fixed/container/inverse roles) are explicit
framework mappings to observed palette values. They do not imply the designer
specified every possible Material widget/state. Text-button and outlined-button
labels use the normal foreground rather than low-contrast gold on a white surface.

Fonts remain bundled locally. Typography, spacing and radius mappings are
documented in `design_tokens.md`. Shared themes do not implement the rest of
the Figma screens.

## Validation

- `flutter analyze`: no issues.
- `flutter test`: all 48 tests pass, including exact paired-screen color contracts,
  light/dark Settings updates, direct ColorScheme compatibility, copied custom fields,
  and typed access during Material theme interpolation,
  and at least 4.5:1 contrast for the tested main/primary/status foreground pairs.
- `git diff --check`: passed.

The contrast assertions cover those explicit foreground/background pairs, not
all Figma text, muted placeholders, images, or every future widget/state.
