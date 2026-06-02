# Phase I — Reports & Export — Discovery (CR-0015)

> Status: **LOCKED 2026-05-30** — Stage 3 approval captured in CR-0015
> (`memory/CR_LEDGER.md`).

Source CR: **CR-0015** in `/app/memory/CR_LEDGER.md`.
Spec source: `/app/docs/08_reporting_export.md` (Flutter parity + endpoint shape).
Roadmap entry: `/app/docs/18_phased_migration_roadmap.md` §"Phase I".

---

## 1. Goal

Deliver a **`/reports` route** with:
1. Two tabs — **Current Date Report** (cards) and **Day Wise Report** (flat table).
2. A shared date-range picker + quick-filter row (Today / Week / Download).
3. 4 new backend GET endpoints: `/api/reports/{current-date,day-wise}` (JSON) + `/api/reports/{...}/export?format={xlsx,csv,pdf}` (streamed downloads).
4. XLSX writer that preserves Flutter visual parity (orange Room cell, blank gap rows, indented session lines).

---

## 2. Facts (verified against current code at HEAD `c18a2fa` + CR-0014c)

1. **`waiting_sessions` collection (Phase C) is the data source.** Schema:
   `{ _id, table_code, seconds, timestamp (UTC, tz-aware per C-19), type ("waiting"|"occupied"), adult, children, location_type, comments, created_at }`.
