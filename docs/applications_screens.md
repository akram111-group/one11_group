# Applications

Figma: `65:28725` (list), `66:29195` (details), file `6P42Tv6IjXyov7F36NPMnS`.

The Applications tab contains a nested list/detail router, preserving the shared five-tab navigation. Status and owner filters combine locally and the count reflects visible results. Returning from details retains the filters and list position. Start new application opens Services for service selection.

The injectable `ApplicationsRepository` exposes list and detail requests. `DesignApplicationsRepository` supplies only the public Figma examples until backend contracts are provided. Submission dates are date-only values. Owners have stable identifiers. Progress is supplied per record; only the source CBI example has a full timeline. No progress, office or fees are inferred for other applications.

Guests never request personal application data. Session changes dispose requests and rendered private data; late responses cannot reappear after sign out. Details routes require an authenticated session. Loading, empty, error, retry and pull-to-refresh states are included.

Documents retains the source button and shows the existing unavailable-page message pending its design and API. Fees opens Payments in the Account tab, scoped to the selected application. No document upload, payment or new-application flow is claimed as implemented.

Original Figma SVG exports live in `assets/icons/svg/applications/`. Typography resolves through the centralized tokens and existing font families. Spacing uses shared responsive extensions. Cards grow for wrapping text; fact rows and action buttons stack on narrow screens or large text. Safe-area and navigation clearance use the shell's supplied padding.

Checks: responsive widget matrix covers 320px phones, standard and large phones, landscape and tablet, English/Arabic, light/dark and text scale 1/1.5/2. Interaction checks cover combined filters, counts, selected details, back navigation, guest access and late responses after sign out. Native preview uses in-memory test authentication, never real customer credentials.

Validation: full regression suite passed (1,701 tests); the final Applications checks passed across 120 layout combinations plus six interaction/session checks. Static analysis was clean. The dev Android APK built successfully and the iOS simulator integration passed. This covers the design implementation and preview data; backend integration awaits the APIs.
