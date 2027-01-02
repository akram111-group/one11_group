# Payments

[Figma section](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/-Updated--111-Group-App-UI-Improvement-4--Copy-?node-id=1106-4225) · [Payments list](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/-Updated--111-Group-App-UI-Improvement-4--Copy-?node-id=1106-5082) · [invoice details](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/-Updated--111-Group-App-UI-Improvement-4--Copy-?node-id=1106-5233)

Account opens the Payments preview within the existing tab bar. Back returns to Account. In the design fixtures, Fees opens a list filtered to the selected application. Live applications keep their existing inline fee summary. Invoice details open above the tab bar, and the linked application card opens the corresponding application.

Search matches invoice references, application references and English/Arabic titles. Status and search filters combine and remain selected when returning from invoice details. Cards and fee rows grow or stack for narrow screens and larger text. The Pay bar remains above the device safe area while the detail content scrolls independently.

`PaymentsRepository` exposes list/detail requests. Its current injectable binding contains only public Figma examples. Money uses integer minor units. Totals, breakdowns and invoice status are supplied by the repository; there is no device-side tax calculation or automatic payment-state change. Only the government invoice has a supplied breakdown; other records do not borrow its VAT or line items.

Pay and PDF display clear pending-service messages until checkout and invoice-document APIs are provided. They do not charge, download an invented invoice or mark a record paid. Paid invoices do not show Pay.

Both routes require authentication. Session changes dispose private data and outstanding requests. Requests are keyed by the session and selected invoice/application, preventing stale responses from another selection. Loading, retry, empty and refresh states use shared project components.

The feature uses 15 unchanged original SVG exports under `assets/icons/svg/payments/`, shared typography/font resolution and responsive spacing. The existing five-tab navigation replaces the older floating Services button in the source frame, as previously requested.

Validation: 144 layout combinations cover six viewport sizes, English/Arabic, light/dark and text scales 1/1.5/2. Ten interaction/session checks cover combined search, navigation, source totals, unavailable checkout/PDF, paid invoices, scoped fees, errors/retry, unknown references, guest guards and late responses after sign-out. Affected Account, Applications and Home tests also passed. Static analysis was clean; the Android dev debug APK built; the iOS simulator integration passed.
