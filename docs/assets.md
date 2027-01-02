# Assets

Follow the reference project's format-first layout, with feature subfolders:

```text
assets/icons/
  svg/
    account/
    auth/
    home/
    welcome/
  png/
    account/
    auth/
    home/
    welcome/
```

Keep original vector icons in SVG; keep exported photographs and raster logos
in PNG. Do not rasterize SVG icons or wrap PNG photographs inside SVG files.
This organization follows `mutant_biometrics`, where PNG assets also include logos
and images. The folder name does not determine the file's visual purpose.

Use FlutterGen references rather than hand-written file paths:

```dart
Assets.icons.svg.home.search.svg()
Assets.icons.png.home.headerLogo.image()
Assets.icons.png.welcome.citizenship.provider()
```

Use `BaseSvgIcon` (via `AuthAssetIcon` or `HomeStyles.icon`) for finite intrinsic
SVG bounds, responsive sizes, optional theme tint and directional RTL arrows.
Keep full-colour logos and photographs untinted.

Register every asset subfolder in `pubspec.yaml`; Flutter does not recursively
bundle arbitrary nested folders. After adding or moving files, run
`./scripts/generate.sh`. Never edit `assets.gen.dart` manually.

Suggestion modal originals: `assets/icons/svg/suggestion/`; source-layer mapping and rendered slots are in [suggestion_modal.md](suggestion_modal.md).

Community modal originals: `assets/icons/svg/community/`; mapping and normalized geometry are in [community_modal.md](community_modal.md).

Support page originals: `assets/icons/svg/support/`; source-layer mapping and slots are in [support_screen.md](support_screen.md).

Calculator step 1: two originals in `assets/icons/svg/calculator/`; four byte-identical existing images are reused. Mapping: [calculator_step_one.md](calculator_step_one.md).

Calculator applicant assets: unchanged Figma SVG exports for nationality, its
chevron and age controls are in assets/icons/svg/calculator. Source nodes and
rendered geometry are recorded in calculator_step_two.md.

Calculator step 3 originals: eight family-control SVGs and the estimate arrow
in assets/icons/svg/calculator. Mapping: [calculator_step_three.md](calculator_step_three.md).

Calculator estimate originals: eight SVGs in assets/icons/svg/calculator.
Mapping and rendered geometry: [calculator_estimate.md](calculator_estimate.md).

Visa input screen originals: five SVGs in assets/icons/svg/visa, with the
existing exact Back SVG and source Unicode flags reused. Mapping and geometry:
[visa_screen.md](visa_screen.md).

Visa requirements originals: eleven SVGs in assets/icons/svg/visa, with the
exact existing Back SVG reused. Mapping: [visa_requirements.md](visa_requirements.md).

Services catalogue originals: 25 PNGs in assets/icons/png/services and the
search SVG in assets/icons/svg/services. Mapping: [services_screen.md](services_screen.md).

News listing uses five unchanged Figma photographs and five original SVGs in
assets/icons/png/news and assets/icons/svg/news. Source nodes, native dimensions,
cover crops and rendered slots are recorded in [news_screen.md](news_screen.md).

News article detail reuses the exact listing hero export with its distinct Figma
cover crop, plus five unchanged SVGs. See [news_article_screen.md](news_article_screen.md).

Appointments Calendar and List use 25 unchanged Figma SVGs in
assets/icons/svg/appointments. Every source node, role and effective slot is
recorded in [appointments_screens.md](appointments_screens.md).

Applications list/detail (`65:28725`, `66:29195`) use 35 unchanged Figma SVG exports in `assets/icons/svg/applications/`. OS status icons and the superseded floating Services navigation were excluded; the existing shared navigation remains in use.

Payments (`64:27887`, `64:28225`) uses 15 unchanged original SVG exports in `assets/icons/svg/payments/`. Icon wrappers retain each exported root size and scale to the source slot sizes. The source OS indicators and superseded four-tab/floating Services navigation are excluded in favour of the existing platform chrome and shared five-tab bar.

Citizenship by Investment uses 50 unchanged original Figma SVG exports and five PNGs under `assets/icons/{svg,png}/citizenship/`. Source frames, original bounds and effective icon/image slots are recorded in [citizenship_assets.md](citizenship_assets.md).
# Real Estate exports

See [real_estate_assets.md](real_estate_assets.md) for the 56 original SVG icons and nine original photos, their source mappings and rendered slots.

## Development launcher and launch screen

The [Figma thumbnail icon](https://www.figma.com/design/6P42Tv6IjXyov7F36NPMnS/111-Group-App-UI-Improvement?node-id=16-1966)
is a 400 × 400 PNG. Android uses the original `one11_logo.png` for the dev
launcher and large notifications. The iOS `AppIconDev` catalog uses an opaque
1024 × 1024 export scaled from the same source against brand gold. Obtain the
original high-resolution square artwork before a production rollout.

The [official wide wordmark](https://app.111group.ae/images/logo.png) has the
same proportions as the supplied launch reference. The native launch artwork
uses white accents on `#E7BD05` with charcoal lettering. Both platforms bundle
it locally. Loading the artwork requires no network request.

- iOS dev uses `LaunchScreenDev.storyboard` with an aspect-fit wordmark at 68%
  of the screen width. The other configurations keep `LaunchScreen`.
- Android dev uses the gold `One11DevLaunch` window while Flutter starts.
  `DevLaunchScreen` renders the complete wordmark at 68% of the window width
  outside the masked Android icon area. It stays visible for at least 1.4 seconds
  while Firebase, app services and the initial route load in parallel.
- The dev app label is `111`. Verify the `.dev` suffix on the package or bundle
  identifier when choosing a test build.
