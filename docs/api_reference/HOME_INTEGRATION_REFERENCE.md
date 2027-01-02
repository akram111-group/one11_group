# Backend Home integration reference

Source: Ronniel de Ramos, supplied by the user in chat (message labelled 23 December 2026). This is a contract reference; implementation status is recorded separately in `../backend_home.md`.

## Search
`GET /api/services?search={query}` allows guests and optional sign-in. Searches English/Arabic service names and programme country names. Matching services are under `services`.

## Quick access
`GET /api/services?quick_access=1&limit=4` allows guests and optional sign-in. Results are under `services`; names are `en_name` / `ar_name`, images `mobile_image` / `image`. Guests receive public active services. Eligible signed-in client/corporate users may additionally receive assigned services.

## Shortcuts
- Visa: `/Visa-Passport-Information`, guests allowed.
- Calculator: `/program-calculator`, guests allowed.
- News: `GET /api/active-news`, guests allowed.
- Calendar and Support require sign-in; guests redirect to login.

## Calendar
Screen `/portal/calendar`. APIs `GET /api/calendar`, `GET /api/appointment-details`.
Allowed screen roles: Owner, Manager, Admin, Client, Accounts.

## Support
Screen `/portal/technical-support`. APIs `GET /api/contact-us/tickets` (own tickets), `POST /api/contact-us/tickets` (create).
Allowed screen roles: Owner, Manager, Admin, Client, Accounts, CorporateOwner, CorporateManager, CorporateAdmin, CorporateAccounts, PartnerOwner, PartnerManager, PartnerAdmin, PartnerAccounts.
These lists are frontend screen restrictions. The authenticated APIs do not explicitly enforce the same lists; mirror them in mobile.

## Community
Authenticated `GET /api/user-community/browse`. `data.joined_community_ids` identifies memberships; `data.active_community_id` identifies the active community. Authenticated `POST /api/user-community/join` joins a community.
Proposed banner: guest invitation opens sign-in; signed-in with no memberships shows Join community; signed-in with memberships shows Open community. Location-based “See who is nearby” is not established.

## Static content
Keep hero welcome text, title, headline and description; shortcut icons/labels; section headings/button labels; and subtitles such as “Same-day options” static and localized. Service names, images and search results come from `/api/services`. Show hero Sign in only to guests.

## Statistics
No dedicated public Home statistics endpoint. “12 programmes”, “40+ countries”, and “15 years” require verification before being fixed values.

## Subsequent user decisions
Use backend images with a layout suited to illustrations. Implement Join/Open community and a community browser. Do not claim location discovery.
