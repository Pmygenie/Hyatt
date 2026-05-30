# 12 — Recommended React Architecture

## 1. Directory layout

```
/app/frontend/
├── package.json                       (CRA app, yarn-managed)
├── tailwind.config.js                 (custom breakpoints, see §09)
├── postcss.config.js
├── public/
│   ├── index.html
│   └── app_logo.png
└── src/
    ├── index.js                       (entry; React 18 createRoot)
    ├── App.js                         (routes: '/' & '/reports')
    ├── App.css                        (resets only)
    ├── index.css                      (Tailwind directives + base)
    │
    ├── api/                           (REST client)
    │   ├── client.ts                  (axios with REACT_APP_BACKEND_URL + /api)
    │   ├── tables.ts                  (listTables, reserve, assign, ...)
    │   ├── appState.ts                (getState, startBreakfast, reset, patch)
    │   ├── reports.ts                 (currentDate, dayWise, export)
    │   └── types.ts                   (TS types mirroring Pydantic schemas)
    │
    ├── store/                         (Zustand)
    │   ├── useAppStore.ts             (root store; tables, app_state, UI)
    │   ├── slices/
    │   │   ├── tablesSlice.ts
    │   │   ├── appStateSlice.ts
    │   │   ├── uiSlice.ts             (selectedMode, searchQuery, isSearchExpanded, tick)
    │   │   └── selectionSlice.ts      (pre-breakfast multi-select)
    │   └── selectors.ts
    │
    ├── hooks/
    │   ├── useTables.ts               (TanStack Query wrapper)
    │   ├── useAppState.ts
    │   ├── useTimerTick.ts            (mounts one setInterval; bumps store.tick)
    │   ├── useMediaQueryX.ts
    │   ├── useFilteredTables.ts       (memoised selector with all 3 filters)
    │   └── useReports.ts
    │
    ├── utils/
    │   ├── formatRoomId.ts            (port of _formatRoomId)
    │   ├── responsive.ts              (rFont, rIcon, rPad, useCols)
    │   ├── time.ts                    (fmtElapsedMin, fmtWaiting, fmtClock)
    │   └── waitingDuration.ts
    │
    ├── pages/
    │   ├── HomePage.tsx               (= RestaurantHomePage)
    │   └── ReportPage.tsx             (= ReportScreen)
    │
    ├── components/
    │   ├── layout/
    │   │   ├── AppShell.tsx
    │   │   ├── AppBar.tsx
    │   │   ├── TabsRow.tsx
    │   │   ├── SearchField.tsx        (uses isMobilePortrait)
    │   │   ├── CategoryFilterChips.tsx
    │   │   └── ResetButton.tsx
    │   │
    │   ├── grid/
    │   │   ├── TableGrid.tsx          (sections + NR + Add button)
    │   │   ├── SectionGrid.tsx
    │   │   ├── DottedDivider.tsx
    │   │   └── AddDynamicTableButton.tsx
    │   │
    │   ├── card/
    │   │   ├── TableCard.tsx          (router by status)
    │   │   ├── AvailableCard.tsx
    │   │   ├── ReservedCard.tsx
    │   │   ├── OccupiedCard.tsx
    │   │   └── CategoryDots.tsx       (the vertical right-side dots)
    │   │
    │   ├── dialog/
    │   │   ├── TableDialog.tsx        (shell)
    │   │   ├── ReserveForm.tsx
    │   │   ├── AssignForm.tsx
    │   │   ├── CloseAction.tsx        (just the validation + button)
    │   │   ├── ReassignForm.tsx
    │   │   ├── ReserveFromOccupiedForm.tsx
    │   │   ├── LocationRadio.tsx
    │   │   └── AddDynamicTableDialog.tsx
    │   │
    │   ├── selection/
    │   │   └── CategoryMultiSelectPanel.tsx   (only pre-breakfast)
    │   │
    │   ├── reports/
    │   │   ├── ReportTabs.tsx
    │   │   ├── DateRangePicker.tsx
    │   │   ├── SummaryCards.tsx
    │   │   ├── CurrentDateTable.tsx
    │   │   ├── DayWiseTable.tsx
    │   │   └── ExportButtons.tsx
    │   │
    │   └── ui/                         (shadcn/ui re-exports we use)
    │       ├── button.tsx
    │       ├── input.tsx
    │       ├── dialog.tsx
    │       ├── checkbox.tsx
    │       ├── radio.tsx
    │       ├── badge.tsx
    │       ├── chip.tsx
    │       └── ...
    │
    ├── constants/
    │   ├── sections.ts                 (the 5 hard-coded ranges)
    │   ├── categories.ts               (vip/email/complain + colours)
    │   └── breakpoints.ts
    │
    └── tests/
        ├── filtering.test.ts
        ├── stateMachine.test.ts
        └── formatRoomId.test.ts
```

## 2. Library choices (final)

| Concern | Choice | Justification |
|--------|--------|----------|
| Framework | **React 18** + Create React App | Matches `/app/frontend` initial structure |
| State (global) | **Zustand 4** | See §05 |
| State (server) | **TanStack Query v5** | Polling, optimistic mutations |
| Routing | **React Router v6** | Two routes (`/`, `/reports`) |
| HTTP | **Axios** | Interceptors for `REACT_APP_BACKEND_URL` prefix |
| Styling | **Tailwind CSS** + **shadcn/ui** | Already installed |
| Icons | **lucide-react** | No emojis (per design rules) |
| Forms | **React Hook Form** + Zod | Tight integration with shadcn/ui |
| Date pickers | **react-day-picker** (via shadcn/ui) | Native-like |
| Testing | **Vitest** (unit) + **Playwright** (E2E) | E2E reuses CRA dev server |
| Lint | **ESLint** + **Prettier** | Already wired |

