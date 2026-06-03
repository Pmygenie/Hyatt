# Agent Handoff — Operational Continuity

> Last updated: 2026-06-03 (CR-0030 — Authentication COMPLETE. Login screen + logout + external API proxy + keyboard-safe dialogs shipped. Q6 governance rule active. **No CR is currently OPEN.**)

---

## MANDATORY READING — Q6 Governance Rule (set 2026-06-01, CR-0023)

**No new functionality, UI control, UX element, toggle, filter,
workflow change, environment switch, or architectural addition may
be implemented unless it has been *explicitly* approved by the owner.**

The "explicit" bar is high:

- A verbatim Stage 3 sign-off on a parent option authorises ONLY the
  **mandatory** clauses of that option.
- Any "optional", "recommended", "we could also" sub-clause is a
  **separate approval gate**.
- Retroactive approval for an unapproved surface is a **separate CR**.

Authoritative wording lives in `memory/CR_LEDGER.md` masthead and
Authoring rules 7 + 8.

---

## Next Agent — Read This First

**CR-0030 (Authentication) is COMPLETE** (2026-06-03). **Phase K
(Deployment Preparation)** is the next milestone. No CRs are
currently OPEN.

### COMPLETE 2026-06-03 — CR-0030: Authentication via External API Proxy

**What shipped (all Mandatory under CR-0030):**

**Backend (2 new files, 1 edit):**
- `backend/routers/auth.py` — NEW. Two proxy endpoints:
  - `POST /api/auth/login` — proxies to `MYGENIE_AUTH_API_URL/api/v1/auth/vendoremployee/login`
  - `POST /api/auth/logout` — proxies to `MYGENIE_AUTH_API_URL/api/v2/vendoremployee/employee-logout` with Bearer token forwarding
- `backend/server.py` — MOD. Import + mount `auth_router` on `api_router`
- `backend/.env` — MOD. Added `MYGENIE_AUTH_API_URL=https://preprod.mygenie.online`

**Frontend (4 new files, 4 edits):**
- `frontend/src/pages/LoginPage.jsx` — NEW. Responsive login screen:
  - SVG brand logo (`/mygenie_logo.svg`)
  - Brand colors: orange `#F26B33`, green `#329937`
  - Light grey bordered fields (`#CCC`), `rounded-lg`, grey icons
  - No focus ring/border change on active (field looks identical when focused)
  - Password field uses `type="text"` + CSS `-webkit-text-security: disc` to prevent browser native eye icon (single custom Lucide icon only)
  - Remember me checkbox (localStorage vs sessionStorage)
  - Error display with clean message extraction from external API errors
- `frontend/src/store/useAuthStore.js` — NEW. Zustand store: `token`, `user`, `remember`, `setAuth()`, `clearAuth()`
- `frontend/src/api/auth.js` — NEW. `loginApi(email, password)`, `logoutApi(token)` calling backend proxy
- `frontend/public/mygenie_logo.svg` — NEW. Brand SVG logo for login screen
- `frontend/public/brand_logo.png` — NEW. Brand PNG logo (backup)
- `frontend/src/App.js` — MOD. `RequireAuth` wrapper on `/` and `/reports` routes; `/login` route added
- `frontend/src/api/client.js` — MOD. Axios request interceptor attaches Bearer token from auth store; response interceptor clears auth + redirects to `/login` on 401
- `frontend/src/components/layout/AppBar.jsx` — MOD. Logout button (red `LogOut` icon) + confirmation AlertDialog ("Are you sure you want to logout?")

**Dialog keyboard-safe refactor (part of CR-0030):**
- `frontend/src/components/ui/dialog.jsx` — MOD. Scroll-based centering pattern:
  - Overlay: `fixed inset-0 overflow-y-auto` (scrollable container)
  - Flex wrapper: `min-h-full flex items-center justify-center p-4`
  - Content: `relative` (not fixed) — dialog DOM never moves
  - `focusin` event listener: calls `scrollIntoView({ behavior: "smooth", block: "center" })` with 300ms delay on input/textarea/select focus
- `frontend/src/components/ui/alert-dialog.jsx` — MOD. Same pattern as dialog.jsx

**Zero DB changes. Zero existing business logic affected. Zero new collections/models.**

### Auth flow

```
User opens app → No token? → /login
                → Has token? → / or /reports (existing app)

Login:
  Frontend POST /api/auth/login {email, password}
    → Backend proxies to preprod.mygenie.online/api/v1/auth/vendoremployee/login
    → Success: token stored in useAuthStore → redirect to /
    → Failure: error message displayed

Logout:
  Click logout icon → Confirmation dialog → Confirm
    → Frontend POST /api/auth/logout (Bearer token)
    → Backend proxies to preprod.mygenie.online/api/v2/vendoremployee/employee-logout
    → Token cleared → redirect to /login

401 on any API call:
  → Axios interceptor clears auth → redirect to /login
```

### Test credentials

See `memory/test_credentials.md`:
- Email: `albus@hogwarts.com`
- Password: `Qplazm@10`

### Environment variables added

| File | Variable | Value |
|------|----------|-------|
| `backend/.env` | `MYGENIE_AUTH_API_URL` | `https://preprod.mygenie.online` |

When moving to production, change this single env var to the production auth API URL. Zero code changes needed.

---

## Active Task

**None.** CR-0030 complete 2026-06-03. Awaiting next user instruction.
**Phase K (Deployment Preparation)** is the next roadmap milestone.

---

## Pending Work (Next phase)

### Phase K — Deployment Preparation
- Production `.env.example` (no secrets committed)
- Mongo backup/restore drill documented
- Smoke-test playbook (manual + automated)
- Rollback plan: keep Flutter APK available for 4 weeks post-cutover
- Auth API URL swap: `MYGENIE_AUTH_API_URL` from preprod to production

### Deferred follow-ups (not blocking)
- **Server clock-skew compensation** (`useServerClockSkew` hook) — CR-0013a deferral
- **`.env.example` committed to repo** — closes latent U-05
- **Role-based access control** — login API returns `role` array; could gate features like Reset (manager-only)
- **Session timeout** — auto-logout after idle period on shared tablets
- **Update 190 existing tests** — E2E tests may need login step prepended

---

## API Endpoint Summary (20 total)

### Authentication (2) — CR-0030
- `POST /api/auth/login` — Proxy to external login API
- `POST /api/auth/logout` — Proxy to external logout API

### Table Queries (2)
- `GET /api/tables` — List with filters
- `GET /api/tables/{code}` — Get single

### State Machine Mutators (7)
- `POST /api/tables/{code}/reserve`
- `POST /api/tables/{code}/assign`
- `POST /api/tables/{code}/close`
- `POST /api/tables/{code}/clear`
- `POST /api/tables/{code}/reassign`
- `POST /api/tables/{code}/reserve-from-occupied`
- `POST /api/tables/dynamic` — Hostess dynamic table creation

### Admin CRUD (3)
- `POST /api/tables` — Create permanent table
- `PUT /api/tables/{code}` — Update metadata
- `DELETE /api/tables/{code}` — Delete (with ?force guard)

### Bulk Import (1)
- `POST /api/tables/bulk-import` — CSV/XLSX upload

### Categories (1)
- `POST /api/tables/categories/bulk`

### App State (4)
- `GET /api/app/state`
- `PATCH /api/app/state`
- `POST /api/app/start-breakfast`
- `POST /api/app/reset`

### Reports (4)
- `GET /api/reports/current-date`
- `GET /api/reports/day-wise`
- `GET /api/reports/current-date/export`
- `GET /api/reports/day-wise/export`
