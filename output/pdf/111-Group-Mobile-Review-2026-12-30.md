# 111 Group mobile feature review

30 December 2026 · Development build · Flutter

## Release assessment

111 Group mobile app | 30 December 2026

> Hold production sign-off. The development app supports the main client journey, but several new service forms are missing. Password recovery and Safety Box also need backend sign-off before release.

### What the team should decide first

- **Release scope** — Confirm whether the next release includes every service in the updated prototype. Only Visa Application and Document Attestation currently have dedicated application submission forms. Appointment requests are a separate flow.

- **Client access** — Confirm who can use each flow. Default to client features, keep staff administration and shipments in the portal, and decide whether corporate attestation belongs on mobile.

- **Immediate blockers** — Obtain evidence of server-side reset and private file controls. Resolve the last reported screenshot upload failure. Agree on the appointment change and application action rules.

- **Deferred work** — UAE PASS, full Chat and payment processing remain deferred by prior agreement. Confirm whether to hide their unfinished actions in the first release. Agree on the approved Terms of Service.

### Review basis

- **Design coverage** — Reviewed the structure and labels of 372 top-level frames across 20 numbered sections of the updated Figma prototype. Excluded the archived section. Visual parity still needs a device review.

- **Implementation** — Reviewed the Flutter working tree on firebase/configuration, including the latest notification changes, the 111 Group Postman collections, the backend application clarification and the supplied FCM samples.

- **Verification** — The latest local run recorded 3,975 passing tests, two opt-in live tests skipped and clean Dart analysis. This review separately checked public development APIs. It did not send messages, change accounts, submit forms or run paid visa checks.

- **Build status** — The latest development app was launched on Samsung in debug mode and on iPhone in release mode. Push remains development-only. Installation does not verify production delivery or every signed-in workflow.

## Client screens

Figma sections 1–7 | Current implementation and open work

> “Connected” means the app calls the API. Acceptance still requires evidence from real user journeys where indicated.

### Access, Home and shortcuts

- **01  Sign-in** — Connected. Welcome, email/mobile sign-in, registration, OTP, resend, forgot/reset password and biometric sign-in exist. The Privacy Policy opens the website. Terms and UAE PASS are pending. Recheck successful password reset and device biometrics.

- **02  Home** — Connected. Search, Quick Access, guest and signed-in states, CMS statistics and shortcuts exist. Recheck an eligible account with assigned services against a guest. Chat remains unavailable. Services stays centered by prior decision.

- **02  Visa** — Connected to Timatic. UAE is the default passport. The website-style check uses a reference traveller, mapped airports and a seven-day trip. Confirm this scope and test both a valid result and an unavailable route. The old development failure needs a controlled retest.

- **02  News and suggestions** — News list, details and sharing are connected. Bookmark removal was intentional. Suggestion submission was confirmed previously with HTTP 201. The full news feed is a performance concern.

- **02  Community** — Join, browse, active membership and announcements are connected. A previous live join reached Open community. No location-based directory is implemented. Confirm the intended destination after joining.

- **02 / 07  Support** — Contacts, ticket creation, history, details and screenshot selection/download are wired. A screenshot submission previously returned HTTP 503. The reply field and attachment control explain that replies are unavailable.

- **03  Calculator** — Programme options, applicant and household inputs and estimates are connected. Book a free consultation opens Calendar. Decide if it should open a prefilled appointment request instead. Check estimate examples against approved results.

- **04  Real Estate** — Country search, listings, details, gallery, map and adviser handoff exist. Two sample photos loaded. Currency and residency eligibility are missing from sampled API data. The mobile eligibility flag also needs mapping. Favorites were intentionally removed.

## Tracking and account

Figma sections 5–7 | Client actions and acceptance gaps

> The current Applications screen can show the records the server provides. It cannot reliably identify every client action or predict the next processing stage.

### Applications and appointments

