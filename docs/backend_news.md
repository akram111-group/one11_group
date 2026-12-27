# Public News integration

Production uses the generated `NewsRemoteDataSource` and `NewsRepositoryImpl`:

- `GET active-news?card=1` lists active articles; no fabricated page/limit parameters truncate the catalogue.
- `GET news-categories-list` supplies category chips. Categories are actual backend IDs/names, rather than fixed country filters.
- `GET news/{id}` loads a numeric article ID and rejects inactive or mismatched detail records.

Requests send `Accept: application/json` and explicitly skip bearer attachment. Existing list, detail, refresh, empty/error/retry and local bookmark presentation remains. Bookmarks are device-local, not a server feature. Arabic title/body falls back to English when absent. Dates and category IDs come from the backend; no invented reading-time values are supplied.

The native paragraph layout consumes parsed text from `en_content` / `ar_content`. The `html` parser decodes entities and preserves paragraph/list boundaries while dropping scripts, styles and embedded executable content. It does not execute HTML, launch embedded links or claim rich-HTML rendering. Thumbnail paths use the existing public file resolver; absent/broken images have neutral placeholders. Parser package: https://pub.dev/packages/html.

Malformed responses use shared failures, and network errors never replace backend content with bundled News. `DesignNewsRepository` remains only an explicitly installed design fixture. Public development listing/categories/detail reads and isolated EN/AR HTTP-driven UI flows passed. No authenticated backend writes are required for News.

## Loading and caching

`NewsListBloc` restores public cards and categories for the current API base URL for up to 24 hours. Opening News reuses a successful list for five minutes, then refreshes in the background. Pull-to-refresh always requests fresh data or joins an active request. A failed refresh keeps the previous cards visible. An empty successful response clears the old cards. Design fixtures, full article bodies and signed image links are excluded from this snapshot. A snapshot missing signed links is refreshed on open.

During startup, the app schedules Quick Access images first. If there is no usable News snapshot, it can fetch the public list and one featured image before the user opens News. This trades some background data for faster display. Opening News takes over the pending request. Other article images load as their cards approach the viewport.

The resolver accepts optional stable HTTPS `thumbnail_url` and `featured_image_url` values. The tested live response supplied only `thumbnail`, a relative path that requires the backend's file redirect. Use the original request URL for the image cache key.

The list parses HTML only for the featured excerpt and builds category buttons as they scroll into view. Opening an article displays the matching preview image while the detail endpoint loads. Save and share become available once the article has been verified. The shared image widget handles the separate image byte cache.

## Measuring image latency

Run `flutter test integration_test/news_image_live_test.dart -d <device> --flavor dev --no-uninstall --dart-define=CHECK_PUBLIC_NEWS=true --dart-define=FIREBASE_ENABLED=false` to measure time from tapping News to the first card and its decoded image on two visits. This opt-in check expects an active article with an image. Keep `--no-uninstall` to retain the simulator app and its cache after the test. Use the same device and flavor when comparing runs. Restore the regular app entry point with `flutter run -d <device> --flavor dev --dart-define=FIREBASE_ENABLED=false` afterwards.
