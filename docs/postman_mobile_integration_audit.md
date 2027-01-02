# 111 Group mobile integration checklist

Compared the production Flutter bindings and screen actions with both supplied Postman JSON exports, the collection's `SCREEN_API_MAPPING.md`, and the [backend Home reference](api_reference/HOME_INTEGRATION_REFERENCE.md). The exports are identical. Their 2,534 scenarios include repeated routes, negative cases, staff tools and web flows. This review covers the current mobile screens and excludes UAE Pass. No live requests were made for this review.

Paths below are relative to `https://app111.mutant.ae/api/`. “Connected” means the app calls the documented API. Live acceptance is a separate check.

## Connected

- Home search and Quick Access use `GET /services`. News uses `GET /active-news`, `GET /news-categories-list` and `GET /news/{id}`. Suggestions use `POST /submit-suggestion`.
- Community uses authenticated browse, nationality and community options, and join. The Home banner reflects membership. Nearby discovery has no confirmed contract.
- Calendar and appointment details use `GET /calendar` and `GET /appointment-details`. Support uses `GET` and `POST /mobile/support/tickets`, numeric ticket details and screenshot reads. Both screens have role checks.
- [Client appointment requests](appointments_screens.md) use `PUT /appointments/0` for a linked application and `PUT /appointments/{id}` to request another time. The original stays active. The server still needs ownership and duplicate protection. Submission tests use fixtures.
- Sign-in, signup, OTP, recovery, logout, profile editing, password changes, account deletion, and Save Box PIN and files have API implementations. See the [auth and profile audit](auth_profile_endpoint_test_audit.md) for test scope.
- Home reads `GET /cms/public/homepage-statistics` independently of Quick Access. The strip follows the CMS order, scrolls beyond three items and hides on an empty list. Public results are cached by environment for up to one day and refreshed on entry and pull-to-refresh.
- [Support contacts](support_screen.md) use `GET /cms/public/footer` for email, WhatsApp and social destinations.

- The [Services catalogue](services_screen.md) uses `GET /services` and `GET /services/category`. Guest reads, the virtual Information category and combined category/search filters passed development checks after the initial audit. Document Attestation and Visa Application now use public service details. Other generic details remain separate work.

## Catalogue and client integrations

Production uses the remote repositories below. The design examples are isolated in the test harness. The [local client tests](../test/catalogue_backend_test.dart) and [screen tests](../test/catalogue_routes_test.dart) use an in-memory HTTP adapter. The [opt-in development check](../test/catalogue_live_backend_test.dart) covers anonymous reads and one synthetic calculator quote. It excludes Timatic and client accounts.

| Priority | Feature | Postman routes and remaining work |
| --- | --- | --- |
| 2 | [Visa & Passport](../lib/features/visa/data/repositories/visa_repository_impl.dart) | Country codes from `GET /program-calculator/nationality`. `POST /timatic/document-check` uses the [website's general travel scenario](visa_requirements.md) with the selected countries. The Algeria to Afghanistan check succeeded on the public host and returned HTTP 500 on dev. Unknown provider formats show an unavailable result. |
| 3 | [Calculator](../lib/features/calculator/data/repositories/calculator_repository_impl.dart) | **Mobile scope complete.** `GET /program-calculator/programs`, `GET /program-calculator/nationality` and `POST /program-calculator` with the programme, nationality, age and optional family members. The response supplies options, prices, breakdowns or an eligibility message. Consultation opens the role-checked calendar. |
| 4 | [Citizenship](../lib/features/citizenship/data/repositories/citizenship_repository_impl.dart) | Resolve the service ID via `GET /services/citizenship-by-investment`, then use `GET /get-flag/{service_id}` for the programme list and details. The calculator requires a separate programme selection because the IDs differ. |
| 5 | [Real Estate](../lib/features/real_estate/data/repositories/real_estate_repository_impl.dart) | Paginated `GET /properties`, country filtering and `GET /properties/{slug-or-id}`. [Details and data gaps](real_estate_screens.md). Enquiries open Support drafts. |
| 6 | [My Applications](../lib/features/applications/data/repositories/applications_repository_impl.dart) | Signed-in Client profile, own records from `GET /applications` and membership-checked `GET /applications/{id}`. Staff-shaped data is rejected. Details include client tasks from `GET /whitepages/{id}`, requested uploads, replacement, downloads and read-only fees from `GET /payments`. Individual and family Visa and Attestation use `POST /service-form` after review. The signed-in dev check returned one application with no visible tasks, documents or fees. [Populated live checks remain open](applications_screens.md). |
| 7 | [Payments](../lib/features/payments/data/repositories/design_payments_repository.dart) | The Account payment list still needs integration. My Applications already reads `GET /payments` for individual applications. Checkout uses `POST /make-payment/{whitepagequestion_id}`, invoice PDF uses `GET /export/{invoice_whitepage_id}/invoice`. Postman flags missing ownership protection. Require backend authorization fixes and sandbox verification before enabling these actions. |

## Other unfinished actions

- **Account notifications** now have a [development inbox and device registration](service_configuration.md#development-notifications). Chat remains read-only. Backend event delivery and production rollout still need verification.
- **Support office details** remain local until the CMS provides a voice number, address and opening hours.

## Remaining Services checks

Verify assigned services with a signed-in client. The newer Home reference allows optional bearer identity while the older collection describes session-only personalization. The two new detail pages use `GET /services/{slug}`. Application submission and uploads have simulated coverage. Live verification is pending.