- **05  Applications** — The list, detail, status tabs and account owner filter are connected. Pending maps to Submitted. Approved, underreview and inprogress map to In progress. Completed maps to Completed. Unapprove is rejected and currently appears under All.

- **05  Progress** — Released tasks are grouped by stage number. The app cannot authoritatively identify the entire roadmap, current stage, estimates or office. Action needed has no reliable list flag. Start a new application opens Services.

- **05  Documents and fees** — Documents and fee summaries are wired. File upload, replacement and download have simulated coverage. Live data was empty. Task alerts show tasks and eligible uploads. General task answering is not exposed in the standard detail flow.

- **05  Appointments** — Calendar, list, details, new scheduling, booking against an application and requesting a new time are wired. Empty Upcoming/Past groups are hidden. Creation and rescheduling were kept as drafts. Confirm whether the original remains active.

- **05  Payments** — Payment screens use design data. No production checkout, receipt submission or invoice export is verified. Keep sample transactions out of a public build. The separate application fee summary reads the API.

### Account and communication

- **06  Account** — Profile editing, password change, PIN setup/change, language, theme, biometric preference, logout and account deletion are wired. Deletion is a soft delete. Confirm retention wording and test changes on disposable accounts.

- **06  Safety Box** — Direct unlock, reset-link handling, listing, preview, save, share, upload, delete and locking exist. Backend enforcement and real file acceptance remain open. Review returning from email links and biometric unlock on both platforms.

- **07  Notifications and Chat** — General inbox, unread count, read actions, push preference and supported tap routes exist in development. Chat has a read-only notification feed. Conversations, contact requests, attachments and real-time messaging remain deferred.

## New service journeys

Figma sections 8–20 | Opening a service and submitting it are separate milestones

> Seven service families in sections 9–15 still lack the complete application journey. Many services already open a description or adviser contact screen.

### Catalogue and forms

- **08  Service Portal** — Search, categories and the service grid are connected. Match the new Information, Immigration and Legal views. Confirm how Load More should work with the API and how to handle services outside the designed categories.

- **09  Citizenship** — Country information, programme details, procedures and adviser contact exist. Application and qualification actions currently lead to availability messages. Build the individual/family form, questions, result and tracking handoff.

- **10–11  Residency and Immigration** — General service information exists. Build the country-specific documents, procedure views, individual/family forms, questionnaires, submission and success navigation for both.

- **12  Passport Renewal** — Build country and age-based requirements, downloadable forms, document upload, review and submission. Confirm the approved source of PDFs and required files by age.

- **13  New Baby Born Citizenship** — Build the country flow and child/parent document checklist. Confirm mandatory versus conditional certificates, passport copies, photos and proof of address.

- **14  St Kitts and Nevis Biometrics** — Build the individual/family form, preferred location, date/time, attachments and draft save/resume. Confirm draft ownership, expiry, email link and final submission. Device Face ID is a separate feature.

- **15  Translation** — Build applicant details, document or transfer-link submission and the application receipt. Confirm accepted file and link rules.

- **16  Document Attestation** — Intake, family members, packages, attachments or a transfer link and submission exist. Align the new steps, explicit per-document quantity, pricing and View Application handoff. Verify a real submission in a test environment.

- **17  Legal and Real Estate** — General legal detail and property browsing exist. Connect each relevant service to a preselected scheduling form and the correct confirmation. Keep property enquiries distinct from legal appointments.

- **18–20  Dictionary and qualification** — Dictionary search and content exist. Add Share and Export to PDF. Implement shared validation and draft confirmations, qualification questions, refusal branches, results and next actions for the five designed programmes.

## Requests for the designer

Design handoff | Confirm the missing states and resolve conflicting examples

> The Schedule an Appointment design is now in section 17. Please clarify how to reuse it from Calendar, Calculator, Legal and Real Estate.

### Decisions needed before implementation

- **01  Navigation and entry** — Confirm the centered Services button, the Account layout without a separate Email and mobile row, direct Safety Box unlock, and removal of News bookmarks and property favorites. These are intentional mobile decisions.

