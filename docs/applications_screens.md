# Applications

Figma: `65:28725` (list), `66:29195` (details), file `6P42Tv6IjXyov7F36NPMnS`.

The Applications tab contains a nested list/detail router, preserving the shared five-tab navigation. Status and owner filters combine locally and the count reflects visible results. Returning from details retains the filters and list position. Start new application opens Services for service selection.

The production repository checks the signed-in Client profile against the owner of the nested `GET /applications` response. It checks membership again before `GET /applications/{id}`. The UI displays the public application reference and keeps the numeric ID for routing. Submission dates are date-only values. The app does not infer progress, office or fees. The Figma examples are test fixtures.

Guests never request personal application data. Session changes dispose requests and rendered private data; late responses cannot reappear after sign out. Details routes require an authenticated session. Loading, empty, error, retry and pull-to-refresh states are included.

Documents shows filenames, review states and comments from the selected application's detail response. Family arrays are matched by the requested numeric ID. The app drops deleted and unrelated documents and keeps transfer URLs and storage paths out of the display.

The timeline uses `GET /whitepages/{id}` for stages released to this client. It orders stages by stage number and tasks by element number. It omits deleted, unrelated, payment, invoice and proposal stages. An unavailable task list leaves the application and its documents readable.

### Responding to a task

A signed-in client can open **Answer question** on an `input` task or **Choose a time** on an `appointment` task. The app offers these actions for explicitly unanswered pending questions and rejected questions. An element of type `text` is an instruction. The client reviews the answer or meeting and can edit it before sending. Only the selected task is submitted.

The app pairs `optional_date_1` through `optional_date_3` with the matching times, skips invalid, duplicate and elapsed options, and uses the UAE office time convention. Video calls use `virtual`. Office visits use `physical` with the supplied `appointment_location`. Both send a pending request through the task endpoint. They do not also call the standalone booking API.

Before sending, the app fetches the owned application and released tasks again. Changed prompts, withdrawn slots and expired sessions prevent a write. The [answer service](../lib/features/applications/data/repositories/application_task_answers.dart) uses multipart `POST /submit-answer/{stageId}` with `whitepagequestion_ids[0]`, `answer[0]`, `address[0]`, `date[0]` and `time[0]`. Text answers include all three empty scheduling fields. A 422 lets the client correct the draft. An uncertain write refreshes the timeline and blocks another attempt at that task in the current detail view. The backend must enforce ownership and prevent duplicates across sessions and devices.

The [client tests](../test/application_client_test.dart) use simulated responses. Confirm the meeting time zone, office address field and acknowledgement with a populated authorized development application before live acceptance. A real task submission can notify staff and create an appointment.

### Documents and forms

Documents supports downloads from verified application paths through `GET /download-file`. The client omits bearer credentials and accepts at most one signed HTTPS storage redirect. It rechecks ownership and the current document or task before transfer. Pending or rejected documents allow replacement through `POST /applications/change-document-status/{id}`. Open file requests use `POST /submit-answer/{stageId}`. Uploads require confirmation. Supported files are PDF, JPEG and PNG up to 10 MB each.

### Individual and family applications

In Services, choose Visa Application or Document Attestation, then **Start application**. The signed-in Client form defaults to **Individual**. Choose **Family** to add one or more people. Each saved member stays in the local draft until final submission. Cancelling an edit keeps the previous entry, and switching to Individual excludes all family data from the request.

- Visa uses the main applicant’s destination and questionnaire. Each additional person has a first name, last name, date of birth and relationship. The adult check applies to the primary applicant.
- Document Attestation selects the family package automatically. The applicant attaches their own files. Each member has separate files or an HTTPS WeTransfer link. The app accepts links on `we.tl`, `wetransfer.com` and `www.wetransfer.com` without opening them. The existing 10 MB per file and 30 MB combined limits apply across the form.
- Both forms support spouse, child, parent and sibling. Only children have a gender choice. The request uses `app_type=family`, `numFamilyMembers` excluding the primary applicant and consecutive `familyMember0…` keys. Removing a member reindexes the remaining people and their attachments together.

The [application client tests](../test/application_client_test.dart) use simulated multipart submissions. Live family acceptance still needs a development account and authorized test records.

A final review precedes `POST /service-form`. Success requires an application reference and refreshes the list. An ambiguous result locks this form against repeat submission. Only a validation rejection allows correction after sending.

Fees rechecks the signed-in client and application link before loading `GET /payments`. The panel only includes submitted payment stages for this exact application and questions belonging to those stages. It shows server amounts, currency, payment state and due date when available. It never calculates a balance. Fees remains read-only. Both panels support English and Arabic. The design fixture can still preview Payments in the Account tab.

Original Figma SVG exports live in `assets/icons/svg/applications/`. Typography resolves through the centralized tokens and existing font families. Spacing uses shared responsive extensions. Cards grow for wrapping text; fact rows and action buttons stack on narrow screens or large text. Safe-area and navigation clearance use the shell's supplied padding.

Checks: responsive widget matrix covers 320px phones, standard and large phones, landscape and tablet, English/Arabic, light/dark and text scale 1/1.5/2. Interaction checks cover combined filters, counts, selected details, back navigation, guest access and late responses after sign out. Native preview uses in-memory test authentication, never real customer credentials.

## Backend verification

The [repository checks](../test/catalogue_backend_test.dart) and [screen checks](../test/catalogue_routes_test.dart) use synthetic responses for populated documents and fees, ownership, family filtering, empty states and retry. The signed-in dev check returned one application and no visible documents or fees for that application. Positive live verification needs an application with attached documents and submitted payment stages.

To include application reads in the [opt-in signed-in check](backend_home.md), add `--dart-define=RUN_SIGNED_APPLICATION_READS=true` alongside `--dart-define=RUN_SIGNED_HOME_READS=true`. The check uses the first linked application and logs counts only.
