# My Applications test report

24 December 2026 · Development API · iPhone 16 Pro simulator · iOS 18.6

**Release finding.** Account → Payments shows sample invoices to a signed-in client. The simulator displayed the same invoice number, description and amount defined in [DesignPaymentsRepository](../lib/features/payments/data/repositories/design_payments_repository.dart). This account had one application and zero submitted invoice stages. Remove the design binding from the customer build or hide this entry until it uses authorized invoice data. The Fees panel in My Applications is connected separately and correctly showed no fees.

## Results

| Workflow | Verified | Remaining work |
| --- | --- | --- |
| Documents | The owned detail returned HTTP 200 with zero document rows. The app reported zero. English and Arabic tests displayed populated filenames, review states and comments, filtered deleted and unrelated records, and hid paths and signed links. | Verify populated results with a dev application that has documents. |
| Fees | The authenticated payment list returned HTTP 200 with zero stages for this application. The app reported zero fees. Local tests checked stage ownership, status, exact currency amounts, missing balances, malformed responses, retry and sign-out. | Compare a populated live fee and balance with an authorized test record. |
| Progress | The signed-in app loaded the task endpoint successfully with zero matching stages. Simulated stages checked order, approved and pending tasks, and filtering by application and visibility. | Compare with a client that has released tasks. |
| Document upload and download | Simulated PDF download, save, replacement and task upload passed, including explicit confirmation, ownership and session checks. | The native iOS picker opened and canceled cleanly. Selecting and saving a real test file still need verification. |
| New application | The simulator opened both forms and loaded the Canada Visa questionnaire. Simulated individual Visa and Attestation forms covered incomplete input, review, editing, multipart submission and receipt. Validation, duplicate taps and ambiguous success responses were tested. | A live submission can create a staff-visible record and trigger email. It was excluded from the read-only check. |
| Pay fees and download invoices | The separate invoice list API returned HTTP 200 and zero submitted invoice stages for the application. Automated tests confirmed that Pay and PDF display pending-service messages. | Replace example invoices, connect checkout and invoice export, and verify with a sandbox transaction and its authorized PDF. |

The supplied backend reference identifies missing ownership checks on some document, task, payment and invoice routes. Confirm server authorization before release. No access-control probing was performed.

## Test scope

The [signed-in check](../integration_test/application_workflow_live_test.dart) accepts only authenticated GET requests to an allowlist on the development API, requires a Client-only profile, disables redirects and selects the first linked application after verifying ownership. The task read cross-checks the timeline. The invoice read is diagnostic. The test logs counts and status codes only.

The [workflow tests](../test/application_workflow_test.dart) and [client scenarios](../test/application_client_test.dart) use synthetic data and in-memory file selection and saving. All nine new client scenarios passed. The full Flutter suite passed 3,643 tests and skipped two opt-in checks. Static analysis found no issues. The signed-in read test passed separately.

No live application was created, no live file was transferred and no payment was initiated. The two appointment drafts remain unsent.

## Reproduction

Run the local workflow tests from the project root.

```sh
flutter test --no-pub test/application_client_test.dart test/application_workflow_test.dart test/applications_screen_test.dart test/catalogue_backend_test.dart test/catalogue_routes_test.dart test/payments_screen_test.dart test/service_detail_test.dart
```

For the signed-in read check, use an iOS simulator with an existing development Client session.

```sh
flutter test --no-pub integration_test/application_workflow_live_test.dart --flavor dev --dart-define=RUN_APPLICATION_WORKFLOW_READS=true -d <simulator-id>
```