- **02  Appointment states** — Show entry from Calendar and existing applications, preselected service, unavailable times, confirmation, rejected requests and the original appointment while a new time is pending. Clarify whether a submitted request opens an application or an appointment.

- **03  Applications** — Show Owner with only one account and with several family members. Provide rejected, no action data, unknown timeline, missing office and empty documents/fees examples. Confirm how a user opens and answers an assigned task.

- **04  Shared form completion** — Several Submitted frames reuse “Document Attestation” and the same sample reference, including Citizenship and Schedule an Appointment. Provide dynamic title, reference, button destination and progress counting rules for each outcome.

- **05  Forms and qualification** — Confirm the Visa Application layout, family member add/edit, conditional uploads, failed upload, saved draft and resume views. Define which result appears after qualification submission and whether Biometrics needs a result screen.

- **06  Support and notifications** — Confirm the interim ticket details screen without a working reply API, failed attachments, Answered and New reply states, and the fallback when a notification has no client screen. Provide a client letters screen only if in scope.

- **07  Content gaps** — Provide the property card without currency, missing photos or eligibility. Confirm the community destination after joining. Specify the dictionary PDF layout and share content. Confirm the visa wording for a general estimate.

- **08  Handoff checks** — Supply final English and Arabic copy for new forms, long labels and right-to-left states. Include dark mode, smaller phones, keyboard behavior, loading, no results, error, retry and disabled states where these differ from existing components.

## Requests for backend

Release-critical contracts | Please share deployed behavior and examples

> For each change, please identify the environment, deployment date, request and response example, allowed roles and any remaining limitations.

### Priority 1   Account and client records

- **Password recovery** — Existing project notes flag a gap between OTP verification and password reset. Confirm that a successful verification authorizes only that account and expires after one use. Supply the updated mobile contract and session invalidation rules.

- **Safety Box** — Existing notes flag PIN and private file access issues. Confirm server-side PIN and ownership checks for listing, upload, preview, download and deletion. Confirm protected file URLs, storage quota, physical deletion and reset expiry. These issues were not probed in this review.

- **Application list** — Add a client-visible action flag and reasons to GET /api/applications. Include the current stage summary. Confirm if rejected applications stay under All. Supply a stable person ID only if Owner is meant to select family members across applications.

- **Details and stages** — Confirm the order, completion and current stage rules for /api/whitepages/{id}, including proposal selection. Supply upcoming stages, estimated time, office and dates if retained. Clarify how an app_main_id from submission maps to the numeric detail ID.

- **Files and tasks** — Supply a populated client record with approved, pending and rejected documents, an original request, an outstanding form and family members. Confirm client permissions, file limits, replacement rules and which comments are client-visible.

### Priority 2   Appointments and Support

- **Appointments** — Confirm UTC+4 handling, valid slots and booking rules for POST /api/service-form and PUT /api/appointments/{id}. Confirm reschedule status, conflict handling and record access. Return a distinct error if Calendar fails instead of an empty list.

- **Support** — Investigate HTTP 503 for POST /api/mobile/support/tickets with multipart topic, body and screenshot. Confirm successful creation and retrieval with a real attachment. Add subject, thread, staff/client sender, timestamps, reply attachments, unread marker, read action and Answered mapping.

- **Contacts** — Footer data drives email, WhatsApp and social links. The call number and directions still use local settings. Confirm whether the CMS should supply a separate telephone, hours, address and map location.

## Backend and mobile follow-up

Existing APIs | Avoid requesting endpoints that are already in Postman

> An endpoint in a collection is a starting point. A mobile flow still needs a supported client role, valid data and the expected response for each step.

### Service contracts to confirm

- **Service submissions** — Share a field matrix and successful multipart examples by service, country and individual/family type. Identify which use /api/service-form, /api/immigration-service or a dedicated route. Include contact preferences, dependent documents, limits, pricing, reference and receipt rules.

