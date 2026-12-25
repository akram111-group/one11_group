# Citizenship by Investment

## Design coverage

Figma file: `6P42Tv6IjXyov7F36NPMnS`.

| Supplied node | Implemented surface |
|---|---|
| `53:13009` | Programme landing: overview, investment options, eligibility, process and benefits |
| `52:12732` | Country-selection sheet with all five source choices |
| `56:14277` | Antigua & Barbuda country header, metrics, tabs and fixed primary action |
| `56:14553` | Full Overview content: four facts, three investment routes, eligibility and before-apply actions |
| `56:15474` | Photo inside Steps; parent `56:15328`, extended source `56:15674` supplies all six steps |
| `56:16184` | Photo inside Documents; parent `56:16044` supplies the document view |
| `56:16357` | Photo inside extended Documents parent `56:16232`, including all seven documents |
| `56:16444` | Note directing application forms to the separate website reference |

Repeated links to `56:15474` refer to the same photo, not additional screens. The enclosing Steps and Documents designs were retrieved and reviewed before implementation.

## Navigation and data

Home and Services open `/citizenship`. The country sheet opens `/citizenship/:countryId`. The adviser action prepares an editable Support draft. Estimate the cost opens programme selection because calculator IDs and service programme IDs differ.

Production resolves the service ID from `GET /services/citizenship-by-investment` and loads the list and details using `GET /get-flag/{service_id}`. Country tabs show the introduction, details and required documents. Only the design fixtures supply sample investment amounts and timelines.

Request states cover loading, error, retry, empty data and refresh. Late requests are ignored after disposal. Dynamic assets support local original exports and future network images.

## Application-form access required

The supplied reference, https://111-passport-renewal-new-project.vercel.app/, opens a welcome screen and requires sign-in before its application forms can be inspected. A test login was requested. No account was created and no user credentials were submitted.

Application and qualification forms are not implemented or submitted. Their entry actions currently show explicit availability states with an optional adviser route. These are temporary entry states, not substitutes for the required reference forms. Once access is provided, the common form presentation and country-prefilled flow can be built from the actual reference.

## Responsive styling and assets

The feature uses shared font resolution, typography tokens, `wMin`/`hMax` spacing, request widgets, sheet and button components. Hero artwork is original and uses the source cover ratios. Content is limited to 480 logical units on larger screens. Metrics and facts stack at narrow widths or larger text. Text and step/document rows grow naturally. The primary action stays above the phone safe area while content scrolls independently. Tabs preserve a 48-unit touch area around the smaller source visual bar. System indicator contrast follows the hero's visibility and theme.

Original assets: 50 SVGs and five PNGs, all non-empty and checked against their slots, callsites and export geometry. See [citizenship_assets.md](citizenship_assets.md). Phone mockup frames and drawn OS indicators are replaced by native device chrome.

## Validation

All 409 Citizenship widget checks passed on recheck: 400 layout combinations (five sizes, English/Arabic, light/dark, text scale 1/1.5/2/3, landing/picker/overview/steps/documents) and nine navigation/data-state checks. The recheck extended coverage to 3× accessibility text. Static analysis was clean. The Android dev debug APK built successfully. Native iPhone integration passed in English/light and Arabic/dark, including every tab, scroll clearance, source artwork and calculator handoff.

The full regression run finished with 2,158 passes and six failures outside Citizenship: Services (four language/theme combinations) and Appointments List (two English themes), at 568×320 with 3× text. Their existing whole-card-above-navigation assertions fail with the larger shared navigation. No Citizenship test failed. These separate layout checks were recorded without changing the other feature layouts in this task.

Update, 15 December: those six layout failures were resolved in the subsequent [full app audit](app_design_audit.md). Citizenship was also exercised on the physical Samsung.

Native captures are in `output/screenshots/citizenship-*.png`; `integration_test/citizenship_preview.dart` opens the public preview without a real account or API request.
