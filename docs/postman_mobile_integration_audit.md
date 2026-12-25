# 111 Group mobile integration checklist

Compared the production Flutter bindings and screen actions with both supplied Postman JSON exports, the collection's `SCREEN_API_MAPPING.md`, and the [backend Home reference](api_reference/HOME_INTEGRATION_REFERENCE.md). The exports are identical. Their 2,534 scenarios include repeated routes, negative cases, staff tools and web flows. This review covers the current mobile screens and excludes UAE Pass. No live requests were made for this review.

Paths below are relative to `https://app111.mutant.ae/api/`. “Connected” means the app calls the documented API. Live acceptance is a separate check.

## Connected

- Home search and Quick Access use `GET /services`. News uses `GET /active-news`, `GET /news-categories-list` and `GET /news/{id}`. Suggestions use `POST /submit-suggestion`.
- Community uses authenticated browse, nationality and community options, and join. The Home banner reflects membership. Nearby discovery has no confirmed contract.
- Calendar and appointment details use `GET /calendar` and `GET /appointment-details`. Support uses `GET` and `POST /contact-us/tickets`, ticket detail and comment reads. Both screens have role checks.
- [Client appointment requests](appointments_screens.md) use `PUT /appointments/0` for a linked application and `PUT /appointments/{id}` to request another time. The original stays active. The server still needs ownership and duplicate protection. Submission tests use fixtures.
- Sign-in, signup, OTP, recovery, logout, profile editing, password changes, account deletion, and Save Box PIN and files have API implementations. See the [auth and profile audit](auth_profile_endpoint_test_audit.md) for test scope.
- The Home statistics remain temporary local values of **12 programmes, 40+ countries and 15 years of experience**. No dedicated public statistics endpoint is documented.

- The [Services catalogue](services_screen.md) uses `GET /services` and `GET /services/category`. Guest reads, the virtual Information category and combined category/search filters passed development checks after the initial audit. Document Attestation and Visa Application now use public service details. Other generic details remain separate work.

## Catalogue and client integrations

Production uses the remote repositories below. The design examples are isolated in the test harness. The [local client tests](../test/catalogue_backend_test.dart) and [screen tests](../test/catalogue_routes_test.dart) use an in-memory HTTP adapter. The [opt-in development check](../test/catalogue_live_backend_test.dart) covers anonymous reads and one synthetic calculator quote. It excludes Timatic and client accounts.

| Priority | Feature | Postman routes and remaining work |
| --- | --- | --- |
| 2 | [Visa & Passport](../lib/features/visa/data/repositories/visa_repository_impl.dart) | Country codes from `GET /program-calculator/nationality`. `POST /timatic/document-check` uses traveller inputs for one direct holiday flight with a return ticket. The date-only form uses 08:00 UTC for both points. No live Timatic check has been run. Unknown provider formats show an unavailable result. |
| 3 | [Calculator](../lib/features/calculator/data/repositories/calculator_repository_impl.dart) | `GET /program-calculator/programs`, `GET /program-calculator/nationality` and `POST /program-calculator` with the programme, nationality, age and optional family members. The response supplies prices, breakdowns or an eligibility message. |
| 4 | [Citizenship](../lib/features/citizenship/data/repositories/citizenship_repository_impl.dart) | Resolve the service ID via `GET /services/citizenship-by-investment`, then use `GET /get-flag/{service_id}` for the programme list and details. The calculator requires a separate programme selection because the IDs differ. |
| 5 | [Real Estate](../lib/features/real_estate/data/repositories/real_estate_repository_impl.dart) | Paginated `GET /properties`, country filtering and `GET /properties/{slug}`. Missing currency is marked explicitly. No enquiry submission. |
| 6 | [My Applications](../lib/features/applications/data/repositories/applications_repository_impl.dart) | Signed-in Client profile, own records from `GET /applications` and membership-checked `GET /applications/{id}`. Staff-shaped data is rejected. Details include client tasks from `GET /whitepages/{id}`, requested uploads, replacement, downloads and read-only fees from `GET /payments`. Individual and family Visa and Attestation use `POST /service-form` after review. The signed-in dev check returned one application with no visible tasks, documents or fees. [Populated live checks remain open](applications_screens.md). |
| 7 | [Payments](../lib/features/payments/data/repositories/design_payments_repository.dart) | The Account payment list still needs integration. My Applications already reads `GET /payments` for individual applications. Checkout uses `POST /make-payment/{whitepagequestion_id}`, invoice PDF uses `GET /export/{invoice_whitepage_id}/invoice`. Postman flags missing ownership protection. Require backend authorization fixes and sandbox verification before enabling these actions. |

## Other unfinished actions

- **Account notifications** lack an inbox and an implemented [preference update](../lib/features/account/data/repositories/account_repository_impl.dart). Postman has `GET /notifications`, `GET /notifications/unread-count` and `GET /notifications/mark-as-read?notification_id=…`. The last request changes state. Confirm mobile push and preference handling separately.
- **Support contacts** use fixed phone and email details. WhatsApp and social links await official URLs in [Support configuration](support_screen.md).

## Remaining Services checks

Verify assigned services with a signed-in client. The newer Home reference allows optional bearer identity while the older collection describes session-only personalization. The two new detail pages use `GET /services/{slug}`. Application submission and uploads have simulated coverage. Live verification is pending.