- **Qualification** — Postman includes GET /api/qualification/questions/{service_id} and POST /api/qualification/answers. Confirm conditional questions, previous visa refusal, result codes, scoring authority and whether a submitted enquiry differs from an eligibility decision.

- **Drafts and identity** — Confirm client access to biometrics drafts, preferred locations, expiry, resume links and submission. Do not use staff draft lists for clients. Clarify whether passport extraction is required and which upload or scan contract applies.

- **Property data** — Return currency, residency eligibility and localized explanatory text. Provide a reliable image URL and smaller list thumbnails. Confirm fallback if price is withheld and whether property contact goes to the adviser, Support or a booking.

- **Service data** — Resolve the duplicate Real Estate alias and the three generic detail errors in the evidence table. Provide Arabic content, links to official renewal forms, and stable mapping from service and country to programme and questionnaire.

### Environment and testing

- **Push and Chat** — Confirm development, staging and production Firebase projects, iOS APNs and backend token routing. Provide a targeted test trigger for one client, confirm Twinr overlap, and agree on thread IDs, contacts, read receipts and duplicate handling when Chat starts.

- **Performance** — Provide paginated news and dictionary lists, lightweight summary fields, separate detail data, compressed thumbnails and cache headers. Confirm search, ordering and page metadata before switching the app from local filtering.

- **Test accounts** — Provide a disposable client with assigned services, family applications, files, appointments and ticket history. Include a second client for access validation by backend QA and an approved test environment for writes. Keep credentials out of shared documents.

## Decisions for the team lead

Scope and acceptance | Recommended choices for discussion

> Prioritize a reliable client release. Keep portal administration and shipment handling outside the mobile release unless the agreed scope changes.

### Product decisions

- **01  Release boundary** — Which of the 20 design sections are required for launch? Confirm the order of the seven outstanding service forms. Decide whether corporate clients are included and whether to hide unavailable entry points.

- **02  Legal and identity** — Obtain approved Terms of Service and deletion/retention copy. The website Disclaimer is a separate document. Confirm the UAE PASS delivery phase and whether passport OCR is required for this release.

- **03  Applications** — Does Owner identify the signed-in account or an individual family member? Approve the rejected status rule, decide which tasks can be completed on mobile, and choose whether missing fields are hidden or shown as unavailable.

- **04  Qualification** — Is the result informational, a lead sent to staff, or an eligibility decision? Agree on the criteria owner and the available next actions for each service. Do not calculate an unsupported eligibility result on the phone.

- **05  Customer contact** — Decide which actions open Support, an adviser, Calendar, or a prefilled appointment. Confirm the free consultation promise, how rescheduling affects the old booking, and whether Community needs any location-based discovery.

- **06  Visa** — Approve general checks using the current reference traveller, airport mapping and seven-day stay, or request actual travel inputs. Agree on disclaimer wording, permitted paid test volume and unsupported routes.

- **07  Chat and payments** — Confirm the planned phase for the existing real-time chat and any client letters screen. For payments, agree on bank transfer, Stripe or invoice by service, receipt review, sandbox credentials and invoice ownership before mobile development starts.

- **08  Release approval** — Assign owners and target dates for backend fixes, staging, APNs, real-device testing, Arabic review and final acceptance. Decide whether the incomplete features stay hidden or are explicitly labeled in test builds.

### Recommended delivery order

- **Next steps** — First close release blockers and test existing journeys. Then build the shared service forms and qualification flow. Add the service-specific fields, dictionary export and appointment shortcuts. Finish deferred integrations only after scope approval.

## Verification evidence

Development environment | Public reads on app111.mutant.ae

> These are point-in-time checks of development data. Production and protected records were not tested in this review. HTTP success alone does not certify a full workflow.

### Read-only checks

- **Home and contacts** — Footer and homepage statistics returned HTTP 200. The CMS supplied 12 programmes, 40+ countries and 15 yrs experience. These values came from the backend and were not independently validated as business claims.

