# App design and responsive audit

Latest follow-up: [17 December screen review](app_review_2026_12_17.md).

Latest complete pre-commit findings: [final_app_review.md](final_app_review.md).
The results below record the earlier implementation audit and its follow-ups.

Reviewed 15 December 2026 on `feature/design`. Main was not changed; nothing was committed or pushed during this audit.

## Result

The implemented UI passes the tested responsive and navigation scenarios. This is UI verification, not confirmation that the app is ready for production: several destinations still need designs and the live APIs have not been integrated.

The current Figma Screens page was inventoried and the supplied screen/component links were resolved to their enclosing frames where necessary. Original assets, shared Poppins typography, English/Arabic localisation, theme roles, scrolling, safe areas and navigation were checked. The approved five-tab navigation and previous Home refinements supersede their original Figma compositions. Fixed Figma artwork is not a pixel-identical specification for every phone, tablet, text size or native system bar.

## Fixes made

1. **Welcome now opens Home automatically after three seconds**, as requested during the audit. The timer pauses while the app is inactive or another route covers the introduction, restarts on return, and is disposed when leaving. Home replaces Welcome, so Back does not reopen the introduction.
2. **Short landscape navigation no longer obscures controls.** The bar uses more compact spacing while preserving scaled labels, the larger central Services control and all five destinations. Short landscape content gets a real viewport above the bar. This resolves the six previously reported Services/Appointments failures.
3. **Samsung text wrapping was refined without reducing the user's font scale.** The physical phone uses 110% text. Narrow navigation receives more horizontal room; Home shortcuts measure their labels and wrap as complete controls when necessary. Enlarged-text Services grids use fewer columns instead of splitting the last letter of a word onto another line. Reference-size layouts retain their original geometry.
4. **Calculator cover photos stay aligned across each row.** When one card title wraps or another description is shorter, only the text area centres within the available height; the photograph stays at the top. Spouse/children/parents limits remain 1 / 10 each / 4.
5. **Audit tests were corrected.** An old native calculator test pressed Continue five times through the three-step flow. The aggregate runner now prepares Android's screenshot surface per test, including the older authentication tests originally written for iOS. These harness failures were not app UI failures.

### Follow-up: bottom navigation height

After the user reported that the Android bar looked too tall, its stacked vertical padding was reduced. The original Figma bar is approximately 66 logical pixels at the 393-wide reference size; the approved five-tab version now stays below 72 pixels at reference and Samsung/110% text sizes while retaining the 44-unit central Services control. Larger accessibility text can still expand the bar. Device safe-area spacing remains outside the pill. All 341 focused Home/Services/Appointments checks pass (`tmp/navbar-height-tests.log`); all four native navigation flows also pass on the reconnected Samsung (`tmp/navbar-height-android.log`). Fresh captures confirm the shorter pill and one-line labels at 110% text. Static analysis reports no issues (`tmp/navbar-height-analyze.log`).

### Follow-up: selected-tab appearance

**Current approved appearance:** a 40-unit circular background behind the selected regular icon, with the label outside it. No bar shadow, pressed fill or ripple. Services retains its larger central gold control. The prior capsule/flat-only iterations below are historical. The final version passes all 146 Home checks, static analysis, and all four Samsung native navigation flows (`tmp/navbar-circle-tests.log`, `tmp/navbar-circle-analyze.log`, `tmp/navbar-circle-android.log`). Fresh Appointments captures confirm the circle stays behind the icon and clear of its full label.

The full-tab fill made the selection grow with label width. Selection now uses an equal-sized capsule behind each regular icon, separate from its label. Only the active label is bold. Services retains its larger gold circle and gains a dark outline when selected. This preserves the compact bar height and shared icon alignment. All 341 focused checks pass, including selection of every tab at the Samsung's 110% text setting; static analysis is clean (`tmp/navbar-selection-tests.log`, `tmp/navbar-selection-analyze.log`). All four native navigation flows pass (`tmp/navbar-selection-android.log`). All five selected states were captured and visually reviewed in English/light and Arabic/dark on Samsung; comparison: `tmp/navbar-selection-contact-sheet.png`.

Final user refinement: the icon capsules, touch ripple/pressed fill and outer bar shadow were removed. Regular selected tabs now use foreground colour and bold text with no surrounding shape; the larger central Services control is retained. This supersedes the capsule styling above. All 146 Home checks pass and static analysis is clean (`tmp/navbar-flat-tests.log`, `tmp/navbar-flat-analyze.log`). Home (including every selected tab in both language/theme modes), Services and Applications passed natively. The first Appointments test encountered a router startup race in its fixture setup; mounting the initial router before replacing the stack resolved it, and the separate Appointments rerun passed (`tmp/navbar-flat-android.log`, `tmp/navbar-flat-appointments-android.log`). The fresh native Appointments capture confirms no background or shadow around its label.

## Devices and coverage

- Physical Samsung Galaxy A33 5G (SM-A336E), Android 15, original 110% system text setting retained.
- iPhone 16 Pro simulator, iOS 18.6.
- Host layout matrices cover narrow phones from 280 logical pixels, standard/large phones, short landscape at 568×320, tablets and wider layouts up to 1366×1024 where applicable.
- Every implemented feature's layout matrix now includes the common small-phone and short-landscape cases, English/Arabic, and enlarged text up to 3×. Both themes are exercised by the feature matrices; Welcome keeps its source gold appearance.
- Keyboard behaviour, back navigation, independent tab state, search/filtering, form validation, date selection, counter limits, retry/failure, stale responses, guest access and sign-out privacy are covered by the existing functional tests.

