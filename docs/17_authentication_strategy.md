# 17 — Authentication Strategy (Decision Deferred)

> **User decision (recorded):** Defer the auth model. Document both options
> so the migration can pick one when needed.

This document presents the two viable options, their pros/cons, schemas,
endpoints, and how to bolt either onto the rest of the architecture
**without rewriting** §13/§14/§15.

## Option A — No authentication (mirror current Flutter)

### Behaviour

- The Flutter app is **single-device, single-user, no login**.
- The migrated stack runs as a **single-tenant** internal tool with no
  identity layer.
- `app_state._id == "global"` is the only session-scope.
- Anyone with network access to the backend can read/write all data.

### What changes vs. the docs as written

- Nothing. §13/§14/§15 are designed for this.
- CORS stays `allow_origins="*"` (assuming network-level protection like
  VPN / private subnet).

### Pros

- Zero friction for the hostess team.
- Zero implementation cost.
- 1:1 parity with Flutter UX.

### Cons

- Anyone on the network sees / changes data.
- No audit trail of "who did what".
- Hard to do multi-restaurant later.

### Hardening (without adding login)

- Put the backend behind a private VLAN or a single-tenant Kubernetes
  Ingress with IP allowlist.
- Add an unauthenticated CSRF protection? No — REST + no cookies = no CSRF.
- Add a static `X-API-Key` header? Possible — barely better than nothing.

---

## Option B — Multi-user with JWT login

### Behaviour

- Users (hostess / manager) log in with email + password.
- Backend issues a **short-lived JWT** (1h) and a **rotating refresh
  token** (httpOnly cookie, 7d).
- All `/api/*` endpoints require a valid Bearer JWT.
- Roles: `hostess` (read/write tables, app_state, reports) and `manager`
  (also reset, also import). Optional `admin` for user management.

### New schema

```python
# models/users.py
class UserRole(str, Enum):
    hostess  = "hostess"
    manager  = "manager"
    admin    = "admin"

class UserDoc(BaseDocument):
    email: str               # unique
    password_hash: str       # bcrypt
    role: UserRole = UserRole.hostess
    active: bool = True
    created_at: datetime
```

Indexes:
```js
db.users.createIndex({ email: 1 }, { unique: true });
```

### New endpoints

```
POST /api/auth/register   (admin-only; or one-time bootstrap)
POST /api/auth/login      body: {email,password} → 200 {access, refresh, user}
POST /api/auth/refresh    body: {refresh}        → 200 {access}
POST /api/auth/logout     (clears refresh cookie)
GET  /api/auth/me         → 200 User
```

### Middleware

A FastAPI dependency `current_user(token: str = Depends(oauth2_scheme))`
that:
1. Decodes JWT.
2. Loads user from DB.
3. Raises 401 if invalid.
4. Optionally checks role for protected endpoints (e.g. `manager` for
   `/api/app/reset`).

### Library choices

- `passlib[bcrypt]` for hashing.
- `python-jose[cryptography]` for JWT.
- `httpOnly` cookies for refresh; `localStorage` for access token (we
  accept the trade-off; alternative: in-memory only).

### Frontend changes

- `<LoginPage />` route at `/login`.
- `<ProtectedRoute />` wrapper that redirects to `/login` if no token.
- Axios interceptor that:
  - Attaches `Authorization: Bearer <token>`.
  - On `401`, calls `/api/auth/refresh`; if that fails, redirects to login.
- Logout button in the AppBar (when authenticated).

### Multi-tenant evolution

If/when multi-tenant is needed:
- Add `tenant_id` to `UserDoc`, every doc in `tables`, `waiting_sessions`,
  `app_state`.
- `app_state` becomes per-tenant (`_id = tenant_id`).
- Middleware injects `tenant_id` into every query automatically.

This is **additive** — no breaking change to v1's schema or endpoints.

### Pros

- Real audit trail (every mutator logs `user_id` if desired).
- Manager-only reset / import.
- Easier multi-tenant path later.
- Hardens any deployment that isn't already behind a VPN.

### Cons

- Adds a login flow + user management UI.
- Adds a `users` collection and password handling.
- More implementation effort (~1 day for both ends).
- Requires the customer to manage user accounts.

---

## Per-platform recommendation

Per the platform rules under `<3rd PARTY INTEGRATIONS GUIDELINES>`:

> NEVER ask or propose user about authentication choices in ask human
> unless user explicitly requests it.

We have already deferred this; if the user later picks Option B, we will:

1. Call `integration_playbook_expert_v2` with the request "JWT-based custom
   auth" (per the Auth Bug fix Rules: "AUTHENTICATION IS ALWAYS AN
   INTEGRATION").
2. Apply the playbook exactly.
3. Update `/app/memory/test_credentials.md` with seeded admin/hostess
   credentials.

If the user picks **Emergent-managed Google Auth**, that is also an
integration playbook call.

## Documentation we will add when a choice is made

| If Option A | If Option B |
|------------|--------------|
| No new docs | `17a_jwt_auth_design.md` (full playbook-driven design) |
|             | `17b_user_seeding.md` (admin bootstrap) |
|             | Update §15 to require Bearer header |
|             | Update §11 risk table (R-08 marked closed) |

## Decision deadline

This decision **must** be made before Phase J (Testing & Validation) so the
E2E test suite can exercise the correct surface. If still undecided by then,
we default to **Option A** to keep parity tight.
