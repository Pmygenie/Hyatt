# Phase I — Implementation Plan (CR-0015, Stage 4 artefact)

> **Status: LOCKED 2026-05-30**. Stage 3 approval captured in CR-0015.

Discovery: `/app/docs/discovery/phase_i_discovery.md`.

---

## 1. Slices (6, sequential)

### Slice 1 — Backend service + JSON endpoints

- **NEW** `backend/core/tz.py` — `ist_day_bounds(d: date) -> tuple[datetime, datetime]` returning UTC start/end of an IST calendar day.
- **NEW** `backend/utils/fmt_time.py` — `fmt_time(seconds: int) -> str` → `"Xh Ym Zs"` / `"Ym Zs"` / `"Zs"`.
- **NEW** `backend/services/reports_service.py`:
  - `async def current_date_report(from_d, to_d)` — Mongo aggregation pipeline grouping by `table_code`; returns the §7.1 shape from discovery.
  - `async def day_wise_report(from_d, to_d)` — aggregation grouping by IST-local date; returns §7.2.
- **NEW** `backend/routers/reports.py` — 2 GET endpoints returning JSON.
- **MOD** `backend/server.py` — register `reports_router`.

### Slice 2 — XLSX exporter

- **NEW** `backend/services/report_exporters/__init__.py`.
- **NEW** `backend/services/report_exporters/xlsx.py` — `write_current_date(buf, report)` + `write_day_wise(buf, report)`, openpyxl, parity per doc 08 §2.6 (orange Room cells, blank gap rows, indented session rows, `Xh Ym Zs` formatting).
- **MOD** `backend/routers/reports.py` — add `GET /api/reports/{current-date,day-wise}/export?format=xlsx` returning `StreamingResponse`.

### Slice 3 — CSV + PDF exporters

- **NEW** `backend/services/report_exporters/csv_.py` — `csv` stdlib writer; doc 08 §2.7 single-flat-file layout.
- **NEW** `backend/services/report_exporters/pdf.py` — `reportlab` `Table` flowable; doc 08 §2.8 A4 portrait layout.
- **MOD** `backend/requirements.txt` — add `reportlab` (via `pip install reportlab && pip freeze`).
- **MOD** `backend/routers/reports.py` — extend `format` enum to include `csv`, `pdf`.

### Slice 4 — Frontend shell

- **NEW** `frontend/src/utils/fmtTime.js` — mirror of backend `fmt_time`.
- **NEW** `frontend/src/api/reports.js` — axios calls for both JSON endpoints.
- **NEW** `frontend/src/hooks/useReport.js` — TanStack `useQuery` with `['report', tab, from, to]` key.
- **NEW** `frontend/src/pages/ReportPage.jsx` — top-level route; reads `tab`, `from`, `to` from URL search params; mounts subcomponents.
- **NEW** `frontend/src/components/report/ReportTabs.jsx` — green bar, white-bg/orange-text active pill.
- **NEW** `frontend/src/components/report/DateRangeCard.jsx` — calendar icon + From/To `<input type="date">` with cross-validation.
- **NEW** `frontend/src/components/report/QuickFilterRow.jsx` — 3 blue links + dividers + Download trigger.
- **MOD** `frontend/src/App.js` — `<Route path="/reports" element={<ReportPage />} />`.
- **MOD** `frontend/src/components/layout/AppBar.jsx` — `📊` button calls `navigate('/reports')`.

### Slice 5 — Current Date view

- **NEW** `frontend/src/components/report/SummaryGrid.jsx` — renders 5 `<StatCard>`s in a 3+2 layout (responsive).
- **NEW** `frontend/src/components/report/StatCard.jsx` — `{bg, fg, value, label}` prop interface.
- **NEW** `frontend/src/components/report/RoomCard.jsx` — orange badge + room title + session count + chevron + expandable session list. Default expand state: first room expanded, rest collapsed.
- **NEW** `frontend/src/components/report/SessionRow.jsx` — `"Session N   HH:MM AM/PM   Xm Ys"` line.

### Slice 6 — Day Wise view + Download menu + AppBar wiring + empty/loading states

