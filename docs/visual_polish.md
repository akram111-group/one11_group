# Visual polish — 15 December 2026

## Text contrast

Light-mode muted and supporting captions now use Figma's existing `#4B4D55`
instead of `#868892`. Contrast improves from 3.53:1 to **8.43:1** on white and
from 3.21:1 to **7.66:1** on the light card surface. Dark-mode muted text remains
5.18:1 against its card surface. Small verified/programme accent labels use the
darker source gold in light mode, giving 7.48:1 contrast. The calculator's caption
on its gold total card uses the dark foreground; Safety Box description text
uses the readable supporting role.

These roles exceed the normal-text 4.5:1 target in
[W3C's contrast guidance](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html).
Brand yellow and the source paint inventory are retained.

## Fonts

Figma text contexts `27:5177`, `48:11258` and `56:21168` confirm Poppins for the
inspected English screens. No Arabic text style was found on the Screens page.
The user then explicitly chose the Arabic setup from `mutant_biometrics`.

That project maps Arabic to Nunito. One11 already has the same mapping, font
files and declared weights: all bundled Nunito TTF hashes match the reference.
The setup was retained and its source documented, rather than installing an
unrequested typeface. Arabic glyph fallback is therefore the same as in the
reference project. English stays Poppins.

## Services illustrations in dark mode

Figma's dark frame `56:21168` contains the same rough white-edge illustrations
as the app. The 25 original PNGs remain unchanged. Dark cards now place them on
small rounded surfaces using Figma's light-card paint, with high-quality image
filtering. This gives the pale edges a compatible background. The existing
78×72 and 58×54 image slots and imagery are preserved. Featured cards reserve
the full artwork height plus a gap before their title in both themes. This
resolves an overlap caught during the manual simulator check.

The source PNGs remain 112×104; no additional image detail or higher-resolution
source is claimed. The fix improves their dark-mode presentation.

## Verification

Contrast regression checks cover both themes and the actual neutral/card
surfaces. Services checks verify the original asset paths and finite rendered
geometry inside the dark-mode image surfaces, and verify that images and labels
do not overlap across the complete size/theme/language matrix. Full layout/behaviour regression,
static analysis and native simulator checks are recorded in the final results.

Final results: **3,034 tests passed** (`tmp/visual-polish-complete-tests.log`).
The final targeted colour/Services run also passes after the fallback-image tint
refinement (`tmp/visual-polish-final-colors-layouts.log`). Static analysis is clean
(`tmp/visual-polish-analyze-final.log`). All four simulator feature flows passed
(`tmp/visual-polish-ios.log`). The final featured-card spacing was also reviewed
manually in the normal app in Simulator, with the Services screen left open in
dark mode. Android was not rerun after the user requested simulator verification.
No commit or push was made.
