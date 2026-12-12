# Assets

Follow the reference project's format-first layout, with feature subfolders:

```text
assets/icons/
  svg/
    auth/
    home/
    welcome/
  png/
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