- **NEW** `frontend/src/components/report/DayWiseTable.jsx` — 6-column table, value cells colour-coded green/red/purple, **Date column sticky-left on horizontal scroll**.
- **NEW** `frontend/src/components/report/DownloadMenu.jsx` — Radix Dropdown opening Excel / CSV / PDF buttons; each `window.open(...)` to the export endpoint.
- **NEW** `frontend/src/components/report/EmptyState.jsx`.
- **NEW** `frontend/src/components/report/LoadingSkeleton.jsx`.

---

## 2. URL state model

| Param | Type | Default |
|---|---|---|
| `tab` | `"current" | "daywise"` | `"current"` |
| `from` | `YYYY-MM-DD` | today (IST) |
| `to` | `YYYY-MM-DD` | today (IST) |

Example: `/reports?tab=daywise&from=2026-05-24&to=2026-05-30`.

---

## 3. Files inventory

| Path | Kind | Slice |
|---|---|---|
| `backend/core/tz.py` | NEW | 1 |
| `backend/utils/fmt_time.py` | NEW | 1 |
| `backend/services/reports_service.py` | NEW | 1 |
| `backend/routers/reports.py` | NEW | 1-3 |
| `backend/services/report_exporters/__init__.py` | NEW | 2 |
| `backend/services/report_exporters/xlsx.py` | NEW | 2 |
| `backend/services/report_exporters/csv_.py` | NEW | 3 |
| `backend/services/report_exporters/pdf.py` | NEW | 3 |
| `backend/requirements.txt` | MOD | 3 (reportlab) |
| `backend/server.py` | MOD | 1 |
| `frontend/src/utils/fmtTime.js` | NEW | 4 |
| `frontend/src/api/reports.js` | NEW | 4 |
| `frontend/src/hooks/useReport.js` | NEW | 4 |
| `frontend/src/pages/ReportPage.jsx` | NEW | 4 |
| `frontend/src/components/report/ReportTabs.jsx` | NEW | 4 |
| `frontend/src/components/report/DateRangeCard.jsx` | NEW | 4 |
| `frontend/src/components/report/QuickFilterRow.jsx` | NEW | 4 |
| `frontend/src/components/report/SummaryGrid.jsx` | NEW | 5 |
| `frontend/src/components/report/StatCard.jsx` | NEW | 5 |
| `frontend/src/components/report/RoomCard.jsx` | NEW | 5 |
| `frontend/src/components/report/SessionRow.jsx` | NEW | 5 |
| `frontend/src/components/report/DayWiseTable.jsx` | NEW | 6 |
| `frontend/src/components/report/DownloadMenu.jsx` | NEW | 6 |
| `frontend/src/components/report/EmptyState.jsx` | NEW | 6 |
| `frontend/src/components/report/LoadingSkeleton.jsx` | NEW | 6 |
| `frontend/src/App.js` | MOD | 4 |
| `frontend/src/components/layout/AppBar.jsx` | MOD | 4 |
| `memory/CR_LEDGER.md` | MOD | (governance) |
| `memory/UNKNOWNS.md` | MOD | (governance — U-I-01..06 RESOLVED) |
| `docs/CHANGELOG.md` | MOD | (Δ-14) |
| `docs/CONSTRAINTS.md` | MOD | (C-26, C-27) |
| `memory/PRD.md` / `memory/AGENT_HANDOFF.md` / `README.md` | MOD | (Stage 7) |

---

## 4. QA bars

| Bar | Plan |
|---|---|
| **Lint (ESLint + ruff)** | Run on all new files. Must be clean. |
| **Backend pytest** | Not authored this session — folded into Phase J. (Out of scope per the same waiver pattern as CR-0014c.) |
| **Manual smoke** | Seed 50 sessions, hit each endpoint with curl, open XLSX, verify 6-col Day Wise table renders. |
| **Visual smoke (Playwright screenshot)** | Open `/reports`, screenshot Current Date + Day Wise tabs. Spec authoring deferred to Phase J. |

---

## 5. Exit gate

- [ ] All 4 endpoints return JSON / streamed file.
- [ ] Active tab pill visible (white bg, orange text) on green bar.
- [ ] Summary 5 cards render with correct colour palette.
- [ ] Room card expand/collapse works; first card default-expanded.
- [ ] Day Wise table renders 6 columns; mobile horizontal scroll has sticky Date column.
- [ ] Download menu opens 3 buttons; each downloads the right file.
- [ ] AppBar `📊` icon navigates to `/reports`.
- [ ] All Stage 7 docs updated.
