# App screen review — 17 December 2026

Branch: `feature/design`.

This report records the design revision reviewed on 17 December. Subsequent
work on `backend/auth` adds registration, sign-in and verification; those items
in the historical table below are superseded by `backend_registration.md` and
`backend_sign_in.md`. This UI audit does not validate those later changes.

Follow-up comprehensive regression and release compilation:
[strong_testing_2026_12_17.md](strong_testing_2026_12_17.md).

## Result

The implemented screens pass the tested responsive layouts and navigation
scenarios. The app still has incomplete destinations and live integrations;
passing UI tests does not make those features complete.

## Fixed during this review

1. **Personal Details email direction:** email input now stays left-to-right and
   left-aligned when the page is Arabic, matching the authentication forms.
2. **Personal Details phone input:** Arabic and Persian digits are converted to
   English digits before filtering. Previously those digits were discarded.
   Existing phone spacing, length limits and save validation are retained.
3. **Safety Box PIN input:** Arabic and Persian digits now normalize before the
   four-digit limit and confirmation checks. PINs remain masked.
4. **Suggestion phone input:** Arabic/Persian digits now normalize while
   preserving international prefixes and formatting. Previously an otherwise
   valid number prevented submission.
5. Corrected incorrect image dimensions in `citizenship_assets.md`; the original
   image files were unchanged.

Three new regression tests reproduced the contact/PIN/suggestion failures before
the fixes. All three pass in the complete suite after the fixes.

## Responsive checks

- Full suite: **3,045 tests passed**; initial unchanged baseline: 3,034 passed.
- Static analysis: **no issues found** after the fixes.
- Existing matrices cover narrow phones from 280 logical pixels, standard phones,
  short landscape, tablets and wide layouts. Feature matrices exercise English,
  Arabic, light/dark themes and enlarged text up to 3×.
- Added eight rotation tests covering the **same mounted app**, all five tabs,
  both languages/themes and 110%/200% text. These exercise **280 tab states**
  across 360×640, 640×360, 412×915, 915×412, 768×1024, 1024×768 and 430×932.
- Rotation checks include retained scroll state, top/bottom and landscape side
  insets, centered Services, labels inside the bar, and hiding/restoring the bar
  when keyboard insets change.
- Assets: 54 PNGs validated, 353 SVGs parsed, 25 non-empty font files; the 462
  English/Arabic translation keys match.

Logs: `tmp/review-dec17-final-tests.log`, `tmp/review-dec17-rotation.log`,
`tmp/review-dec17-input-before.log`, `tmp/review-dec17-analyze-final.log`.

All 26 native feature flows passed on iPhone 16 Pro Max / iOS 18.6, including
the corrected Arabic inputs. The first screenshot export ran out of disk space;
the later corrected run exported all 140 captures and exited successfully.
See the linked comprehensive regression report for that retry's evidence.
No physical Android device was available for this run.

## Figma comparison

Reviewed the current Screens page, including its 95 top-level frames, and fetched
fresh design contexts/screenshots for the main implemented screens and selected
dark variants. Repeated mockup variants and board annotations are not separate
mobile features. The main mockups use a 366.86×795.33 content viewport, normalized
to the app's 393×852 reference; the decorative phone shell is excluded.

English typography uses the source Poppins tokens and weights. Arabic retains
the user-approved `mutant_biometrics` font configuration and its platform glyph
fallback. The file still does not specify a complete Arabic typography system.

These previously approved differences are retained:

- Five tabs, with larger Services in the center, instead of Figma's separate
  floating grid button. Selected regular icons have a circular background, with
  their full labels outside it and no surrounding shadow.
- Readable supporting text and the improved dark Services illustration surfaces.
- Search on long selectors, responsive wrapping, real device safe areas and
  keyboard handling.
- Automatic Welcome → Home transition and calculator family limits of spouse 1,
  children 10 per group and parents 4.

The existing Services redesign and alternative Home hero concepts still need the
designer's updated frames. These requests are not treated as implemented designs.

## Screen coverage and remaining work

| Screen group | Implemented UI reviewed | Still to implement or connect |
|---|---|---|
| Welcome | Introduction and automatic Home transition | No new gap in the implemented introduction |
| Sign in / Create account / UAE PASS signup | Inputs, validation, date of birth, country selection, password visibility, navigation | Live authentication/UAE PASS, verification and recovery |
| Home | Hero, shortcuts, search, service cards, community entry | Qualification assessment; missing service destinations |
| Services | All 25 cards, categories and search | 22 destination flows listed below |
| Account | Guest/member states, preferences, sign-out and section navigation | Password change, account deletion, notification list, verified contact changes and actual biometric authentication |
| Personal Details | Photo/date/contact editor and fixture save/error paths | Profile API, upload API and verified contact changes |
| Safety Box | Introduction and PIN creation | PIN unlock/recovery, stored documents and file actions; real PIN persistence |
| Suggestion / Community | Forms, selectors and feedback | Real submission/join APIs |
| Support | Contact rows, new-ticket form and basic history adapter | Complete My Tickets journey, ticket details/replies and API; official WhatsApp/social links |
| Calculator | Programme, applicant, family and estimate UI | Real pricing/calculation API; current estimate is the supplied reference scenario |
| Visa | Country inputs, optional residency and requirements | Live verified requirements and final external action configuration |
| News | Listing, filters, article, bookmark and adviser handoff | Live editorial data/actions where applicable |
| Applications | List, owner/status filters, details/progress and Fees link | Application forms, requested documents, uploads, assigned tasks and submission |
| Payments | List, filters, invoice detail and breakdown | Checkout, bank transfer/receipt upload, result states and PDF export |
| Appointments | Calendar and List | Booking, appointment detail, join/location, reschedule and cancellation |
| Citizenship | Landing, country selector, Antigua Overview/Steps/Documents | Qualification/application forms; other country-specific content |
| Real Estate | Countries, Greek listings, filters, property detail/gallery and support handoff | Approved listings for other countries, remaining gallery photos and final enquiry delivery |
| Settings | Language/theme and persistence | Backend synchronization where required |

### Remaining Services destinations

Three catalogue destinations work: Citizenship by Investment, Real Estate and
Visa Information. The remaining **22** are:

- Visa Application; Residency by Investment; Immigration; Passport Renewal;
  Newborn Citizenship; Post Citizenship; St Kitts Biometrics.
- Document Attestation; Translation; Country Dictionary; Private Wealth.
- Corporate / M&A; Employment Law; Intellectual Property; Tax & Revenue;
  Dispute Resolution; Arbitration; Competition Law; Data Protection;
  Regulatory; Shipping & Maritime; Tech, Media & Telco.

Their catalogue cards exist; their destination pages are incomplete. Most do not
yet have complete destination designs in the inspected Figma file.

### Recommended implementation order

1. Complete authentication and account verification/recovery with the real APIs.
2. Build the shared service application forms, qualification questions/results,
   documents and submission journey. Follow the agreed passport-renewal form
   reference and confirmed mobile requirements.
3. Complete Document Attestation and remaining service destinations using the
   agreed shared layouts and service-specific content.
4. Finish appointment booking/details and payment/receipt flows.
5. Add existing realtime chat, notifications and support-ticket conversations.
6. Finish Safety Box contents/unlock, account security and production content.

Backend endpoint configuration, production signing, APNs/push routing and live
integration validation remain separate release work. Shipment/portal features
and the superseded Dynamic Chat proposal remain excluded from the mobile scope.

For the designer's missing-frame list, see
[designer_missing_designs.md](designer_missing_designs.md).
