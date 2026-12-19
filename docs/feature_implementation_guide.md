# Building a One11 feature

The shared foundation follows `mutant_biometrics` while keeping One11 configuration
and business contracts separate. `settings` is a working example of a routed screen,
generated form input, shared controls, persistence, and localization.

## Create the feature structure

```sh
dart run scripts/create_feature.dart maintenance_requests
```

The script creates the data/domain/presentation folders and refuses to overwrite
an existing feature. It does not invent endpoints, payloads, or routes.

| Layer | Responsibility | Shared building blocks |
| --- | --- | --- |
| data/models | Freezed request/response DTOs with JSON factories | BaseResponse, BasePaginationResponse, PaginationModel |
| data/datasources/remote | Retrofit client injected with the configured Dio | language headers, timeouts, AuthInterceptor |
| data/datasources/local | Feature cache/local storage | SharedPreferences for non-sensitive settings, TokenStorage for session tokens |
| data/repositories | Map DTOs to domain objects and failures | BaseRepositoryImpl.request / localRequest, Either<Failure, T> |
| domain/entities | Feature values independent of Flutter/API JSON | PaginatedResult<T> |
| domain/repositories | Contracts consumed by feature blocs | BaseRepository conventions |
| presentation/blocs | Screen/request state and orchestration | RequestCubit<T>, PaginationCubit<T>, AuthCubit |
| presentation/ui-models | Freezed + Reactive Forms inputs | SettingsInput is a working generated example |
| presentation/widgets | Cards, rows, dialogs, sheets, form controls | shared buttons, fields, date/file pickers, dropdowns, state widgets |
| presentation/screens | Route, bloc lifecycle, layout, and listeners | AutoRoute, RequestBuilder, PaginationListView |

## API and repository conventions

Register Retrofit clients and repositories through Injectable. Extend
`BaseRepositoryImpl` in the data repository; wrap remote calls with `request(() =>
remote.fetch(...))` to obtain `Either<Failure, T>`. Convert backend pagination to
`PaginatedResult(items: ..., nextPage: ...)`; `nextPage: null` means completion.
The `PaginationModel` envelope uses `page`, `limit`, `total`, and `total_pages`.
Change the DTO for a different backend contract instead of changing UI pagination.

Known HTTP, connection, timeout, cancellation, and malformed JSON failures are
mapped centrally. Show `failure.localizedMessage(context)` in UI. Programming
errors remain visible to tests/Crashlytics. Do not put BuildContext or navigation
inside repositories. Requests are attempted directly; device connectivity status
is not treated as proof that the API is reachable.

Dio supplies 30-second connect/send/receive timeouts and the current EN/AR language
header. Per-request `CancelToken` and options can be passed through Retrofit when
needed. `RequestCubit` prevents stale results updating a screen; it does not cancel
the underlying network operation. Dispose screen-owned blocs with BlocProvider.
Use lazy singletons only for genuinely shared state and register a disposal method.

## Session and protected routes

After a real login, map its response to `SessionTokens` and call:

```dart
await getIt<AuthCubit>().signIn(tokens);
```

`TokenStorage` serializes secure reads/writes. SharedPreferences never holds tokens.
`AuthInterceptor` adds stored Bearer credentials only under the configured API
origin and base path. Use `Options(extra: {AuthInterceptor.skipAuth: true})` for a
public request and `requiresAuth: true` when a missing/expired token should reject
before contacting the API. Explicit caller-supplied Authorization remains the
caller's responsibility; do not forward it to arbitrary hosts.

A matching HTTP 401 expires the session. HTTP 403 preserves it. An older 401 cannot
clear a newer login. Map refresh endpoints and retry rules only once the real auth
contract is known; there is no guessed refresh URL or automatic replay of writes.

Attach `getIt<AuthGuard>()` to protected AutoRoute entries. The guard restores the
session and denies unauthenticated navigation. When the login feature exists, add
its redirect flow and listen to AuthCubit to remove protected screens on logout.
Call `signOut()` for explicit logout. Clear any future user-specific caches there,
and unregister device push tokens with the backend before logout when required.

## Forms and shared UI

Follow `features/settings/presentation/ui-models/settings_input.dart`: use an
`abstract class`, `@freezed`, `@ReactiveFormAnnotation()`, `.freezed.dart`, and
`.gform.dart` parts. Keep validators on model controls. Bind shared widgets to the
generated controls. Use `RequiredValidator()` for scalar/file inputs and
`Validators.requiredTrue` for mandatory acceptance controls.

Available controls: `BaseReactiveTextField`, `PasswordField`, `BaseReactiveDropDown`,
`BaseReactiveCheckBox`, `BaseReactiveDatePicker`, and `BaseReactiveFilePicker`.
PasswordPatternValidator's default policy is eight characters with letters/numbers;
set its minimum length and replace/extend the rule to match the actual auth API.
The file validator checks known picker metadata; `FileUtils.toMultipart` always
checks the asynchronous length before uploading and streams content. Unknown
metadata is not proof a file fits. The backend must enforce its own limits.

Use `BaseElevatedButton` primary/outline/destructive variants for actions and its
loading flag to prevent duplicate submission. Use `BaseSheet.show` and
`CustomLayoutDialog.show` for shared surfaces. Feature-specific dialogs/sheets
should have private constructors and static show methods with explicit callbacks.
Use `RequestBuilder`, `BaseEmptyWidget`, `BaseErrorWidget`, and `PaginationListView`
for loading/error/empty/retry/refresh states. Pagination starts when the feature
calls `refresh()` or `loadMore()`; the list does not silently start requests in build.
Use `NavigationService.showMessage` for app-level messages.

Keep all visible text in both ARBs. Use `context.colors`, typography helpers,
`AppRadius`, dimensions, spacers, and generated assets. Color roles follow
`docs/colors.md`; AppColors extends ColorScheme, so pass `context.colors` directly
when an API requires ColorScheme. New semantic colors must
work in both light and dark themes. Arabic is RTL; directional padding/alignment
keeps layouts correct. Poppins is the English default from the Figma font audit;
Inter is available for the specific frames using it. Arabic retains Nunito with
platform glyph fallback until an Arabic brand font is supplied. See `docs/fonts.md`.

## Register and validate

Add `@RoutePage()` screens to `AppRouter`, register dependencies with Injectable,
and regenerate:

```sh
./scripts/generate.sh
flutter analyze
flutter test
flutter build apk --debug --flavor dev
flutter build ios --simulator --debug --flavor dev --no-codesign
```

Keep Dart's package language constraint aligned with the reference's 3.12 baseline:
the current reference generator stack emits `final` parameters rejected in Dart
language version 3.13. The installed newer SDK can compile the 3.12 language mode.
Upgrade localization, routing, Retrofit, Freezed, and Reactive Forms generators as
a compatible set when moving that baseline. Reactive Forms 18.1.1, annotations
8.0.1 and generator 8.0.3 are pinned together because newer annotation interfaces
are incompatible with this generator. Never hand-edit generated Dart files.

## Typography and layout evidence

See `docs/design_tokens.md` before implementing a screen. The Figma phone mockups
are scaled; app tokens normalize to 393 × 852. Use AppStyles/context typography,
AppDimens/spacers and AppRadius instead of pasting raw mockup measurements.
