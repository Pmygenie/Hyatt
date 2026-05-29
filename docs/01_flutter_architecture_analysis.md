# 01 — Flutter Architecture Analysis

> Source of truth: Flutter project at
> `https://github.com/Pmygenie/Hyatt.git` branch `NR_section`.

## 1. Project layout

```
lib/
├── main.dart            (3,767 lines)  — App entry, RestaurantHomePage, _TableDialog
├── report_screen.dart   (1,550 lines)  — Waiting-time report screen
├── excel_report.dart    (  375 lines)  — XLSX generation + Android MediaStore save
└── file.dart            (2,772 lines)  — Older/alternate snapshot of main; UNUSED at runtime
```

Only **3 files are wired in**: `main.dart` → `report_screen.dart` → `excel_report.dart`.
`file.dart` is an orphan backup of an earlier `main.dart` version and is **not**
imported anywhere. It will be **discarded** during migration.

### Asset & platform layout (informational)

- `assets/app_logo.png` — referenced by `AppBar` leading.
- Android `MethodChannel('com.example.hyatt/media_store')` used by
  `excel_report.dart` to save XLSX into `/Downloads` on Android 10+ via
  Storage Access Framework. (Out of scope for web migration; the React app
  will simply trigger a browser download.)

## 2. Architectural style

| Concern | Approach in Flutter app |
|--------|-------------------------|
| State management | **Single `StatefulWidget`** (`RestaurantHomePage`) holds the entire app state. No Provider / Riverpod / BLoC. |
| Persistence | `SharedPreferences` (key-value, on-device). |
| Data fetching | None — no network IO except optional XLSX file save. |
| Routing | One `Navigator.push` to `ReportScreen`; otherwise a single screen. |
| Reactivity | `setState()` everywhere; re-renders the entire `Scaffold`. |
| Timer loop | Recursive `Future.delayed(Duration(seconds: 1))` loop in `_startTimer()` rebuilds all cards every second. |
| Internationalisation | None (English-only, hard-coded). |
| Theming | Material 3, `primarySwatch: Colors.green`. |
| Dev tooling | `device_preview` enabled only in debug. |

### Why this matters for migration

- Everything is **client-only** today → the future backend is **net-new**.
- All "side-effects" (saving categories, saving waiting time, etc.) happen in
  the same widget that owns the state → easy to identify cut-points for
  REST calls.
- The timer loop and the rebuild-the-world `setState()` pattern are the **biggest
  performance risks** to replicate naively in React (see §11 — Risks).

## 3. Data ownership map

Where is each piece of state actually stored at runtime?

| Variable (in `_RestaurantHomePageState`) | Type | Persisted to SharedPreferences key |
|------------------------------------------|------|------------------------------------|
| `tables` | `List<Table>` | `tables_state` (JSON-string list) |
| `_breakfastStarted` | `bool` | `breakfast_started` |
| `_selectedTables` | `Set<String>` | `selected_tables` (string list) |
| `_tableCategories` | `Map<String, Set<String>>` | `table_categories` (JSON object) |
| `_activeCategoryFilters` | `Set<String>` | `active_category_filters` (string list) |
| `selectedMode` | `String?` (`'Not Arrived'`/`'Waiting'`/`'Seated'`/`null`) | **NOT** persisted |
| `_searchController.text` | `String` | **NOT** persisted |
| `_isSearchExpanded` | `bool` | **NOT** persisted |
| Per-table waiting-time sessions | List of `"<seconds>\|<ISO>"` strings | One key per table: `waiting_time_<tableId>` |

There is also a **historical bug**: `_TableDialogState.saveWaitingTime`
(line 3725) saves under the key prefix **`waitingtime_`** (no underscore inside),
but `_RestaurantHomePageState._saveWaitingTime` (line 347) and
`report_screen._loadWaitingTimes` (line 89) both use **`waiting_time_`**.
→ Waiting sessions written from the "Reassign" / "Reserve from Occupied" flows
**do not appear in reports**. This is captured as **Risk R-01** in §11 and as a
deliberate **migration fix** in §15.

## 4. Module responsibilities

### 4.1 `main.dart`

