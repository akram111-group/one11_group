# Final app review — 15 December 2026

Latest follow-up: [17 December screen review](app_review_2026_12_17.md).

Branch: `feature/design`. Main was not changed. No commit or push was made.

## Verdict

The implemented UI passes the tested layouts and native feature flows. The design
work can be committed as an incremental implementation. The app is not feature
complete or ready for a production release: the missing flows, content and live
integrations below remain necessary.

## Fresh verification

| Check | Result |
|---|---|
| Full unit/widget/behaviour regression | **3,033 passed**, zero failures |
| Samsung Galaxy A33 5G, Android 15 | **26/26 native feature flows passed** |
| iPhone 16 Pro simulator, iOS 18.6 | **26/26 native feature flows passed** |
| Static analysis | No issues |
| Formatting of changed/new Dart sources | 89 files checked; no changes needed |
| Android dev release-mode, ARM64 | Passed; APK 28.8 MB |
| English/Arabic translations | Same 462 message keys |
| Bundled artwork | No empty image/font files; PNG validation passed; all 353 SVGs parsed |
| Git whitespace checks | Passed |

Logs: `tmp/final-app-regression.log`, `tmp/final-app-analyze.log`,
`tmp/final-app-android.log`, `tmp/final-app-ios.log`,
`tmp/final-app-format.log`, `tmp/final-app-release-build-refreshed.log`.

The Android on-device runner reported all tests passed. Its combined host
screenshot export did not finish; fresh complete iPhone captures and the recent
targeted Android captures were used for visual review. Captures remain local in
`output/app-audit/`; visual comparison sheets are in `tmp/final-review-ios-*.png`.

An initial release build using `--no-pub` encountered a stale integration-test
plugin registration. The sequential build with Flutter's normal dependency
refresh passed. Generated plugin registrants were not manually edited.

The release build uses the repository's existing debug signing configuration;
this verifies release compilation, not store signing or distribution. No new
staging/production native build, physical iPhone test, live payment, real account
creation, application submission or message to another person was performed.

## Screen coverage

| Area | Verified behaviour | Still incomplete |
|---|---|---|
| Welcome | Automatic Home transition, background/resume, Back history | None found in the implemented introduction |
| Sign in | Mobile/email switching, validation, password visibility, keyboard and navigation | Live sign-in/UAE PASS, password recovery, verification |
| Signup and UAE PASS signup | Forms, date of birth, validation, country search, LTR credentials in both languages | Live registration, UAE PASS identity exchange and verification |
| Home | Search, shortcuts, cards, community dismissal, themes/language, scrolling | Attestation/Visa Application destinations, qualification workflow |
| Bottom navigation | All five selected states, centred larger Services control, safe areas and keyboard hiding | No new failures in tested states |
| Services | All 25 cards, category/query filters, search clearing and tab retention | 22 service destinations |
| Account | Guest/authenticated presentation, preferences, tab state and sign-out privacy | Live profile/preferences, security destinations and notification list |
| Personal details | Editing, birth date, photo validation and save/retry behaviour with fixtures | Real profile/photo upload API and verified contact changes |
| Safety Box | Introduction, dismissal, authentication handoff and PIN setup UI | Real PIN persistence, unlock, recovery, stored files and file actions |
| Suggestion/community | Fields, choice search, validation, busy/error/success with fixtures | Actual submissions/community membership APIs |
| Support | New-ticket form, attachment checks, office/history presentation and error handling | Live tickets, ticket details/replies, WhatsApp/social destinations |
| Calculator | All three steps, estimate state, Back/restart, counters and unsupported estimates | Real calculation/pricing service; current result is one exact Figma example |
| Visa | Passport/residency/destination search, optional residency, result and Back retention | Live verified requirements and production action destinations |
| News | Filters, articles, bookmark state, adviser handoff and return navigation | Live editorial content/actions where the real API is required |
| Applications | List/status/owner filters, details, progress and Fees handoff | Assigned forms, documents/uploads and task completion |
| Payments | List/filtering, paid/due presentation, detail totals and application handoff | Checkout, transfer receipts, payment result states and PDF export |
| Appointments | Calendar/List, date/month selection, retained state and empty/error paths | Booking, details, joining, cancellation and rescheduling |
| Citizenship | Landing, country search, sections, Antigua Overview/Steps/Documents and handoffs | Application/assessment forms and other country-specific content |
| Real Estate | Countries, query/filtering, list/detail/gallery and enquiry handoff | Additional approved listings/photos and live enquiry delivery |
| Settings | Language/theme controls, persistence and responsive layouts in the host suite | No new failures; native foundation checks were not repeated in this run |
| Shared foundation | Session guards, stale responses, logout privacy, request races, retry and environment selection | Real API endpoints and production integration verification |

