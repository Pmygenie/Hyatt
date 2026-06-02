# CI — Continuous Integration Guide

> Phase J deliverable. Documents how to run every test suite, interpret
> results, and maintain coverage thresholds.

---

## Test Suites Overview

| Suite | Tool | Count | Runtime | Status |
|-------|------|-------|---------|--------|
| Backend pytest | pytest + pytest-asyncio | 92 | ~31s | ALL GREEN |
| Frontend Vitest | Vitest 4.x | 88 | ~9s | ALL GREEN |
| Playwright E2E | Testing agent (Playwright) | 10 journeys | ~60s | ALL GREEN |
| **TOTAL** | | **190** | ~100s | **ALL GREEN** |

---

## 1. Backend Tests (pytest)

### Configuration

- **Config file**: `backend/pytest.ini`
- **Test directory**: `backend/tests/`
- **Test DB**: Automatically uses `{DB_NAME}_phase_j_tests` (isolated from dev/prod)

### How to run

```bash
cd /app/backend
python -m pytest tests/ -v --tb=short
```

### Environment variables required

| Variable | Source | Required |
|----------|--------|----------|
| `MONGO_URL` | `backend/.env` | YES |
| `DB_NAME` | `backend/.env` | YES |

### Test files

| File | Tests | Focus |
|------|-------|-------|
| test_state_machine.py | 24 | 7 happy-path transitions + 11 wrong-state 409s + 3 OCC + 2 datetime + 1 validation |
| test_reports.py | 13 | Aggregation, type filter (CR-0021), exports (XLSX/CSV/PDF) |
| test_app_state.py | 8 | get/patch/start-breakfast/reset (C-06) |
| test_admin_crud.py | 8 | Create/update/delete, force-delete guard |
| test_queries.py | 8 | List/filter/search/get/healthz |
| test_dynamic_tables.py | 6 | Auto-naming, deletion on clear/close/reset |
| test_categories.py | 4 | Bulk add/remove, idempotency |
| test_architecture.py | 3 | C-01 Motor import prohibition (static analysis) |
| test_repositories.py | 10 | Phase C repository round-trips |
| test_seed.py | 8 | Seed correctness, idempotency, schema validators |

### Coverage thresholds

| Layer | Target | Measurement |
|-------|--------|-------------|
| Backend services | >= 85% | `pytest --cov=services` |
| Backend routers | >= 70% | `pytest --cov=routers` |

---

## 2. Frontend Unit Tests (Vitest)

### Configuration

- **Config file**: `frontend/vitest.config.js`
- **Test pattern**: `src/**/*.test.{js,jsx}`
- **Environment**: jsdom
- **Alias**: `@` -> `src/`

### How to run

```bash
cd /app/frontend
npx vitest run --reporter=verbose
```

### Test files

| File | Tests | Focus |
|------|-------|-------|
| utils/formatRoomId.test.js | 13 | Number padding, uppercase, null/empty, extractNumber |
| utils/time.test.js | 13 | formatElapsedMin, formatWaiting, parseServerInstant, CR-0013a floor |
| utils/fmtTime.test.js | 10 | fmtTime, todayIso, daysAgoIso, displayDate, fmtClock |
| utils/categories.test.js | 9 | Color priority (VIP > Email > Complain), dots |
| utils/sections.test.js | 4 | Section bucketing, SECTIONS constant |
| utils/responsive.test.js | 12 | Column counts at 12 reference widths/orientations |
| hooks/filtering.test.js | 11 | Search, mode, category, sort orders (C-23, C-24), bucketing |
| store/useAppStore.test.js | 10 | All reducers/actions |
| store/useSelectionStore.test.js | 5 | toggle/clear/isSelected |

### Coverage thresholds

| Layer | Target | Measurement |
|-------|--------|-------------|
| Frontend store | >= 90% | `npx vitest run --coverage` on `store/` |
| Frontend hooks | >= 80% | `npx vitest run --coverage` on `hooks/` |
| Frontend components | >= 50% | Primarily via Playwright |

---

## 3. Playwright E2E Tests

### How to run

The E2E tests are executed via the testing agent which uses Playwright under the hood.

### Environment variables required

| Variable | Value |
|----------|-------|
| `E2E_BASE_URL` | `https://hyatt-deploy-hub.preview.emergentagent.com` (or `http://localhost:3000`) |

### Pre-conditions

- Backend running and seeded with 177 tables
- Frontend running
- `POST /api/app/reset` to clean state before each journey

### Test journeys (10 passing)

| # | Journey | Key Assertions |
|---|---------|---------------|
| 01 | Startup | 177 cards, 5 sections, Start Breakfast visible |
| 02 | Pre-breakfast tagging | Blue selection, VIP green bg, deselect |
| 03 | Start Breakfast | Tabs appear, Reset button, Add Extra Table |
| 04 | Reserve then Assign | Waiting timer, occupied Clear bar |
| 05 | Close requires comment | Validation error on empty, success with text |
| 06 | Clear occupied | Returns to available |
| 07 | Dynamic table | WC-1 auto-naming, custom name Bar-1 |
| 08 | Reset | Confirmation dialog, all tables available |
| 09 | Search | "12" → 15 results |
| 10 | Reports page | Loads, summary cards visible |

### Existing spec files (authored in earlier phases, not yet executed in CI)

| File | Phase |
|------|-------|
| `tests/e2e/phase_g_clock.spec.ts` | G |
| `tests/e2e/phase_g_reload.spec.ts` | G |
| `tests/e2e/phase_g_two_tab.spec.ts` | G |
| `tests/e2e/phase_h_filtering.spec.ts` | H |

---

## 4. Lint

### Python (ruff)

```bash
cd /app/backend && ruff check .
```

Config: `backend/ruff.toml`

### JavaScript (ESLint)

```bash
cd /app/frontend && npx eslint src/ --ext .js,.jsx
```

Config: via craco ESLint config in `craco.config.js`

---

## 5. CI Pipeline (recommended)

```
Stage 1: Lint (parallel)
  ├── ruff check backend/
  └── eslint frontend/src/

Stage 2: Backend Tests
  └── cd backend && python -m pytest tests/ -v

Stage 3: Frontend Unit Tests
  └── cd frontend && npx vitest run

Stage 4: E2E Tests (requires running services)
  └── Playwright via testing agent

Stage 5: Coverage Report (optional)
  ├── pytest --cov=services --cov=routers
  └── vitest run --coverage
```

### CI Matrix

```yaml
backend:
  python: ["3.11"]
  mongo: ["6.0", "7.0"]
frontend:
  node: ["20"]
  browsers: ["chromium"]
```

---

## 6. Key test IDs (reference for E2E authors)

```
start-breakfast-btn, reset-btn, reset-confirm
add-extra-table-btn, add-dynamic-dialog
search-input-desktop
mode-tab-waiting, mode-tab-not-arrived, mode-tab-seated
category-filter-chip-vip, category-filter-chip-email, category-filter-chip-complain
table-card-R#XXX, available-card-R#XXX, reserved-card-R#XXX, occupied-card-R#XXX
waiting-time-R#XXX
dlg-btn-reserve, dlg-btn-assign, dlg-btn-close, dlg-btn-clear
dlg-input-adult, dlg-input-children, dlg-input-comment
dlg-error-comment
app-logo, loading-spinner
```
