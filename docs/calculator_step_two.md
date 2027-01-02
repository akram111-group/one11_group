# Calculator — applicant details

[Figma frame 1106:1586](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1106-1586)

Continue opens applicant details with two-thirds progress. The nationality
picker uses `GET /api/program-calculator/nationality`. The entry with country
code AE uses the full localized name and remains searchable by its API label.
The selected API ID passes through to the estimate.

The age controls stack at large text sizes. Nationality and age stay in
memory while navigating Back through the calculator. Closing or restarting
discards the draft. Continue opens the household screen.

## Original assets

SVG exports are unchanged. BaseSvgIcon uses the original view box and sizes the
outer slot; the nationality chevron rotates 90 degrees in its widget.

| Slot | Figma node | Local SVG | Original → slot |
| --- | --- | --- | --- |
| Nationality | 1106:1619 | calculator/nationality.svg | 18.6697² → 20 |
| Nationality chevron | 1106:1626 | calculator/nationality_chevron.svg | 14.9358² → 16 |
| Decrease age | 1106:1634 | calculator/age_minus.svg | 20.5367² → 22 |
| Increase age | 1106:1639 | calculator/age_plus.svg | 20.5367² → 22 |
| Continue | 1106:1646 | calculator/continue_arrow.svg | 14.9358² → 16 |
| Back | 1106:1605 | account_details/back.svg | 18.6697² → 20 |

Asset paths are relative to assets/icons/svg. Existing matching Back and Continue
assets are reused. There is no visible slider in the reference screenshot.

## Design previews

[iPhone preview review-ios-applicant](../output/screenshots/calculator-review-ios-applicant.png)