2. **`WaitingSessionsRepository.find_between(from_dt, to_dt)`** already exists (`repositories/waiting_sessions_repo.py:30-41`) and accepts UTC datetimes — perfect base layer for report queries.
3. **Sessions are append-only and survive `Reset`** (C-06) — historical reports work across breakfast cycles.
4. **`📊` icon in `AppBar.jsx`** (lines 68-74) is currently a no-op stub. Phase I wires it to navigate to `/reports`.
5. **React Router is already mounted** in `App.js` with a single `<Route path="/">`. Adding `/reports` is a one-line change.
6. **`openpyxl` is already in `requirements.txt`** (used by Phase D' bulk import). XLSX writer needs no new deps.
7. **`reportlab` is NOT in `requirements.txt`** — needs adding. Pure-Python, no system libs.
8. **`csv` is Python stdlib** — no install.
9. **TanStack Query (React Query)** is already wired in the frontend (used by `useTableMutations`, `useAppState` etc.). Reports use the same pattern.
10. **Existing time helpers** (`core/time.py`): `now_utc()` + `ensure_utc(dt)`. Need a new `core/tz.py` for IST-day → UTC-bounds conversion (per C-26).
11. **`zoneinfo`** is in Python 3.9+ stdlib — Asia/Kolkata timezone available without new dep.
12. **Default font for cards** in the existing app: matches Flutter aesthetic (sans-serif, regular weight). Phase I uses **the same** font stack inherited from `App.css` — no font additions needed.
13. **Lucide-react** is already installed — `Calendar`, `ChevronDown`, `ChevronUp`, `Download` icons all available.

---

## 3. Resolved unknowns (Stage 3 answers)

- **U-I-01 — "Week" quick-filter chip semantics**
  **Decision**: **last 7 days inclusive of today** (`from = today − 6 days`, `to = today`). Matches hostess mental model. Rejected: Mon-Sun calendar week.

- **U-I-02 — Date filtering timezone interpretation**
  **Decision**: **Asia/Kolkata (IST) local midnight boundaries**. `from`/`to` query params are interpreted as IST calendar dates; backend converts each to UTC instants (`from_d 00:00 IST` → UTC, `to_d 23:59:59.999 IST` → UTC) before querying Mongo. Locked as **C-26**. Rejected: server UTC midnight, browser-detected TZ.

- **U-I-03 — PDF library** (customer skipped → default applied)
  **Decision**: **`reportlab`**. Pure-Python, mature, no system libs (WeasyPrint needs Cairo / Pango). Locked.

- **U-I-04 — Tab bar contrast fix**
  **Decision**: **white pill background + orange `#F97316` text** for the active tab. Keeps the orange identity while passing WCAG AA at small font sizes. Inactive tabs: white text on green `#22C55E` bar. Locked as visual contract C-27.

- **U-I-05 — Default expand state for Room cards on Current Date tab**
  **Decision**: **First room expanded, all others collapsed**. Matches the reference screenshot. Tap on any card header toggles its own state.

- **U-I-06 — Day Wise table column set**
  **Decision**: **6 columns**: `Date | Rooms | Sessions | Avg Time | Max Time | Min Time`. The `Date` column is leftmost and **sticky** (`position: sticky; left: 0`) on mobile horizontal scroll so users always see which day a row belongs to. Customer confirmed "a.2.yes" — Date column included.

---

## 4. Risks

- **R-I-01** — IST/UTC boundary off-by-one bugs.
  **Mitigation**: single `tz_helpers.ist_day_bounds(d)` helper in `backend/core/tz.py`, returns `(utc_start, utc_end)`. All four endpoints + exporters use the same helper. Unit tests in Phase J.

- **R-I-02** — Mongo aggregation performance on multi-year ranges.
  **Mitigation**: pipeline runs entirely in-DB (`$group` + `$avg` + `$min` + `$max`); 30K docs aggregate < 100 ms on free tier per doc 08 §3. No optimisation needed for v1.

- **R-I-03** — PDF generation timeout on 30-day × 200-room datasets.
  **Mitigation**: page-break per room; if PDF render > 5 s, future CR can move to async with download URL. Out of scope for CR-0015.

- **R-I-04** — XLSX visual parity drift.
  **Mitigation**: pixel-checklist enforced in `report_exporters/xlsx.py` docstring per doc 08 §2.6. Manual smoke open in LibreOffice / Excel during Stage 6.

- **R-I-05** — Day Wise table horizontal scroll on mobile may hide Min Time column out of sight.
  **Mitigation**: sticky Date column (already locked U-I-06); right edge fades subtly to hint at more content. Tested at 375 px viewport.

- **R-I-06** — `useNavigate` from `react-router-dom` is needed for the `📊` icon button.
  **Mitigation**: already imported elsewhere; trivial.

- **R-I-07** — Download menu popover closing logic — click-outside vs explicit dismiss.
  **Mitigation**: use existing shadcn `<DropdownMenu>` from `components/ui` (Radix-backed; click-outside is handled automatically).

---

## 5. Proposed constraints

- **C-26** — Report date semantics use Asia/Kolkata midnight boundaries.
  Picker `from`/`to` (ISO date strings `YYYY-MM-DD`) are interpreted as IST calendar dates. Backend converts via `tz_helpers.ist_day_bounds(d)` to a UTC `[start, end]` window before any Mongo query. Applies to all four endpoints + all three exporters. Reason: hostess sees the wall-clock IST date when running the report — picking "30 May" should include sessions logged at 9 PM IST on 30 May, even if those events landed at 15:30 UTC on the same calendar day.

- **C-27** — Report page visual style is locked.
  Tab bar background `#22C55E` (green-500). Active tab pill: white bg + `#F97316` (orange-500) text, `rounded-md`, bold. Inactive tabs: white text on green. Summary cards (5): bg/text colour pairs per Discovery §6. Day Wise cell value colours: Avg `#16A34A`, Max `#DC2626`, Min `#7C3AED`, all bold. Room badge: `#F97316` bg, white text, `rounded-md`. Future tweaks require a new CR.

---

## 6. Code archaeology

| File | Why looked |
|---|---|
| `backend/repositories/waiting_sessions_repo.py` | `find_between(...)` already implements the date-range query; reports build on top of it via aggregation pipeline. |
| `backend/models/waiting_sessions.py` | Confirms `type: "waiting"|"occupied"` discriminator; **both types are merged** in report totals per doc 08 §4 acceptance. |
| `backend/server.py` | Confirms router-mount pattern; reports router slots in after categories. |
| `backend/services/categories_service.py` | Stylistic reference for service layer (uses async iteration over Motor cursor). |
| `frontend/src/App.js` | Confirms BrowserRouter + Routes already wired; `/reports` is one new `<Route>`. |
| `frontend/src/components/layout/AppBar.jsx` | The `📊` button is at lines 68-74; ready to wire to `navigate('/reports')`. |
| `frontend/src/api/client.js` | Axios client uses `${REACT_APP_BACKEND_URL}/api`. Reports module re-uses. |

---

## 7. Endpoint contracts (locked)

### 7.1 `GET /api/reports/current-date?from=YYYY-MM-DD&to=YYYY-MM-DD`

Returns:
```json
{
  "from": "2026-05-30",
  "to": "2026-05-30",
  "summary": {
    "total_rooms": 1,
    "total_sessions": 2,
    "avg_seconds": 2408,
    "max_seconds": 4808,
    "min_seconds": 9
  },
  "rooms": [
    {
      "code": "R#436",
      "sessions": [
        { "n": 1, "timestamp_ist": "2026-05-30T09:00:00+05:30", "seconds": 9 },
        { "n": 2, "timestamp_ist": "2026-05-30T14:16:00+05:30", "seconds": 4808 }
      ],
      "n": 2,
      "avg_seconds": 2408,
      "max_seconds": 4808,
      "min_seconds": 9
    }
  ]
}
```

### 7.2 `GET /api/reports/day-wise?from=YYYY-MM-DD&to=YYYY-MM-DD`

Returns:
```json
{
  "from": "2026-05-24",
  "to": "2026-05-30",
  "summary": {
    "total_days": 7, "total_rooms": 5, "total_sessions": 38,
    "avg_seconds": 162, "max_seconds": 363, "min_seconds": 18
  },
  "days": [
    { "date": "2026-05-30", "rooms": 1, "sessions": 2,
      "avg_seconds": 2408, "max_seconds": 4808, "min_seconds": 9 },
    ...
  ]
}
```

### 7.3 `GET /api/reports/{current-date,day-wise}/export?from=…&to=…&format={xlsx,csv,pdf}`

Streams the file. Response headers:
```
Content-Type: application/vnd.openxmlformats-officedocument.spreadsheetml.sheet | text/csv | application/pdf
Content-Disposition: attachment; filename="Report_CurrentDate_2026-05-30.xlsx"
```

---

## 8. Discovery checklist

- [x] All current data-layer touch-points identified.
- [x] Existing `find_between` repo method confirmed reusable.
- [x] Endpoint contracts locked (§7).
- [x] Timezone semantics locked (C-26).
- [x] Visual style locked (C-27).
- [x] No backend schema changes — reports are pure queries.
- [x] All 6 unknowns (U-I-01..06) resolved.
- [x] Frontend routing + state model decided (URL search params for tab/from/to).

---

## 9. Stage 3 entry criteria

- [x] Facts complete.
- [x] Unknowns explicitly resolved (U-I-01..06).
- [x] Constraints proposed (C-26, C-27).
- [x] Risks enumerated with mitigations.
- [x] Owner approval captured verbatim in `CR_LEDGER.md`.

Stage 4 (Planning) → see `/app/docs/plans/phase_i_plan.md`.
