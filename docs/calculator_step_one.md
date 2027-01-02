# Programme calculator — step 1

[Figma frame 1106:1501](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1106-1501)

Home’s Calculator shortcut opens the programme grid. The first step shows
one-third progress, a Select all checkbox, the selected count and Continue. Cards use two columns
on standard phones and a single column on narrow screens or with large text.
The footer scrolls with long catalogues. The screen supports Arabic RTL and
both themes.

`GET /api/program-calculator/programs` supplies programme IDs, names and
images. The Mutant catalogue uses flags and omits category and minimum
investment. These cards show “View cost options”. The four photos, categories
and sample amounts in the design preview come from `DesignCalculatorRepository`.

An explicit initial ID takes priority. Otherwise the default is Saint Kitts
and Nevis when present, followed by the first available programme. Refresh
preserves valid selections, including a deliberate empty selection. Tapping
a card toggles it. Select all checks every programme in the current catalogue
or clears the set when all are selected. Continue requires at least one
selection and passes the programmes in catalogue order to the applicant screen. Only public catalogue data is cached.

## Original assets

The four original Figma images were downloaded and matched by SHA-256 against
existing assets. All four are byte-identical, so existing files are reused. The
two calculator SVGs are unchanged, local and non-empty. Original root bounds are
retained through BaseSvgIcon. No temporary Figma URLs appear at runtime.

| Design slot | Figma node | Exact local file | Geometry |
| --- | --- | --- | --- |
| St Kitts & Nevis image | 1106:1534 | assets/icons/png/welcome/citizenship.png | 125 high, cover |
| Antigua & Barbuda image | 1106:1549 | assets/icons/png/welcome/residency.png | 125 high, cover |
| Türkiye image | 1106:1560 | assets/icons/png/welcome/advisory.png | 125 high, cover |
| Portugal image | 1106:1571 | assets/icons/png/welcome/real_estate.png | 125 high, cover |
| Back | 1106:1520 | assets/icons/svg/account_details/back.svg | 18.6697² → 20 |
| Selected check | 1106:1544 | assets/icons/svg/calculator/selected.svg | 14.0023² → 15 |
| Continue chevron | 1106:1583 | assets/icons/svg/calculator/continue_arrow.svg | 14.9358² → 16 |

## Design previews

[iPhone preview review-ios-programmes](../output/screenshots/calculator-review-ios-programmes.png)