The host matrices include narrow phones from 280 logical pixels, standard phones,
short landscape, tablets and wider layouts where applicable; English/Arabic,
light/dark and enlarged text up to 3×. Native checks cover one Android handset
and one iPhone simulator, not every possible device or OS configuration.

## Remaining work, ordered by importance

1. **Connect the actual backend.** Dev, staging and production still have
   placeholder API URLs. Sign-in/registration/UAE PASS, profile/PIN/preferences,
   support, suggestion and community repositories intentionally return
   unavailable responses. Fixture success does not establish live functionality.
2. **Finish the application journey.** Implement the agreed common mobile forms,
   qualification questions/results, document upload/review and submission result.
   Application Documents and assigned tasks currently have no complete workflow.
3. **Complete visible service destinations.** Only Citizenship, Real Estate and
   Visa Information have implemented destinations. The remaining 22 include
   Document Attestation, Visa Application, Residency by Investment, Immigration,
   Passport Renewal, Newborn/Post Citizenship, St Kitts Biometrics, Translation,
   Country Dictionary, Private Wealth and all 11 Legal service entries.
4. **Finish appointments and payments.** Add booking/details, available slots,
   join/location information and supported reschedule/cancel actions. Add actual
   payment/receipt handling, success/failure/cancel states and PDF export.
5. **Complete authentication/account destinations.** Forgot Password,
   verification/resend, Change Password and Delete Account are missing. Terms
   and Privacy links currently show an unavailable message and need approved
   destinations/content. Email/mobile changes still need their verification flow.
6. **Complete communication and vault flows.** Chat, notifications, support-ticket
   details/replies and Safety Box contents/unlock/file actions are missing.
   Official WhatsApp/social links remain unconfigured as previously agreed.
7. **Supply production content and business rules.** The calculator only returns
   the single supplied St Kitts reference scenario; other inputs correctly show
   an unavailable estimate. Visa requirements are bundled reference content, not
   a live IATA integration. CBI details outside Antigua and additional Real
   Estate listings/gallery photos still need approved data.
8. **Finish deployment inputs before release.** Configure real release signing,
   APNs/notification routing and verified deep-link destinations as applicable.
   The previous Firebase foundation checks are separate from this UI audit;
   push delivery was not retested here.

## Visual polish follow-up

The first three visual findings were addressed after this review; see
[visual_polish.md](visual_polish.md):

- Small muted/supporting text uses a darker existing Figma paint, with contrast
  above 4.5:1 on the tested surfaces.
- The user explicitly selected the Arabic font setup from `mutant_biometrics`.
  Its Nunito mapping, bundled files and weight declarations match One11; this
  is the same reference configuration and Arabic glyph fallback.
- Services' original illustrations now sit on light rounded image surfaces in
  dark mode, improving their rough pale edges without replacing the assets.

The requested complete Services redesign and alternative Home hero imagery
remain separate designer work. These were not replaced with an invented redesign.
See [designer_missing_designs.md](designer_missing_designs.md) for the design
handoff and [visual_polish.md](visual_polish.md) for the follow-up checks.

## Pre-commit cleanup

Added `/output/app-audit/` to `.gitignore`, keeping roughly 92 MB of local audit
captures out of the next commit. Source assets and existing design screenshots
were retained. No additional production UI change was needed during this final
run. The normal dev app was reopened on Samsung after testing.
