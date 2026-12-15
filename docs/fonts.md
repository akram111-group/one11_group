# Figma font inventory and Flutter import

Audited 2026-12-09 from the One11 design:
https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement

Every text layer on both pages was inspected, including mixed-font segments:
**2,294 text layers on Screens and one on Thumbnail**. Four layers have mixed
formatting, so font-use counts overlap. No text segments contain Arabic script.
This is a font audit, not confirmation that all screens have been implemented.

| Font | Figma style | Weight | Layers using the style |
| --- | --- | --- | --- |
| Poppins | Light | 300 | 679 |
| Poppins | Medium | 500 | 398 |
| Poppins | SemiBold | 600 | 798 |
| Poppins | Bold | 700 | 386 |
| Inter | Regular | 400 | 19 |
| Inter | Medium | 500 | 14 |
| Inter | Semi Bold | 600 | 5 |

The machine-readable audit, page counts and sample node IDs are in
`figma_font_inventory.json`. No Figma content was modified.

## Imported assets

Poppins Light/Regular/Medium/SemiBold/Bold/ExtraBold and Inter
Regular/Medium/SemiBold are bundled as static TTF files under `assets/fonts/`.
Poppins Regular and ExtraBold are additional support weights used by the existing
shared Flutter text styles; they were not observed in the Figma text segments.
No italic styles were observed or added for these new families.

Poppins is downloaded from the official Google Fonts repository at the pinned
revision recorded in `assets/fonts/font_sources.json`:
https://github.com/google/fonts/tree/main/ofl/poppins

Inter is downloaded unchanged from its official 4.1 release:
https://github.com/rsms/inter/releases/tag/v4.1

`font_sources.json` records source URLs, SHA-256 hashes, byte lengths and verified
font-family/style/weight metadata. The Figma API does not establish which font
binary version the designer installed; the imports match the observed family and
style names, but byte-for-byte identity with the designer's files is not claimed.

Both SIL Open Font License files are retained in the source folders and included
as Flutter assets. `registerFontLicenses()` exposes them through Flutter's license
registry at normal app startup.

## Theme usage

- English uses `FontFamily.poppins` via `LanguageEnum.fontFamily`.
- Inter can be selected explicitly with `FontFamily.inter` when implementing a
  frame using it; it is not substituted globally for Poppins.
- Typography sizes, weights, line heights and tracking now follow the normalized
  token audit in `design_tokens.md`. Color roles follow `colors.md`.
- Arabic uses `FontFamily.nunito`, explicitly selected by the user on
  15 December to match `mutant_biometrics`. The reference language mapping,
  bundled font bytes and weight declarations were checked and are identical.
  This retains the reference project's platform fallback for Arabic glyphs;
  Nunito is not presented as a newly added Arabic-glyph typeface.
- Existing Nunito assets remain available for compatibility.

Regenerate font constants after editing `pubspec.yaml` with
`./scripts/generate.sh`. Font files are bundled locally and require no network
font download at runtime. Restart the running app after changing bundled fonts.
