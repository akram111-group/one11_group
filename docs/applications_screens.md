# Applications

[Figma section](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/-Updated--111-Group-App-UI-Improvement-4--Copy-?node-id=1106-4225) · [Applications list](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/-Updated--111-Group-App-UI-Improvement-4--Copy-?node-id=1106-4226) · [application details](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/-Updated--111-Group-App-UI-Improvement-4--Copy-?node-id=1106-4467)

The Applications tab contains a nested list/detail router, preserving the shared five-tab navigation. Status and owner filters combine locally and the count reflects visible results. Returning from details retains the filters and list position. Start a new application opens Services for service selection.

### Application status and Owner

Populated lists show only All, In progress, Action needed, Submitted and Completed in Figma order. Other API statuses retain their badges and appear under All. Selecting an owner keeps those tabs in place. The compact gray Owner dropdown keeps its label and shows the signed-in account or All. The app validates the account against the client row and each supplied `application_users.user_id`. Each card displays the applicant name separately. The list contains main applicants only. Family members lack a stable ID across applications. Gold indicates the selected status tab. Selecting All inside the owner picker removes only the owner restriction. A refresh clears a selection when it no longer exists anywhere in the returned records. This also covers reopened applications.

| API status | English label |
| --- | --- |
| `pending` | Submitted |
| `approved`, `underreview`, `inprogress` | In progress |
| `unapprove` | Not approved (All only, pending confirmation) |
| `completed` | Completed |
| Missing or unrecognized | Status unavailable |

Action needed requires a separate action flag and descriptions in the list response. Until the API supplies these, the tab explains that the summary is unavailable and omits the count. Filtering makes no extra detail or task calls. Only `unapprove` applications display a status comment.

The production repository checks the signed-in Client profile against the owner of the nested `GET /applications` response. It checks membership again before `GET /applications/{id}`. The UI displays the public application reference and keeps the numeric ID for routing. Submission dates are date-only values. The app does not infer progress, office or fees. The Figma examples are test fixtures.

Guests never request personal application data. Session changes dispose requests and rendered private data; late responses cannot reappear after sign out. Details routes require an authenticated session. Loading, empty, error, retry and pull-to-refresh states are included.

Documents shows filenames, review states and comments from the selected application's detail response. Family arrays are matched by the requested numeric ID. The app drops deleted and unrelated documents and keeps transfer URLs and storage paths out of the display.

### Application details

The card and progress timeline are read-only. Documents and Fees open the existing application-specific panels. The shared navigation keeps Services in the centre. The screen omits family switching, appointment management, exports, deletion requests, courier controls and task forms. The integrations are retained separately for future designs and tested in isolation.

The timeline uses `GET /whitepages/{id}` for stages released to this client. It resolves programme forms for each page, then groups pages by `stage_no` in ascending order. Tasks retain their original page IDs and element order. Descriptions come from `en_extra_information` and `ar_extra_information`. It omits deleted, unrelated, payment, invoice and proposal pages. An unavailable task list leaves the application and its documents readable.

A stage receives a check mark only when all visible pages meet the answer and approval rules. Shared stages with a proposal stay unmarked until the website's proposal selection rules are confirmed. The app does not guess the current stage, future stages, processing times, completion dates, assigned office, office location or collection date. Meeting venues and courier dates serve different purposes.

### Standalone task component for future designs

The standalone component supports **Answer question** on an `input` task or **Choose a time** on an `appointment` task. Select tasks show the options supplied by the API. Before submission, the app checks that the selected answer is still available. The app offers these actions for explicitly unanswered pending questions and rejected questions. An element of type `text` is an instruction. The client reviews the answer or meeting and can edit it before sending. Only the selected task is submitted.

The app pairs `optional_date_1` through `optional_date_3` with the matching times, skips invalid, duplicate and elapsed options, and uses the UAE office time convention. Video calls use `virtual`. Office visits use `physical` with the supplied `appointment_location`. Both send a pending request through the task endpoint. They do not also call the standalone booking API.

Before sending, the app fetches the owned application and released tasks again. Changed prompts, withdrawn slots and expired sessions prevent a write. The [answer service](../lib/features/applications/data/repositories/application_task_answers.dart) uses multipart `POST /submit-answer/{stageId}` with `whitepagequestion_ids[0]`, `answer[0]`, `address[0]`, `date[0]` and `time[0]`. Text answers include all three empty scheduling fields. A 422 lets the client correct the draft. An uncertain write blocks another attempt in the same answer session. The backend must enforce ownership and prevent duplicates across sessions and devices.

