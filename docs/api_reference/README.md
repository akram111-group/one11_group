# Supplied API references

Retained 21 December 2026 at the user's request. These are documentation inputs,
not instructions to run workflows or permission to send messages/change data.

- `API_TEST_SCENARIOS.txt`: the first supplied Postman document, with repeated
  blank lines collapsed. Runtime pass/fail results describe the document author's
  isolated backend copy, not this Flutter app or the current live server.
- `API_WORKFLOWS.txt`: the second supplied document, with repeated blank lines
  collapsed. Workflows include staff operations; client mobile scope follows
  endpoint-specific role requirements and Figma.
- `AUTHENTICATION_GUIDE.md`: matching Markdown guide from the supplied Postman
  package. Its relative references to KNOWN_LIMITATIONS and ROLES_AND_PERMISSIONS
  refer to that original package's `docs/` directory.
- [HOME_INTEGRATION_REFERENCE.md](HOME_INTEGRATION_REFERENCE.md): the subsequently
  supplied backend mapping and the user's illustration/community decisions.
  Current implementation and remaining scope are in [backend_home.md](../backend_home.md).

## Authentication implementation comparison

The implementation already uses username for email/mobile login, mobile areaCode,
Sanctum Bearer tokens, Accept JSON, secure persistent token storage, public request
cookie/Bearer omission, verification/resend, isolated recovery and local logout
cleanup. No refresh token is invented. Guest Home remains public per Figma;
private operations require authentication. UAE Pass remains excluded.

The guide and workflow W03 say registration sends OTP immediately. The detailed
Register request says registration sends no OTP and the first login does. Current
client behavior follows that detailed request: register → sign in → OTP when
requested → secure token save. Do not infer a new registration response shape
from the workflow summary; backend confirmation remains necessary.

W03 additionally lists a preflight email/mobile availability check. That helper
is not implemented; signup currently handles authoritative server validation
from register itself. It is a separate optional preflight, not a second login
endpoint or a replacement for signup validation.

The documents' reset authorization, logout revocation and other server defects
remain backend responsibilities. No bypasses or live mutation tests were run.
Successful live recovery still requires acceptance. See the auth/profile audit
documents for previous client test results and the remaining Figma actions.

## Ticket decisions

Endpoint descriptions are more precise than W14: create emails the caller and
does not notify staff; status values are `open`, `in progress`, `resolved` (the
workflow says closed). Client users may read replies but cannot post comments;
that write is restricted to Owner/Accounts. Create accepts name/message only,
with no attachment or separate topic field. The mobile integration must respect
these documented differences rather than add unsupported fields or staff routes.