> **NOT chosen:** Redux Toolkit (overkill), MUI (clashes with shadcn/ui),
> Day.js (`date-fns` is enough), Framer Motion (not required for v1; can add
> small CSS transitions instead).

## 3. Component contracts (key ones)

### 3.1 `<TableCard code={code} />`

- Subscribes to `state.tables[code]` and `state.tick`.
- Renders one of `<AvailableCard>` / `<ReservedCard>` / `<OccupiedCard>`
  based on status.
- Applies **category-aware colors** to card background and border:
  - No category: `#F5F5F5` background, `#E0E0E0` border.
  - Priority: VIP (green) > Email (orange) > Complain (yellow).
  - Highest-priority category determines card background tint and border color.
- Overlays `<CategoryDots categories={t.categories} />` beside the code badge.
- `onClick`:
  - If `!breakfastStarted && status == "available"` → toggle multi-select.
  - If `breakfastStarted` → open `<TableDialog code={code} />`.
- Memoised: re-renders only when its slice changes.

### 3.2 `<TableDialog code={code} />`

- On mount, **deep-clones** the table from the store into local state (the
  same pattern as Flutter's `_currentTable` snapshot).
- Renders shared header (`Room <code>`) + a switch over status:
  - `available` → `<ReserveForm>` + `<AssignForm>` (side-by-side actions).
  - `reserved` → `<AssignForm>` + `<CloseAction>`.
  - `occupied` → `<ReserveFromOccupiedForm>` + `<ReassignForm>`.
- The forms collect input; their submit handlers call the REST API via
  `useMutation`.
- Inline Clear button (on occupied cards' footer) is **NOT** inside the
  dialog — it lives on the card itself in `<OccupiedCard>` (parity with
  Flutter's `_buildBottomButtons` line 2898).

### 3.3 `<TableGrid />`

- Reads `useFilteredTables()` → `{ regular: Record<section, Table[]>, dynamic: Table[] }`.
- If `selectedMode == "Waiting"` → renders single horizontal scroll row.
- Else → renders 5 section grids with dotted dividers + NR + Add button.

### 3.4 `<AppBar />`

- Mobile-portrait: only logo + search icon (or expanded search) + report
  button + start/reset button.
- Desktop / tablet / mobile-landscape: logo + tabs + search + filter chips
  (compact) + report button + start/reset button.

### 3.5 `<CategoryFilterChips variant="appbar" | "mobile" />`

- Three filter chips (VIP / Email / Complain).
- `variant="appbar"` → coloured dot only (no label).
- `variant="mobile"` → coloured dot + label (wrap to 2 lines if needed).

## 4. Routing

```tsx
// App.tsx
import { BrowserRouter, Routes, Route } from 'react-router-dom';

<BrowserRouter>
  <TimerProvider>
    <Routes>
      <Route path="/"        element={<HomePage />} />
      <Route path="/reports" element={<ReportPage />} />
    </Routes>
  </TimerProvider>
</BrowserRouter>
```

(Flutter uses `Navigator.push` to reach reports; the React equivalent is
`/reports`. Browser back works for free.)

## 5. Environment

```
# /app/frontend/.env (already set by env)
REACT_APP_BACKEND_URL=https://mygenie-hostess.preview.emergentagent.com
```

`api/client.ts`:

```ts
import axios from 'axios';
const baseURL = `${process.env.REACT_APP_BACKEND_URL}/api`;
export const http = axios.create({ baseURL });
```

## 6. Bundle-size sanity

- React + ReactDOM ≈ 45KB gz
- Zustand ≈ 1KB
- TanStack Query ≈ 13KB
- Axios ≈ 14KB
- shadcn/ui — tree-shaken; only the components we use
- Tailwind — PurgeCSS strips unused
- Total target: **< 200KB gz** for the SPA, comfortably loadable on tablets.

## 7. Accessibility

- All interactive elements get `data-testid` per platform rules.
- Card colour-coding is **not the sole** signal — every card includes its
  status as text ("Waiting", "Seated") for screen-readers.
- Keyboard: tab navigation across cards (`tabIndex={0}`); Enter / Space
  opens the dialog.
- Form fields have associated `<label>`s.

## 8. Why this preserves Flutter's UX

| Flutter concept | React mapping | Parity |
|----------------|--------------|--------|
| Single `Scaffold` | `<AppShell>` | ✅ |
| `setState` global rebuilds | Zustand selectors | ✅ (behavior; better perf) |
| `_TableDialog` | `<TableDialog>` with snapshot | ✅ |
| `DottedLine` | `<DottedDivider>` (CSS dashed border) | ✅ |
| `device_preview` (debug only) | Chrome devtools / Playwright matrix | ✅ |
| Section-based grid | `<SectionGrid>` × 5 + NR | ✅ |
| Horizontal scroll in "Waiting" mode | `<div className="flex overflow-x-auto">` | ✅ |
| Filter chips | `<CategoryFilterChips>` | ✅ |
| Date picker on reports | `<DateRangePicker>` (react-day-picker) | ✅ |

Every Flutter widget has a corresponding React component; see §20 for the
exhaustive map.