| Section | Lines | Role |
|---------|-------|------|
| `main()` + `MyApp` | 11-35 | Entry point, theme, DevicePreview wrapper. |
| `enum TableStatus` | 37 | `available`, `occupied`, `reserved`. **⚠ Note enum order!** `available=0, occupied=1, reserved=2` — different from intuitive ordering. The on-disk format stores the **enum index**, so this order is *part of the persistence contract*. |
| `class Table` | 39-75 | The single domain entity (mutable). |
| `RestaurantHomePage` + `_RestaurantHomePageState` | 77-2960 | App shell: holds `tables`, `_tableCategories`, breakfast state, search/filter, timer, persistence, all card-building code. |
| `_buildAppBar` & friends | 801-1562 | AppBar, tabs, search, filter chips. Responsive. |
| `_buildTableGrid` | 1564-1995 | Filtering + sorting + section-grouping + grid construction. |
| `_buildAddDynamicTableButton` / `_showAddDynamicTableDialog` | 1996-2110 | Dynamic-table creation. |
| `_buildTableCard` / `_buildOccupiedCard` / `_buildReservedCard` / `_buildAvailableCard` | 2112-2640 | Per-state card rendering. |
| Mutators: `_clearTable`, `_startBreakfast`, `_resetAllTables`, `_showResetConfirmation`, `_showTableDialog` | 2640-2890 | State machine actions. |
| Persistence: `_saveTableState`, `_loadTableState`, `_saveBreakfastState`, `_loadBreakfastState`, `_saveWaitingTime` | 347-463 + 2765-2833 | SharedPreferences IO. |
| `_TableDialog` + `_TableDialogState` | 2961-3767 | The single modal that drives reserve/assign/close/clear/re-reserve/re-assign. |

### 4.2 `report_screen.dart`

- `WaitingTimeSession { seconds, timestamp }` value object (line 5).
- `ReportScreen` `StatefulWidget` with 2 tabs (`SingleTickerProviderStateMixin`,
  `TabController(length: 2)`) → "Current Date" and "Day Wise" reports.
- Loads **all** SharedPreferences keys, filters those starting with
  `waiting_time_`, parses `"<seconds>|<ISO>"` (with backward-compat fallback for
  pure-seconds entries), then filters by `[fromDate, toDate]` inclusive.
- Calculates per-day avg / max / min.
- Triggers Excel export by delegating to `excel_report.dart`.

### 4.3 `excel_report.dart`

Two pure functions:

- `exportCurrentDateReportToExcel(...)` — per-room summary + per-session rows,
  with a blank row before each new room and the room-cell coloured orange.
- `exportDayWiseReportToExcel(...)` — per-date aggregation.

Saves XLSX to `Downloads/` via:
- Android 10+: `MethodChannel('com.example.hyatt/media_store')` invoking native
  MediaStore API (the Kotlin/Java side isn't in `lib/` so we treat it as a
  black-box; on the web this is just a `<a download>` link).
- Older Android: `path_provider` + `permission_handler`.
- iOS / desktop: app documents directory.

## 5. Notable Flutter-isms that won't translate 1:1

| Flutter behaviour | Why it matters | Migration plan |
|-------------------|----------------|----------------|
| `setState()` over the entire screen | React equivalent would be re-render of all 180 cards every second | Per-card subscription via Zustand selector + memoised cards. See §16. |
| `Future.delayed` recursive timer | Tight 1-Hz tick on Dart isolate | Single `setInterval` in React + `Date.now() - startTime` math; render via `useState({tick})`. |
| `MediaQuery.of(context).orientation/size` | Drives every responsive helper | `useMediaQuery` / Tailwind responsive classes. |
| `DevicePreview` | Debug-only wrapper | Discarded. |
| `DottedLine` widget | Visual divider | Replace with CSS `border-style: dashed`. |
| `permission_handler` | Storage permission for XLSX save | Replaced by browser download (no permission needed). |
| `MethodChannel` to Android | Native bridge | Replaced by server-side report generation + download URL. |
| Enum-index serialisation | `status.index` written to disk | Mongo uses **string enum** (`"available"` etc.) — see migration mapping in §07. |

## 6. Code-quality observations (for migration risk weighting)

These are observations only — **they will not be "improved" silently**. They are
flagged so the migrating engineer knows what they are translating.

- 🟠 **Duplicate constants**: `tables` is a hard-coded list of ~180 Dart
  `Table(...)` constructor calls (`main.dart:107-294`). In the new system this
  becomes a one-time **seed script** writing into MongoDB.
- 🟠 **Two different keys for the same waiting-time data** (see §3) — this is
  a real bug and we will fix it during migration; documented under §15.
- 🟠 **`_searchController` & `selectedMode` are not persisted** — restart loses
  the user's current filter view. Documented; **we will preserve this Flutter
  behaviour** unless told otherwise (no Δ here).
- 🟠 **`_migrateTableIds()` runs on every startup** — once cleanly migrated to
  Mongo, this becomes irrelevant; we keep the migration logic only in the
  one-time seed.
- 🟢 **Beautiful state-machine invariants**: every status transition explicitly
  clears or sets every relevant field (see `_handleClose`, `_handleClear`,
  `_handleAssign`, `handleReassign`, `handleReserveFromOccupied` in §03). These
  must be ported **field-for-field** to FastAPI services.

## 7. Conclusion

The Flutter app is a **single-screen, single-state, in-memory + SharedPreferences
mirror** of a table-management workflow. Its business logic is dense but
self-contained, which makes migration to a 3-tier React + FastAPI + MongoDB
stack a **mechanical** exercise — provided the state machine, the persistence
keys, the filter semantics, and the timer ticking model are reproduced exactly.
The following documents make that mechanical translation explicit.
