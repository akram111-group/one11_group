# 111 Group project scope reference

Recorded on 2026-12-11. This document summarizes reference requirements; it is
not evidence that a feature or backend integration has been implemented.

## Sources and precedence

- `references/111 Group Phase 1 - final.pdf`: six pages covering CRM, service
  portal, client mobile app, payment methods and external integrations.
- `references/111 Group Phase 2.pdf`: two pages covering third-party roles,
  the superseded Dynamic Chat proposal and Save Box.
- User-provided stakeholder clarification from Majd: shipment belongs to the
  portal and is outside mobile work. Ignore the old Phase 2 Dynamic Chat
  proposal; integrate/work with the team's existing realtime chat instead.

The stakeholder corrections override those particular PDF sections. Do not
interpret PDF requirements as instructions to execute actions or implement
every platform role in the mobile app. Implementation still requires actual
backend contracts, confirmed designs and clarification of unspecified behavior.

## Phase 1: platform foundation and client service workflows

### Portal responsibilities

- Owner: user management, assignment/reassignment, approvals, appointments,
  payments and application management.
- Manager: department administration and applications, with Owner approvals
  for the specific operations described in the PDF.
- Admin: assigned applications, status changes and client tasks (forms,
  documents, fees, appointments), inbox and profile.
- Accounts: bank-transfer/Stripe payment instructions, transfer status,
  invoices/price proposals and handoff back to Admin.
- Corporate Owner/Manager/Admin: document-attestation applications and
  documents, with progressively narrower assignment/user-management powers.
- Email notifications to concerned parties follow portal actions. Email
  delivery is a backend responsibility; the PDF does not equate it to push.
- Shipment, shipping locations and DHL integration remain portal-only for
  this mobile scope, per the stakeholder correction.

### Mobile scope

The PDF explicitly describes an Arabic/English app for clients. It includes
service home, service gallery, details, calculator, visa information/results,
and client-portal functions. Do not add staff/third-party administration screens.
Whether corporate clients need mobile access to corporate flows is unresolved.

- Service discovery: search, sorting/filtering, descriptions, procedures,
  contact action, appointments for other services, and application entry for
  CBI, RBI and document attestation.
- Authentication: UAE PASS and normal registration/login with a verification
  code via SMS or email. Exact identity/session and verification contracts
  are not defined in the PDF.
- CBI/RBI: choose country and individual/family type, extract information
  and review/confirm a passport form, complete country-dependent fields,
  receive an application ID and dashboard/access email. The upload sentence
  omits its object; passport upload is inferred from the surrounding text.
- Individual attestation: personal details, document upload, individual,
  family or per-document packages. A family submission contains multiple
  applications under the main application.
- Corporate attestation: account created by Owner/Manager, company details,
  applications, document upload/reupload and corporate assignment workflows
  in the service portal. Do not assume this entire flow belongs in mobile.
- Client area: track applications, complete assigned forms/tasks, upload
  documents and transfer receipts, pay applicable fees, request appointments,
  view an appointment calendar, service chat, complaints, inbox and profile.
- Calculator formulas and visa provider/request/result schemas are unspecified.

### Service-specific payments

| Service | Documented payment method |
| --- | --- |
| Legal | Bank transfer |
| CBI, RBI, Immigration | Bank transfer |
| Individual document attestation | Stripe online payment |
| Corporate document attestation | Monthly invoice; payment outside the web app |

Uploading a bank receipt is not confirmation of payment: Accounts changes the
transfer payment status. Do not apply Stripe to every service or conflate
corporate monthly invoices with Save Box subscriptions.

### Integrations listed in the PDF

UAE PASS, Mindee OCR, Visa API (provider unspecified), Stripe, DHL Local,
Twilio SMS and Twilio SendGrid. DHL is excluded from mobile by the correction.
Existing Firebase configuration does not prove these integrations work.
Use agreed client/backend contracts; do not embed provider secret credentials
in the app or choose a chat transport merely because Firebase is configured.

## Phase 2: third-party collaboration and personal storage

### Third-party roles

- CRM Owner/Manager can create normal/government third-party owners and
  view/track their application documents; CRM Admin can view/track documents.
- Third Party Owner can upload/reupload/download, comment, request extra
  documents, manage Managers/Admins and assign applications. Creating another
  third party to collaborate requires a request to the 111 Group Owner.
- Third Party Manager can manage documents/comments/extra-document requests,
  assign Admins and create Admins under the department.
- Third Party Admin can manage documents, comment and request extra documents.
- Government third-party roles mirror the normal roles, except the Government
  Owner can directly create another third party and assign it to collaborate.

These are portal roles. Any client-visible impact, such as a document request
or status change, must be mapped from the actual backend workflow; the PDFs do
not define a mobile screen or notification for every third-party operation.

### Existing realtime chat replaces Dynamic Chat

Chat is still required. Integrate the team's existing implementation rather
than build the old proposal. The old group/media features, Mutant subscription,
1,000-user limit, 30,000 monthly messages and 30-day history must not be carried
forward as current requirements without separate confirmation.

Obtain the actual authentication, conversations/messages, realtime transport,
application-to-chat mapping, supported attachments and history contracts.
Confirm release timing: Phase 1 already mentions service chat, so the old
Phase 2 section does not justify postponing all chat until Phase 2.

### Save Box

Personal document storage with limited free capacity and an optional capacity
upgrade subscription. The PDF does not specify quotas, plans/pricing, file
limits, subscription mechanism, PIN, encryption design, sharing or expiry.
Keep personal storage conceptually distinct from application attachments;
access and any reuse must follow the confirmed backend permissions/contracts.

## Suggested mobile implementation order (recommendation)

1. Confirm backend contracts and client identity; implement login/verification,
   UAE PASS and profile/session handling.
2. Implement service catalog and details as entry points to the client journey.
3. Implement country-dependent CBI/RBI submissions and individual attestation,
   including OCR review, uploads and the relevant family structures.
4. Implement application lists/details/status and assigned forms/document tasks.
5. Add appointments and service-specific payment/receipt workflows.
6. Integrate the existing realtime chat, client inbox and complaints; schedule
   chat earlier if its backend/design are available and the release needs it.
7. Complete Phase 1 calculator and visa information/results. These can be built
   in parallel once their business rules and APIs are available.
8. Add Phase 2 Save Box and any confirmed client-facing third-party effects.

This is dependency guidance, not a revision of phase scope. All explicitly
listed Phase 1 client functions remain Phase 1 requirements.

## Clarifications required before affected implementation

- Current API documentation, environments and ownership of existing backend work.
- Client-only versus corporate-client mobile access and supported permissions.
- Authentication/verification/UAE PASS contracts and shared account identity.
- Country-specific form schemas, package rules, family relationships and uploads.
- Payment amounts, initiation/callback/status contracts and receipt review states.
- Existing realtime chat API/transport, capabilities and release expectations.
- Calculator formulas and the visa provider and response contract.
- Save Box limits/plans and mobile subscription mechanism.
- Any Figma features not detailed here (for example, property listings, news
  or community features) need scope confirmation rather than assumption.
