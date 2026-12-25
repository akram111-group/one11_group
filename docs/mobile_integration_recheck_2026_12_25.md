# Mobile design and API review

25 December 2026 · Development build · Payments excluded from findings

## Decision

Hold live acceptance. At 12:30 and 12:36 UAE time the dev hostname `app111.mutant.ae` failed DNS resolution. Local DNS, Google DNS and the authoritative nameserver returned `NXDOMAIN`. The Quick Access request stopped before HTTP. This affects every live screen using this base URL. The alternate domain was excluded. No credentials, files, appointments or forms were sent.

## Follow-up after the four fixes

All four reported failures were corrected and rechecked using simulated responses. The full Flutter suite passed 3,657 tests with two opt-in live tests skipped. Flutter analysis and the Git whitespace check passed. The original dev hostname still failed DNS resolution on the follow-up guest request. Live acceptance remains open.

| Area | Verified behavior |
| --- | --- |
| [Applications](../test/applications_screen_test.dart) | Refresh preserves a valid owner. A removed or renamed owner key resets to All and the selected status remains active. The original example now shows three applications. |
| [Community](../test/home_reference_flow_test.dart) | A failed signed-in lookup offers a localized retry. A successful retry restores Open community for a member. Pull-to-refresh updates both Quick Access and membership. |
| [Visa results](../test/visa_requirements_test.dart) | The default help action opens Visa Application details. A double tap issues one GET and Back returns to results. The user chooses a programme in the form because the country-code mapping is unconfirmed. |
| [Visa Information](../test/home_backend_flow_test.dart) | Search and Quick Access open the checker for `visa-information`. Unsupported server routes remain unavailable. |

The findings and test totals below describe the original review before these fixes. The backend still needs to confirm a stable applicant identifier to distinguish people with identical names.

## Application task follow-up

