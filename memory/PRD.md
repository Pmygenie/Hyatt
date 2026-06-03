# MyGenie Hostess — Product Requirements Document

> Living product baseline. Defines WHAT the product does and must do.

---

## 1. Origin

**Migration**: Flutter (local-only) -> React + FastAPI + MongoDB (full-stack web)
**Golden rule**: No existing business functionality may be lost during migration.

**Source**: `https://github.com/Pmygenie/Hyatt.git` branch `Emergent_02_06_26_12_01`
**Target**: React 18 + FastAPI + MongoDB

---

## 2. User Personas

| Persona | Description |
|---------|-------------|
| **Hostess** | Front-of-house staff; runs breakfast service daily |
| **Restaurant Manager** | Oversees service, reviews reports, manages tables |

---

## 3. Core Requirements

1. Feature parity with Flutter v1.0.0+1
2. Three-state table lifecycle (Available / Reserved / Occupied) with exact transitions
3. Pre-breakfast category tagging (VIP / Email / Complain)
4. Filterable status tabs (Not Arrived / Waiting / Seated)
5. Search across table codes
6. Category filter chips with OR logic
7. Dynamic (NR) tables with auto-naming WC-<N+1>
8. Mandatory comment to Close reserved tables
9. Waiting time persistence for analytics
10. 5-section grid layout
11. Reports with date-range filter + Excel/CSV/PDF export
12. Responsive UI
13. All state persisted except search query and mode tab
14. **Authentication via external MyGenie API** (CR-0030, 2026-06-03)
    - Login screen with brand logo, email/password fields, remember me
    - Logout button with confirmation dialog
    - Backend proxies auth requests to `preprod.mygenie.online`
    - Bearer token interceptor on all API calls
    - 401 auto-redirect to login
    - Mobile keyboard-safe dialogs (scroll-based centering)

---

## 4. Architecture

- **Frontend**: React 18 + Zustand + TanStack Query + Tailwind + shadcn/ui
- **Backend**: FastAPI + Motor (async Mongo)
- **Database**: MongoDB (tables, waiting_sessions, app_state)
- **Auth**: External API proxy (`MYGENIE_AUTH_API_URL` env var -> preprod.mygenie.online). Zero local DB auth. Token managed client-side (Zustand + localStorage/sessionStorage).
- **Pattern**: Dual-mode provider (Local now, API/POS future)

---

## 5. What's Been Implemented

| Date | Phase | Delivered |
|------|-------|-----------|
| 2026-01 | A | 22 architecture & migration planning documents |
| 2026-01 | B | Backend + frontend skeletons, deps, health endpoints |
| 2026-01 | C | Pydantic models, repositories, idempotent seed (177 tables), 18 tests |
| 2026-02 | Docs | Dual-mode architecture, CHANGELOG, roadmap update |
| 2026-05-29 | D | Provider layer + Service layer + Router layer (14 endpoints) |
| 2026-05-29 | D' | CRUD (create/update/delete) + CSV/XLSX bulk import (4 new endpoints) |
| 2026-05-29 | E | Frontend foundation: read-only grid + card designs + category colors |
| 2026-05-29 | F | Reservation & seating workflow UI: 3 dialog variants + dynamic table creation + category multi-select + lifecycle controls |
| 2026-05-30 | G | Timers & state sync (CR-0010 through CR-0013a) |
| 2026-05-30 | H | Search, filtering, categories (CR-0014 through CR-0014c) |
| 2026-05-30 | I | Reports & Export (CR-0015 through CR-0015a) |
| 2026-06-01 | post-I | Brand assets, env bootstrap, UI polish, timer fix, report fixes (CR-0016 through CR-0028) |
| 2026-06-02 | J | Phase J — Testing & Validation: 190 tests, all green |
| 2026-06-02 | CR-0029 | Strip unused packages from requirements.txt (127->35 lines) |
| **2026-06-03** | **CR-0030** | **Authentication: Login screen + Logout + External API proxy + Keyboard-safe dialogs** |

### CR-0030 — Authentication (2026-06-03)

**Files delivered:**

| Layer | File | Status | Description |
|-------|------|--------|-------------|
| Backend | `routers/auth.py` | NEW | 2 proxy endpoints (login + logout) |
| Backend | `server.py` | MOD | Mount auth router |
| Backend | `.env` | MOD | Added `MYGENIE_AUTH_API_URL` |
| Frontend | `pages/LoginPage.jsx` | NEW | Responsive login screen |
| Frontend | `store/useAuthStore.js` | NEW | Auth state management |
| Frontend | `api/auth.js` | NEW | Auth API calls |
| Frontend | `api/client.js` | MOD | Bearer token + 401 interceptors |
| Frontend | `App.js` | MOD | RequireAuth guard + /login route |
| Frontend | `AppBar.jsx` | MOD | Logout button + confirm dialog |
| Frontend | `dialog.jsx` | MOD | Scroll-based keyboard-safe centering |
| Frontend | `alert-dialog.jsx` | MOD | Same keyboard-safe pattern |
| Frontend | `mygenie_logo.svg` | NEW | Brand SVG logo |
| Frontend | `brand_logo.png` | NEW | Brand PNG logo |

---

## 6. Prioritized Backlog

### P0 — Complete
- [x] Phase A through I — All complete
- [x] Phase J — Testing & Validation (190 tests, all green)
- [x] CR-0029 — Strip unused packages
- [x] CR-0030 — Authentication via external API proxy

### P1 — Next
- [ ] Phase K — Deployment preparation
  - Production `.env.example` (no secrets committed)
  - `MYGENIE_AUTH_API_URL` swap from preprod to production
  - Mongo backup/restore drill
  - Smoke-test playbook
  - Rollback plan (Flutter APK for 4 weeks)

### P2 — Deferred
- [ ] Role-based access control (login API returns `role` array)
- [ ] Session timeout (auto-logout after idle)
- [ ] Update 190 existing tests (E2E may need login step)
- [ ] Server clock-skew compensation (`useServerClockSkew` hook)
- [ ] `.env.example` committed to repo
- [ ] 14-item UAT manual checklist (doc 19 section 8)

---

## 7. Next Tasks (Priority Order)

1. **Phase K — Deployment Preparation**: Production .env.example, auth URL swap, Mongo backup drill, smoke-test playbook, rollback plan
2. **Update E2E tests**: Prepend login step to Playwright E2E journeys
3. **UAT Manual Checklist**: 14-item walkthrough with hostess team
4. **Owner sign-off**: Final acceptance per Q6 governance
