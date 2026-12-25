# Home backend endpoint review

This document preserves the initial endpoint investigation below. Its unresolved
questions and earlier implementation-status notes are superseded by the supplied
[Home integration reference](api_reference/HOME_INTEGRATION_REFERENCE.md) and the
current [implementation status](backend_home.md). Quick cards now request limit 4,
service requests support optional bearer identity, backend illustrations replace
static photos, News/Suggestion are integrated, and community browse/Join/Open and
screen-role access rules are implemented. The hero shows the original Figma
statistics as static values pending backend confirmation.

## Initial investigation (historical)


Reviewed the implemented Home screen, `docs/home_screen.md`, and the supplied
`111Group postman 2/111group-complete-api.postman_collection.json`, together with
its `SCREEN_API_MAPPING.md` and `API_INVENTORY.md`. Production Home now uses
`HomeRepositoryImpl` for quick-access cards and search; `DesignHomeRepository`
is an explicit test/design fixture. See [backend_home.md](backend_home.md).

## Anonymous development checks

Base URL: `https://app111.mutant.ae/api/`. Five anonymous read-only requests were
sent with `Accept: application/json`, without a bearer token or cookie jar.

| Request | Observed result | Intended use |
| --- | --- | --- |
| `GET services?quick_access=1` | 200, four services: Citizenship by Investment (3), Document Attestation (6), Real Estate (13), Visa Application (42) | Matches the existing four Home service cards |
| `GET services?popular=1&limit=4` | 200, Citizenship, Attestation, Immigration, Intellectual Property | A separate popular section if approved; does not reproduce the four current cards |
| `GET services?search=passport&limit=5` | 200, Passport Renewal, pagination total 1 | Remote service/country-name search through linked active programmes |
| `GET services/category` | 200, Legal, Immigration and virtual Information | Services catalogue filters |
| `GET advertisement/active` | 200, empty object | Optional advertisement; none active at the time checked |

Catalogue records include `id`, `slug`, `en_name`, `ar_name`, `image`,
`mobile_image`, `is_popular` and `is_quick_access`. All inspected service `route`
values were null. Use explicit supported-slug navigation rather than relying on
a backend route or launching arbitrary paths. `mobile_image` may be null/empty;
define image fallback. The three marketing subtitles and numerical card claims
are not established by these fields.

The design's five shortcut buttons (Visa, Calculator, Calendar, Support, News)
are navigation to separate features. Despite its name, the backend's current
`quick_access` result matches the four large service cards, not those five
shortcut icons. Confirm that intended placement before making it CMS-driven.

## Documented contracts

- `GET services`: public catalogue, optional `search`, `category`, `limit`,
  `page`, `popular`, `quick_access`, `fresh`. Sending `limit` without popular or
  quick_access returns pagination. The two flags are presence-sensitive: omit an
  unused filter rather than sending zero. Search covers English/Arabic names,
  slug and active linked programme country names.
- Services are alphabetically ordered by English name according to the supplied
  documentation; no mobile display-order field is documented. `fresh=1` bypasses
  the guest server cache and can support explicit pull-to-refresh.
- `GET services/{slug}` and `GET get-flag/{service_id}` provide service detail
  and active programmes respectively. They were inspected in the collection,
  not exercised in this audit. Programme and service IDs are different concepts.
- `GET active-news`, `GET news-categories-list`, `GET news/{id}` are public News
  contracts for the shortcut's destination. Current News repository is design
  content; navigating there does not mean it is already integrated.
- `POST submit-suggestion` exists; the app still uses a pending suggestion
  repository. The existing dialog maps firstName to `name`, message to `body`,
  plus required `email` and optional numeric `mobile`. The documented success
  status is 201. This audit did not submit a suggestion.
- Community nationality/community lookup and join are already wired separately.
  Support tickets and Save Box also have their existing independent integration.
- `GET user-community/browse` is a documented authenticated source for
  `active_community_id` and `joined_community_ids`. It is not yet present in the
  app's community datasource. Membership state can be integrated without asking
  for a new endpoint; whether Home hides the invitation or changes its action
  after joining remains a product decision pending the requested reply.
- `GET advertisement/active` is an advertisement contract, not evidence that it
  controls the existing Home hero image or copy. Do not add an advertisement
  surface solely because this endpoint exists.

## Questions for backend/product

1. Confirm `services?quick_access=1` is the intended source for the four Home
   cards. What controls card order, subtitles and button labels? Are the five
   separate shortcut buttons fixed app navigation or remotely configurable?
2. What is the source of the public Home statistics (programme count, supported
   country count and years of experience)? No matching Home statistics contract
   was found. Do not derive them from unrelated calculator or real-estate lists.
3. Are hero text/image and marketing subtitles static approved content, or is
   there a specific CMS resource/slug? Generic CMS endpoints do not establish a
   Home content mapping.
4. Confirm language selection for localized service detail/programme endpoints
   in a bearer-only mobile app. The collection describes session locale; list
   records already provide both English/Arabic names.
5. If private/assigned services should appear after mobile sign-in, provide a
   bearer-aware catalogue contract. The collection says the public services
   route resolves the web session guard and ignores bearer identity. Public Home
   can use the existing guest catalogue without waiting for that enhancement.

`GET dashboard/stats` is an authenticated operational dashboard with user,
application, appointment and complaint totals. It is not the public marketing
statistics required by this Home design. The service-management popular and
quick-access routes are admin mutations even though they use GET; they must not
be called by the client Home screen.

## Implemented scope

Home quick-access cards and remote catalogue search use the public services
endpoint through a generated datasource, validated domain mapping and repository.
Guest Home stays public; navigation, English/Arabic, theme, image fallbacks,
refresh and search state are preserved. The standalone Services screen remains
outside this Home task. Unresolved marketing content stays explicitly static
pending confirmation. Each shortcut destination remains its own feature scope.