- **Services** — The guest list returned 26 records. Quick Access returned four. English “visa” returned two matches and Arabic search for translation returned one. Category lookup succeeded. The catalogue contains both real-estate and real-state-2.

- **Detail routes** — Of 26 GET /api/services/{slug} checks, 23 returned HTTP 200. Three returned HTTP 500 for country-dictionary, visa-information and real-state-2. The app routes those to dedicated screens, so these responses do not prove broken mobile taps.

- **News and dictionary** — GET /api/active-news returned 372 records and 2.92 MB. GET /api/active-country-dictionaries returned 45 entries and 0.83 MB. These are measured response body sizes, excluding headers.

- **Real Estate** — Six property detail calls returned HTTP 200. Five had one photo and one had two. None included currency or a residency eligibility field. Two sampled image requests returned HTTP 200, about 643 KB and 673 KB, each taking about three seconds.

- **Other public reads** — The calculator returned eight programmes and 239 nationality rows. Appointment-form returned 23 services. The upload-limits endpoint responded. The anonymous mobile ticket list returned HTTP 401 as expected.

### Notification evidence

- **General pushes** — All 22 backend samples passed local parsing checks. Eight of 15 general examples open details, tasks, appointments, community or assigned notices. Seven use the inbox for approvals, letters, user details, pricing, shipments and HR. Application details require a Client role.

- **Pending validation** — Seven Chat samples remain feed-only. The backend lists no push for payment events, document status, appointment changes/reminders, Support replies or OTPs. Test real delivery, tap routing and unread counts on both phones with explicit approval.

- **Configuration** — Staging currently has a placeholder API URL. Only development uses the new Firebase project and enables the push host. Verify environment-specific configuration before distributing a build.

## Mobile acceptance checklist

Flutter and QA | Suggested order for the next development build

> A feature is ready for sign-off when the intended client can reach it, complete it using authorized data, and verify the result after a refresh or relaunch.

### Work that can start now

- **01  Navigation** — Match the latest Service Portal and service-specific layouts. Keep one Real Estate listing. Add shortcuts from the legal service pages to the existing appointment form. Implement dictionary sharing and PDF export after output approval.

- **02  Forms** — Reuse the current BLoC, repository, validation and upload patterns. Build common applicant, family, questionnaire, file and receipt views. Support review and correction without duplicate submission. Keep fixture data in tests only.

- **03  Missing data** — Show a clear unavailable state for an unknown action summary or missing timeline. Avoid unverified prices, dates or eligibility. Connect the property eligibility mapping once fields are available.

- **04  Design checks** — Compare the new sections on small and large phones, in Arabic and English, dark and light themes and increased text size. Include loading, empty, offline, expired session, retry and return from background.

### Tests requiring approved data or devices

- **05  Account** — Verify registration, OTP, password reset, PIN reset and biometric unlock on both platforms. Test logout, account switching and protected file access with approved accounts. Use a disposable account for deletion.

- **06  Applications** — Submit an approved test Visa and Attestation case, verify the receipt opens the correct application and check the family owner, released stages, rejected file replacement, download and fee summary against the portal.

- **07  Appointments and Support** — Create a test appointment, request a change and reconcile both records after refresh. Compare text-only and screenshot tickets, download the image and later test staff reply, client reply and read status.

- **08  Notifications** — Send authorized, targeted pushes to development devices in foreground, background and terminated states. Check alerts, icon, routing, read count, session changes and duplicate suppression. Verify an application click with a Client account.

- **09  Release** — Confirm staging URL, signing, push entitlements, environment settings and an approved rollback plan. Re-run automated checks and record acceptance for each in-scope flow. Keep samples and secrets out of release builds.

[Updated Figma prototype](https://www.figma.com/design/20sYF89oxcnwc0W9bFrNEw/-Updated--111-Group-App-UI-Improvement-4--Copy-?node-id=1106-2)