The [task response flow](applications_screens.md#responding-to-a-task) now handles text inputs and offered appointment times in English and Arabic. The simulated workflow covers review, edits, validation, access checks, submission and timeline refresh. No live answers or appointments were sent.

## Family application follow-up

[Visa and Document Attestation](applications_screens.md#individual-and-family-applications) now support individual and family intake. Simulated tests covered the indexed multipart fields, child-specific details, document assignment, member removal, cancellation, sign-out and switching application type. The full suite passed 3,675 tests and skipped two opt-in live checks. The dev service still failed DNS resolution.

## Four reproduced mobile issues

Each issue below failed an additional Flutter widget check with controlled data outside the regular suite. These are independent of the DNS outage. No app behavior was changed during the review.

| Priority | Area | Reproduction and observed result | Acceptance criterion |
| --- | --- | --- | --- |
| High | [Applications owner filter](../lib/features/applications/presentation/screens/applications_overview_screen.dart#L142) | Select an owner, then refresh with only three applications belonging to another owner. The owner label switches to All, yet the previous owner ID still filters the list to zero. | Clear a missing owner on successful refresh. Retain a valid status selection and show the matching count. Test both a removed and a renamed owner. |
| High | [Home membership](../lib/features/home/presentation/screens/home_overview_screen.dart#L383) | Start Home signed in as a member with the first browse request returning 503. The card offers Join the community. Missing membership data defaults to false. Pull-to-refresh only reloads services. | Show a neutral retry when membership is unknown. Reload both services and membership on refresh. Only show Join after a successful empty response or for a guest. |
| High | [Visa results](../lib/features/visa/presentation/screens/visa_requirements_screen.dart#L312) | Tap Help me apply for this visa on a populated result. The [normal route](../lib/features/visa/presentation/screens/visa_screen.dart#L55) supplies no callback and the button shows an unavailable message. The existing unit test supplies a callback. | Route to Visa Application, retaining the destination only when it has a verified mapping. Require review before submission. |
| Medium | [Home search](../lib/features/home/domain/entities/home_overview.dart#L50) | Return a service with slug `visa-information` in search and tap it. Home shows an unavailable message. [Services](../lib/features/services/presentation/screens/services_screen.dart#L88) already opens Visa for this slug. | Use the same supported destinations from Home search, Quick Access and Services. Keep unknown server routes untrusted. |

The owner key also uses the [display name](../lib/features/applications/data/repositories/applications_repository_impl.dart#L185). Equal names can merge unrelated applicants. Confirm the stable applicant identifier with the backend before changing this mapping.

## Verification evidence

| Check | Result |
| --- | --- |
| Standard Flutter suite | 3,652 passed. The two opt-in live tests were skipped. One test intentionally taps a disabled Safety Box button twice and logged a hit-test warning. |
| Additional compact-screen stress run | 20 existing application and appointment scenarios passed, including booking, rescheduling, document actions and both individual forms. Widget cases used 320 × 568 and doubled text. Submissions were simulated. |
| API inventory | 53 distinct non-payment method and path patterns across 15 feature areas matched the supplied 2,534-scenario Postman collection. This checks route coverage only. |
| Local Postman replay | 13 checks passed after accounting for the sample differences below. These include two checks for rejecting incompatible data. |
| Localization and bundled assets | 662 matching English and Arabic keys per language, zero blank values, 433 nonempty image and font assets, 354 SVG files parsed. |
| Analysis and whitespace | Final Flutter analysis reported no issues. The initial five lint messages came from a temporary diagnostic script, now archived. Git whitespace check passed. |

Visual review used local widget renders of Home, Account and Applications, including the Arabic dark Applications state. Home fixtures omit network artwork. The empty-state filter styling passed its pixel test. A complete device walkthrough with live images, roles and data remains outstanding.

## Integration coverage and limits

| Area | Current assessment |
| --- | --- |
| Authentication, Account, Safety Box | Existing tests cover login, signup, OTP, recovery, profile, biometrics, PIN and files. UAE Pass registration still uses a pending repository. Terms and Privacy can reach an unavailable message. The notification bell and preference update remain unfinished. |
| Home, Services, Community | Postman replay covered Quick Access, search, categories and joined membership. Some catalogue cards have no detail route. Assigned service visibility needs an account with a known assignment. Home statistics remain hardcoded by request. |
| News, Support, Suggestion | Saved articles, news categories and ticket lists parsed. Calendar and Support role lists match the supplied Home reference. Support attachments remain disabled and client replies are outside the documented staff comment permission. No live ticket or suggestion was sent. |
| Visa, Calculator, Citizenship, Real Estate | Replayed nationality options, programmes, property listings and matched citizenship data. Timatic results still need provider verification. Citizenship qualification and application actions offer an adviser flow. |
| Applications | The documented client wrapper, application detail and task example parsed. Individual Visa and Attestation have form flows. Family intake and non-file task responses remain incomplete. Populated live document transfers and receipts remain unverified. |
| Calendar and appointments | Saved calendar and detail examples parsed. Postman describes rescheduling as creating another pending request while keeping the original. UAE time is assumed. Verify with an authorized populated account and keep existing drafts unsent. |

### Two Postman sample differences

- The saved Client application list example contains staff-shaped rows. The written contract describes `data[0].applicationUsers`, consistent with the prior signed-in check. Mobile correctly rejected the flat sample and accepted the client wrapper. Request a corrected example from the backend team.
- The generic service example uses ID 6 and the programme example references service 49. Mobile rejected the mismatched pair. Replaying with matching IDs passed. This is a fixture pairing issue.

### Backend checks before release

The supplied Postman notes flag missing ownership checks for appointment details and changes, document replacement and task answers. They describe a public file download route for ordinary files. Ask the backend team to confirm server-side ownership enforcement and private document access. These are documented concerns, with no live access-control tests performed.

After DNS is restored, repeat the guest Home check, then authorized read-only checks with assigned services, a linked appointment, documents and submitted tasks. Keep real submissions separate from those reads.

## Local evidence

Logs in the workspace are stored under `tmp/` and are excluded from Git. See `recheck-all.log`, `recheck-analysis-final.log`, `recheck-extra.log`, `recheck-verified.log` and `recheck-visa.log`. Temporary probes are archived as `recheck_*_test.dart.txt`.
