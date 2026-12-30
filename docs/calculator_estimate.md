# Calculator — estimate summary

[Figma frame 1106:1741](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/?node-id=1106-1741)

The estimate uses a gold total and a rounded breakdown. The reference fixture
has three cost rows and a processing time. The live view shows the selected
option’s cost, applicant count and localized breakdown as supplied by the API.
Long labels and amounts stack when space is limited.

`POST /api/program-calculator` accepts `programm_id`, `nationality_id`, `age`
and optional `familyMembers`. Each member has an age and relationship. The
response contains an eligibility message or a list of options. Selecting another
option updates the existing quote locally. Retry uses the original request.

Back retains the household draft. Close returns to the original screen.
Start over discards the draft. Consultation opens the Appointments calendar
through its sign-in and role checks. It creates no booking.

## Original assets

All eight SVG files below are unmodified exports in assets/icons/svg/calculator.
Source root geometry remains unchanged; BaseSvgIcon scales the outer slot.

| Slot | Source node | File | Original → slot |
| --- | --- | --- | --- |
| Back | 1106:1762 | result_back.svg | 16.8027² → 18 |
| Close | 1106:1765 | result_close.svg | 14.9358² → 16 |
| Total | 1106:1771 | result_total.svg | 33.6055² → 36 |
| Investment | 1106:1786 | result_investment.svg | 22.4037² → 24 |
| Family | 1106:1798 | result_family.svg | 22.4037² → 24 |
| Fees | 1106:1810 | result_fees.svg | 22.4037² → 24 |
| Consultation | 1106:1826 | result_consultation.svg | 18.6697² → 20 |
| Start over | 1106:1830 | result_restart.svg | 14.0023² → 15 |

Back is mirrored in Arabic. The circular header surfaces are 36 units inside
48-unit hit areas; the total icon surface is 64 units and row surfaces 44 units.

## Design previews

[iPhone preview result-ios-en](../output/screenshots/calculator-result-ios-en.png) · [iPhone preview result-ios-ar-dark](../output/screenshots/calculator-result-ios-ar-dark.png)
