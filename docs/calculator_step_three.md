# Calculator — family members

[Figma frame 1106:1649](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1106-1649)

The last input step shows full progress, four counter rows and a running
total including the main applicant. Input limits are one spouse, ten children
per age group and four parents. Disabled controls use 30% opacity. Long labels
and large text put labels above the controls.

The Figma preview starts with a spouse and two children. The live form starts
with the main applicant only. Adding family members reveals age and relationship
fields below the total so the API receives details for each person. Back retains
the draft. See my estimate opens the result screen.

Each spouse, child and parent defaults to the main applicant’s nationality.
Unchecking the box reveals the searchable nationality list from step two.
A selection is then required for that person. Checking the box again clears
the separate selection. These choices stay in the calculator draft. The
estimate API uses only the main applicant’s nationality and receives only
age and relationship for each relative. The form explains this limitation
when a separate nationality is requested.

## Original asset mapping

All files below are unchanged SVG exports under assets/icons/svg/calculator.
Each counter has its own source export; none is substituted with a drawn icon.
BaseSvgIcon preserves the source root geometry. Native status bars replace the
drawn phone chrome. The existing exact matching Back asset is reused.

| Slot | Source node | File | Original → slot |
| --- | --- | --- | --- |
| Spouse decrease | 1106:1686 | spouse_minus.svg | 15.6797² → 16.8 |
| Spouse increase | 1106:1691 | spouse_plus.svg | 15.6797² → 16.8 |
| Under-18 decrease | 1106:1699 | child_under18_minus.svg | 15.6797² → 16.8 |
| Under-18 increase | 1106:1704 | child_under18_plus.svg | 15.6797² → 16.8 |
| Adult child decrease | 1106:1712 | child_adult_minus.svg | 15.6797² → 16.8 |
| Adult child increase | 1106:1717 | child_adult_plus.svg | 15.6797² → 16.8 |
| Parent decrease | 1106:1725 | parent_minus.svg | 15.6797² → 16.8 |
| Parent increase | 1106:1730 | parent_plus.svg | 15.6797² → 16.8 |
| Estimate arrow | 1106:1738 | estimate_arrow.svg | 14.9358² → 16 |
| Back | 1106:1668 | ../account_details/back.svg | 18.6697² → 20 |

## Design previews

[iPhone preview review-ios-household](../output/screenshots/calculator-review-ios-household.png)
