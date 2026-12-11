# Configuration comparison with mutant_biometrics

Compared against `/Users/macbookpro/Desktop/MutantProjects/mutant_biometrics` on
2026-12-06. The shared foundation is prepared for new One11 features.

| Area | One11 configuration |
| --- | --- |
| Architecture | Feature data/domain/presentation layers; Injectable, GetIt, Bloc, AutoRoute, Retrofit, Freezed/JSON, Reactive Forms |
| Environments | Existing dev/stg/prod native flavors and Envied files retained |
| Firebase | Existing One11 registrations retained; opt-in initialization, Crashlytics, lazy messaging and remote-config adapters |
| Language | English default, Arabic RTL, generated ARBs, saved selection, current EN/AR request headers |
| Fonts/theme | Figma Poppins/Inter fonts (Nunito retained for Arabic/legacy use), shared typography/spacing/radii, audited One11 gold/white/charcoal light/dark palette, shared component themes, light/dark/system selection |
| Settings | Routed screen linked from home, generated form input, saved language and appearance |
| Networking | 30-second connect/send/receive timeouts, scoped Bearer auth, status/error mapping, request cancellation support via Dio |
| Session | Secure storage, ordered mutations, restore/sign-in/sign-out, stale-401 protection, protected-route guard |
| Data | Generic response/pagination models, base repository, Either failures, backend-independent paginated result |
| Feature state | Latest-request-wins state, race-safe pagination, retry/refresh/loading/empty/error list widgets |
| Forms | Reusable reactive text/password/dropdown/check/date/file controls, localized standard/custom validation |
| UI | Shared action buttons, sheets/dialogs, cached images, snackbar navigation service |
| Native services | Media/files, external links, sharing, biometrics, package metadata, incoming links, push/remote config adapters |
| Platform setup | Android FragmentActivity/AppCompat/biometric/notification permissions and secure-backup setting; iOS usage strings/keychain; macOS network/file/keychain entitlements |
| Generation | Existing scripts plus safe feature-folder scaffolder; Dart language baseline aligned with reference generators |

See [feature implementation guide](feature_implementation_guide.md) for how to
build the next feature and [service configuration](service_configuration.md) for
service activation and deployment inputs.

Arabic glyphs currently use platform fallback. Backend refresh contracts, signing,
APNs, verified link hosts, feature-specific permissions/providers, and artwork
require actual One11 deployment inputs. Reference secrets and identity-specific
features are not transferred.

## Verification

- Clean regeneration succeeds with the aligned Dart language and pinned form dependencies.
- Flutter analysis reports no issues.
- All 28 automated tests pass: environment/Firebase selection, localized Settings UI,
  persistence/RTL/theme switching, secure-session ordering and corruption recovery,
  credential scoping, stale 401 protection, failure mapping, request races,
  pagination/refresh/retry, DTO parsing, and upload size limits.
- The feature scaffolder passes temporary-project checks for creation, duplicate
  protection, and invalid/path-traversal names.
- The dev Android APK build succeeds (`build/app/outputs/flutter-apk/app-dev-debug.apk`).
  Firebase plugins emit a Kotlin Gradle migration notice for future Flutter versions;
  the current development build completes successfully.
- The dev iOS Simulator build succeeds with the native service plugins and localized
  permission resources. This does not validate Apple distribution signing, APNs,
  actual biometric hardware, or real backend integration.

The reference-era generators still report an analyzer/SDK version warning during
generation; generated application code compiles under the aligned 3.12 language
baseline. Only intl_utils-generated translation implementations are excluded from
lint analysis because they emit untyped interpolation parameters; application
localization usage is analyzed and exercised by widget tests.

The color roles and exact Figma paint inventory are documented in [colors.md](colors.md).
