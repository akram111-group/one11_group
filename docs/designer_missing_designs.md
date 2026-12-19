# Design handoff: missing screens and states

Reviewed 15 December 2026 against the current Figma file, both pages (Thumbnail and Screens), the mobile scope reference, and implemented navigation. This is a design coverage review, not a backend readiness assessment. Items below were not found as complete destination screens in the inspected file. Some already have temporary or shared UI in the app; that does not make them designer-approved.

Figma: https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement

## Priority 1 — complete the main client journeys

| Area | Please provide |
|---|---|
| Sign-in and account verification | Email/mobile verification code screen; resend, expired/incorrect code and success states. Forgot password → verification → new password → confirmation. Show UAE PASS cancelled/failed and return-to-app states using shared feedback patterns. Login and registration screens already exist. |
| Service application forms | Confirm the mobile flow based on the existing passport-renewal website reference: country/service selection, individual/family selection, applicant/dependant details, passport capture/upload, extracted-data review/correction, remaining service-specific fields, review, submission success with application number. Provide save/resume presentation if supported. Reuse a common form layout; identify country/service differences rather than drawing every repeated field again. |
| Application documents and assigned tasks | Documents list and statuses, requested/missing documents, upload/source selection, progress, preview/download, replacement/reupload, failed/rejected file feedback. Show how the client opens and completes an assigned form or action from application details. |
| Payments | Bank-transfer instructions → receipt upload → awaiting review → accepted/rejected receipt. For services using online payment, provide checkout entry/return, processing, success, failure and cancellation. Payment list and invoice detail already exist. Keep bank transfer and online payment flows distinct. |
| Appointments | Booking flow with service, meeting type/location, date and available time, review and confirmation. Appointment detail with join/location information; reschedule/cancel and confirmation states where supported. Calendar and List already exist. |
| Client chat/inbox | Mobile conversation list and conversation screen for the team's existing realtime chat; message composition, attachment presentation where supported, sending/failure/retry, and unread state. Define the entry from an application. Adapt the existing chat rather than redesigning the superseded Dynamic Chat proposal. |
| Qualification assessment | The questions and answer controls for Start assessment / Check if you qualify / 2-minute qualification check, back/progress, results and next action. Confirm whether these buttons share one flow. The calculator is already designed and should not be mistaken for this assessment. |

## Priority 2 — finish the remaining visible destinations

| Area | Please provide |
|---|---|
| Safety Box | PIN unlock, incorrect PIN/recovery, empty/populated vault, document upload, file detail and delete confirmation. Show storage-full/upgrade states if Phase 2 subscriptions are in the release. The promotional sheet and PIN creation screen already exist. |
| Notifications | Notification list, unread/read appearance, empty state and destinations after tapping. Notification preference choices if the Account row opens a settings page. Define whether this is also the client inbox or a separate destination. |
| Account security and contact changes | Change password, verified email/mobile change, account deletion confirmation and completion. Define the Face ID/Android biometric enable/denied states. Personal details and Safety Box PIN screens already exist. Use standard native permission dialogs where appropriate. |
| Support tickets | My tickets list, ticket details, status and replies, submission confirmation and attachment states. The New ticket form exists; a ticket conversation design was not found. Confirm whether complaints use this existing flow or need a distinct entry. |
| Remaining service destinations | Provide one reusable service-detail layout with overview, procedure/requirements and the correct action. Map the Services cards to application, appointment or enquiry flows. CBI, Visa Information and Real Estate have designs; they should not be recreated. Clarify Residency by Investment, Document Attestation, Passport Renewal and the other catalogue destinations. Only create unique layouts where the service needs them. |
| Real Estate enquiry | Define where Ask about this property leads: existing Support, contact action or a dedicated enquiry form. Country selection, listing and property details already exist. A new screen is needed only if the agreed action requires it. |

## Priority 3 — complete the shared design handoff

- Approve common loading, empty, no-results, offline/error/retry, disabled/submitting and success patterns. Define file-upload progress/failure and form validation once for reuse.
- Provide representative Arabic/RTL layouts for forms, navigation, dates, mixed Arabic/English values and long labels. The inspected screens use English; app RTL adaptations are not a substitute for designer approval.
- Complete missing dark variants and keep the same rows/actions in both themes. In particular, the dark Account frame includes Payment methods while the inspected light Account frame does not. Confirm whether saved payment methods belong in scope before designing that destination.
- Update Figma navigation to the approved five-tab bar, with Services larger in the centre. Many current frames still show the separate floating grid button. Include active/inactive states and bottom safe-area clearance.
- Show narrow-phone/large-text behaviour and keyboard-visible form examples. Specify how tabs, cards and fixed bottom actions adapt without hiding content.
- Link entry buttons to their intended destination in the prototype, including close/back, cancel and success paths. A labelled flow map is sufficient where a destination reuses an existing screen.

## Existing reference and content clarifications

- Figma node [56:16444](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=56-16444) already directs application forms to https://111-passport-renewal-new-project.vercel.app/. Obtain access and confirm the mobile adaptation before requesting a fresh visual concept. Its authenticated forms were not inspectable without a test login.
- CBI includes full Antigua & Barbuda Overview, Steps and Documents. Other country-specific facts, requirements and steps need approved content; they can reuse these layouts. This is primarily a content/business handoff, not a request for four new visual systems.
- Confirm form fields, payment rules, assessment outcomes, booking rules and storage limits with the product/backend owners. The designer should illustrate agreed behaviour rather than invent these rules.
- Shipment tracking and portal administration are excluded from this mobile design request. Do not reinstate the old Dynamic Chat proposal.

## Checked existing designs

- Welcome, sign-in, normal sign-up and UAE PASS sign-up.
- Home and service catalogue, calculator steps/results, visa inputs/results and news list/article.
- CBI landing, country picker and Antigua Overview/Steps/Documents.
- Real Estate country selection, listing and details.
- Account, personal details and Safety Box PIN creation.
- Payment list/details, application list/details and appointment Calendar/List.
- Safety Box introduction, suggestion/community modals and Support new-ticket form.

## Useful source anchors

- [Account, light](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=63-27271) and [Account, dark](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=70-32990).
- [Application details — Documents / Fees](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=66-29195).
- [Payment detail — Pay](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=64-28225).
- [Appointments — Book](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=67-29737).
- [Support — My tickets](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=70-31214).
- [Safety Box introduction](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=23-4332) and [PIN creation](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=61-26749).