The [client tests](../test/application_client_test.dart) use simulated responses. Confirm the meeting time zone, office address field and acknowledgement with a populated authorized development application before live acceptance. A real task submission can notify staff and create an appointment.

### Programme forms and progress

On released nonfinancial stages, `GET /forms/{form}/questions/{stage}` supplies the form fields. The app checks the form, application, question and stage before presenting a saved answer state. A missing or mismatched response leaves the rest of the timeline available. File fields use the Documents panel. Text and select answers remain available only in the standalone task component. Each `POST /programms-forms-answers` submits one field. The app expects HTTP 201 with a matching pending answer. Check the backend's access controls before release, since Postman describes these form routes as public.

Ordinary questions count as complete when answered. File requests also require approval. Rejected and original-required tasks stay open. Passport OCR and unsupported attachment locations remain on the website.

### Documents and forms

Documents supports downloads from verified application paths through `GET /download-file`. The client omits bearer credentials and accepts at most one signed HTTPS storage redirect. It rechecks ownership and the current document or task before transfer. Pending or rejected documents allow replacement through `POST /applications/change-document-status/{id}`. Transfer link replacement remains outside the current design. Open file requests use `POST /submit-answer/{stageId}`. Uploads require confirmation. Supported files are PDF, JPEG and PNG up to 10 MB each.

### Individual and family applications

In Services, choose Visa Application or Document Attestation, then **Start application**. The signed-in Client form defaults to **Individual**. Choose **Family** to add one or more people. Each saved member stays in the local draft until final submission. Cancelling an edit keeps the previous entry, and switching to Individual excludes all family data from the request.

- Visa uses the main applicant’s destination and questionnaire. Each additional person has a first name, last name, date of birth and relationship. The adult check applies to the primary applicant.
- Document Attestation selects the family package automatically. The main applicant and each member can attach their own files or provide an HTTPS WeTransfer link. The app accepts links on `we.tl`, `wetransfer.com` and `www.wetransfer.com` without opening them. The app reads the per-file limit from `GET /service-form/upload-limits`, with a 10 MB fallback and a 30 MB combined mobile limit across the form.
- Both forms support spouse, child, parent and sibling. Only children have a gender choice. The request uses `app_type=family`, `numFamilyMembers` excluding the primary applicant and consecutive `familyMember0…` keys. Removing a member reindexes the remaining people and their attachments together.

The [application client tests](../test/application_client_test.dart) use simulated multipart submissions. Live family acceptance still needs a development account and authorized test records.

A final review precedes `POST /service-form`. Success requires an application reference and refreshes the list. An ambiguous result locks this form against repeat submission. Only a validation rejection allows correction after sending.

Fees rechecks the signed-in client and application link before loading `GET /payments`. The panel only includes submitted payment stages for this exact application and questions belonging to those stages. It shows server amounts, currency, payment state and due date when available. It never calculates a balance. Fees remains read-only. Both panels support English and Arabic. The design fixture can still preview Payments in the Account tab.

Original Figma SVG exports live in `assets/icons/svg/applications/`. Typography resolves through the centralized tokens and existing font families. Spacing uses shared responsive extensions. Cards grow for wrapping text; fact rows and action buttons stack on narrow screens or large text. Safe-area and navigation clearance use the shell's supplied padding.

Checks: responsive widget matrix covers 320px phones, standard and large phones, landscape and tablet, English/Arabic, light/dark and text scale 1/1.5/2. Interaction checks cover combined filters, counts, selected details, back navigation, guest access and late responses after sign out. Native preview uses in-memory test authentication, never real customer credentials.

## Backend verification

The [repository checks](../test/catalogue_backend_test.dart) and [screen checks](../test/catalogue_routes_test.dart) use synthetic responses for populated documents and fees, ownership, family filtering, empty states and retry. The signed-in dev check returned one application and no visible documents or fees for that application. Positive live verification needs an application with attached documents and submitted payment stages.

To include application reads in the [opt-in signed-in check](backend_home.md), add `--dart-define=RUN_SIGNED_APPLICATION_READS=true` alongside `--dart-define=RUN_SIGNED_HOME_READS=true`. The check uses the first linked application and logs counts only.