## Implemented screens reviewed

| Area | Screen coverage | Main Figma anchors |
|---|---|---|
| Introduction/auth | Welcome; mobile/email Sign in; Create account; UAE PASS signup | `31:6377`, `27:5177`, `27:5490`, `28:5971` |
| Home/catalogue | Home, search, shortcuts, service cards, complete Services categories | `46:10641`, `48:11258` |
| Account | Profile/settings; personal details; Safety Box PIN creation | `63:27271`, `61:26353`, `61:26749` |
| Sheets/support | Safety Box introduction; suggestion; community; Support form/history adapter | `23:4072`, `41:8841`, `69:30807`, `70:31214` |
| Calculator | Programme, applicant, household, estimate and unsupported-estimate state | `36:7020`, `39:7319`, `39:7650`, `40:8320` |
| Visa | Selection, optional residency and requirements result | `45:9539`, `45:9230` |
| News | Listing, country filters, article, saved state and adviser handoff | `49:11779`, `49:12013` |
| Applications | List, status/owner filters, details/progress and Fees handoff | `65:28725`, `66:29195` |
| Payments | List/filtering, invoice details, paid/due presentation | `64:27887`, `64:28225` |
| Appointments | Calendar, day selection, month changes and Upcoming/Past List | `67:29737`, `67:30164` |
| Citizenship | Landing, country picker, Antigua Overview/Steps/Documents | `53:13009`, `52:12732`, `56:14277`, `56:14509`, `56:15674`, `56:16232` |
| Real Estate | Country browser, filtered property listing, details/gallery and enquiry handoff | `60:23404`, `60:24449`, `61:25583`, `61:25821` |

## Test evidence

- Full regression: **2,992 passing tests**, no failures after the additional size/text matrices and navigation fixes. Log: `tmp/app-audit-final-tests.log`.
- The subsequently added calculator photo-alignment regression and its complete 68-test feature matrix also pass: `tmp/app-audit-calculator-alignment.log`. Together these represent **2,993 distinct passing automated checks**; the new case was verified in the targeted run rather than another full-suite run.
- Navigation/Home/Services/Appointments focused verification: 341 passing checks, including the actual Samsung-width/110% label case: `tmp/app-audit-navigation-final.log`.
- Extra small-screen coverage: 1,305 checks passed: `tmp/app-audit-small-screens.log`.
- Static analysis: no issues, `tmp/app-audit-analyze.log`.
- All 26 native feature flows passed on Samsung across the main run and the authentication rerun. The four initial failures were Android screenshot preparation in the audit runner; their corrected rerun passed. Logs: `tmp/app-audit-android.log`, `tmp/app-audit-android-auth.log`.
- All 26 native feature flows were exercised on iPhone. The main run passed 25; the corrected three-step calculator test then passed separately. Logs: `tmp/app-audit-ios.log`, `tmp/app-audit-ios-calculator.log`.
- Samsung Home/Services/Applications/Appointments passed again after the final navigation inset refinement: all four flows passed after reconnecting the phone (`tmp/app-audit-android-navigation.log`). The selected Appointments label also fits on one line in the fresh native capture. Calculator cards passed separately on both platforms after their alignment refinement (`tmp/app-audit-android-calculator.log`, `tmp/app-audit-ios-calculator-cards.log`).
- Fresh native captures: `output/app-audit/android/` and `output/app-audit/ios/`. Older authentication tests include an iOS label in their test descriptions; the Android driver normalises screenshot filenames to their actual platform.
- No empty bundled image/SVG/font files were found. English and Arabic contain the same 460 message keys. Feature widgets use shared resolved font tokens; no temporary Figma asset URLs are used by the app.

The Mac initially ran out of disk space during a full-suite compilation, and its Android emulator could not start. That interrupted run is not counted as a pass. After space became available, the complete host suite was rerun with reduced concurrency, and the connected Samsung was used for native Android checks.

## Still incomplete

Subsequent device-system-bar work is recorded in [system_bars.md](system_bars.md),
including the updated 2,995-check regression and native Android/iOS evidence.

- Real login/registration/OTP/UAE PASS, authenticated profile changes, support/community submissions and other pending repositories require their actual backend contracts. Test fixtures do not prove live service delivery.
- Application and qualification forms still require access to the designated website reference and approved mobile adaptation. Application document tasks/uploads, booking/detail flows, payment/receipt execution, chat/notifications and Safety Box contents need their missing designs/contracts.
- CBI countries other than Antigua and Real Estate countries without supplied listings need approved content/API data. Extra property gallery photos were not supplied; unrelated images are not substituted.
- Remaining catalogue services, including Document Attestation, still need their destination designs. The requested complete Services redesign and Home hero alternatives remain designer work, not part of this implementation audit.
- Some source secondary text has low contrast, and Arabic typography/layouts still need designer approval. Native rendering, system chrome, larger text wrapping and approved responsive adaptations prevent a blanket claim of 100% pixel equality on all possible devices.

See [designer_missing_designs.md](designer_missing_designs.md) for the detailed design handoff. No live payment, real application submission or message to another person was performed during these tests.
