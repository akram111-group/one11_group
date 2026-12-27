# Project structure rules

Follow the architecture of the reference `mutant_biometrics` project.

- Keep feature code in `features/<feature>/data`, `domain`, and `presentation`.
- Use repositories to separate data sources from business logic.
- Register dependencies with Injectable and resolve them with GetIt.
- Use Bloc for feature state and AutoRoute for navigation.
- Group each Bloc with its event and state parts in `presentation/blocs/<name>/`.
- Register each event with a named handler. Inject the repository by name and fold results inside the feature Bloc. See `NewsDetailsBloc` for details and `NotificationsListBloc` for paging.
- Render feature-specific states using `BlocBuilder` or `BlocConsumer`. Dispatch typed events from the UI. Keep navigation, scrolling and localized feedback in widget listeners.
- Use HydratedBloc only for reusable public data. Scope storage keys by environment and revalidate restored content.
- Use `abstract class` or `sealed class` for factory-based Freezed 3 models.
- Generate serialization with `json_serializable`; JSON keys default to snake_case.
- Define form inputs with Freezed and Reactive Forms annotations.
- Read visible strings through `context.l10n`; update both English and Arabic ARBs.
- Reuse `core/theme` and `context.colors` / `context.textStyles` for styling.
- Use FlutterGen assets rather than repeating raw asset paths.
- Keep API configuration in per-environment Envied files; never copy reference project secrets.
- Regenerate through `scripts/generate.sh` after modifying generation inputs.

- Reuse `text_styles.dart`, `dimensions.dart`, `app_radius.dart`, and shared spacer widgets.
- Prefer `context.headline*`, `context.body*`, `context.headings`, and `context.body` over repeated inline typography.
- Add shared colors to `app_colors.dart`; component themes belong in `app_theme.dart`.
- Send language and appearance changes through `SettingsBloc`. It persists them using `AppSettings` and updates the app theme and locale.
- Keep both light and dark appearances and English/Arabic RTL working.
- Add platform permissions and service dependencies only when a feature requires them.

- Follow `docs/feature_implementation_guide.md` and use the safe feature scaffolder.
- Keep failures independent of localized UI; localize with FailureExt in presentation.
- Store session tokens only through TokenStorage and change sessions through AuthBloc.
- Scope shared API credentials to One11 hosts; map actual refresh contracts before adding retries.
- Keep screen-owned request/pagination blocs disposable and cancel feature stream subscriptions.
- Use the shared reactive controls and generated input ui-models for every form-backed field.
- Activate native services according to `docs/service_configuration.md`; request permissions from explicit user actions.

- Follow `docs/colors.md`: theme-aware colors come from typed `context.colors`.
- Keep literal paint fields and semantic roles in AppColors, with explicit values in both light/dark factories.
- AppColors extends ColorScheme; pass `context.colors` directly to Material APIs.
- Do not generate replacement color palettes from a seed or copy the reference app's colors.

- Follow `docs/design_tokens.md` for normalized typography, spacing and radii.
- Use existing context text styles/heading/body groups; shared field text uses `context.textStyles.input`.
- Do not copy scaled phone-shell dimensions, board labels or huge CSS pill radii into app layouts.
- Keep Arabic tracking neutral until the designer supplies Arabic typography specs.

- Follow the reference responsive sizing conventions: horizontal page padding uses
  `.w`, bounded inner-control padding uses `.wMin`, and vertical spacing uses
  `.hMax`. Keep native safe-area/keyboard insets in their measured logical units.
- Resolve font sizes centrally with `AppTypography.resolve` / `context.textStyles`
  (`.spMin`); screens must not override resolved sizes with raw `fontSize` numbers.
  Use `FontWeight.w700` and the other enum values for weight overrides.
- Keep `.gitkeep` only for empty scaffold folders; remove it when real source
  files are added to that folder.
