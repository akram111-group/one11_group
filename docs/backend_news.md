# Public News integration

Production uses the generated `NewsRemoteDataSource` and `NewsRepositoryImpl`:

- `GET active-news?card=1` lists active articles; no fabricated page/limit parameters truncate the catalogue.
- `GET news-categories-list` supplies category chips. Categories are actual backend IDs/names, rather than fixed country filters.
- `GET news/{id}` loads a numeric article ID and rejects inactive or mismatched detail records.

Requests send `Accept: application/json` and explicitly skip bearer attachment. Existing list, detail, refresh, empty/error/retry and local bookmark presentation remains. Bookmarks are device-local, not a server feature. Arabic title/body falls back to English when absent. Dates and category IDs come from the backend; no invented reading-time values are supplied.

The native paragraph layout consumes parsed text from `en_content` / `ar_content`. The `html` parser decodes entities and preserves paragraph/list boundaries while dropping scripts, styles and embedded executable content. It does not execute HTML, launch embedded links or claim rich-HTML rendering. Thumbnail paths use the existing public file resolver; absent/broken images have neutral placeholders. Parser package: https://pub.dev/packages/html.

Malformed responses use shared failures, and network errors never replace backend content with bundled News. `DesignNewsRepository` remains only an explicitly installed design fixture. Public development listing/categories/detail reads and isolated EN/AR HTTP-driven UI flows passed. No authenticated backend writes are required for News.
