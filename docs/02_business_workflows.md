# 02 — Business Workflows

Every user-facing workflow is documented here with:

- **Trigger** (what the hostess does)
- **Pre-conditions** (must be true before the workflow can run)
- **Steps** (the exact sequence the Flutter code performs)
- **Post-conditions** (resulting persisted state)
- **Traceability** (file + lines so future code review can verify parity)

All line references are relative to `lib/main.dart` unless noted.

---

## 2.1 App startup / state restoration

**Trigger:** App launch.

**Steps** (`initState` line 297-307):
1. `_loadTableState()` — reads `tables_state` from SharedPreferences and
   replaces the in-memory `tables` list.
2. `_loadBreakfastState()` — reads `breakfast_started`, `selected_tables`,
   `table_categories`, `active_category_filters`.
3. `_migrateTableIds()` — for every **non-dynamic** table, if its `id` does
   not match `R#NNN` format, rewrites it (e.g. `R5` → `R#005`).
4. `_startTimer()` — schedules the 1-second recursive timer.
5. Search controller listener installed (rebuilds on every keystroke).

**Post-condition:** UI displays exactly the saved state. `selectedMode`,
`_searchController`, `_isSearchExpanded` are **NOT** restored.

**Migration parity rule:** the React app must restore the same fields (and
likewise NOT restore filter/search) by calling `GET /api/app/state` on mount.

---

## 2.2 Pre-breakfast category assignment

**Trigger:** Tapping one or more **available** table cards while
`_breakfastStarted == false`.

**Pre-conditions:**
- `_breakfastStarted == false`
- Table `status == available`

**Steps** (`_buildTableCard.onTap` line 2141-2157,
`_buildCategoryCheckbox.onChanged` line 779-797):
1. Tap toggles membership of `table.id` in `_selectedTables`.
2. When `_selectedTables.length > 0`, the category multi-select panel appears
   between the AppBar and the grid (`_buildCategoryDropdown`).
3. Checking a category (`vip`/`email`/`complain`) **for each selected table**
   adds the category to that table's set in `_tableCategories`.
4. Unchecking removes it; if a table's category set becomes empty, the table
   is removed from the map.
5. **After any change, `_selectedTables.clear()`** — selection resets so the
   user explicitly re-picks.
6. `_saveBreakfastState()` is awaited (categories are persisted).

**Validation logic** (tristate checkbox at line 769-776):
- Checkbox is **true** iff *every* selected table contains the category.
- Checkbox is **false** otherwise.
- Tristate is enabled; intermediate visual state shown when a category is
  present on some but not all selected tables.

**Migration parity rule:** Mongo `tables.categories: string[]`. POST
`/api/tables/categories/bulk` accepts `{tableIds: [...], category: 'vip',
add: true|false}` — preserves the "all-or-none" tristate semantics.

---

## 2.3 Start breakfast

**Trigger:** Tap the green "Start" button in the AppBar
(visible when `_breakfastStarted == false`).

**Steps** (`_startBreakfast` line 2724-2730):
1. `_breakfastStarted = true`
2. `_selectedTables.clear()`
3. `_saveBreakfastState()`

**Side-effects on UI:**
- Status mode tabs (`Not Arrived` / `Waiting` / `Seated`) appear.
- Category filter chips appear (filled circles for VIP/Email/Complain).
- The category-assignment multi-select panel disappears.
- Tapping a table now opens the management dialog instead of toggling
  selection.
- The "Add Extra Table" button appears at the bottom of the grid.

**Migration parity rule:** `POST /api/app/start-breakfast` sets the single
`app_state.breakfast_started = true`.

---

## 2.4 Reserve a table (the Waiting flow)

**Trigger:** Tap an **available** table while `_breakfastStarted == true` →
fill the modal → tap "Reserve".

**Inputs collected** (from `_TableDialog`):
- `Table Number` (free-text, optional)
- `Adult` (int, optional, but typically required by hostess SOP)
- `Children` (int, optional)
- `Location` (`indoor` / `outdoor`, optional)
- `Comments` (NOT shown for available tables in reserve mode; cleared on reserve)

**Steps** (`_handleReserve` line 3531-3553):
1. Parse `_personsController`, `_adultController`, `_childrenController`
   (`int.tryParse` — invalid input silently becomes `null`).
2. Update `_currentTable`:
   - `guests`, `tableNumber`, `adult`, `children`, `locationType` ← form values
   - `status` = `reserved`
   - `reservationTime` = `_getCurrentTime()` (e.g. `"9:42 AM"`)
   - `waitingStartTime` = `DateTime.now()`
   - `waitingTime` = `"0s"`
   - `comments` = `null` (intentionally cleared)
3. Await `widget.onUpdate(_currentTable, false)`
   → `_RestaurantHomePageState._showTableDialog.onUpdate` (line 2841-2885):
   - Replaces the table in `tables` (re-instantiates `Table`).
   - Calls `_saveTableState()`.
4. Close the dialog.

**Post-condition:** Card now renders the **Reserved** layout (yellow border on
"Waiting" mode tab; real-time countdown via `_startTimer` updates
`waitingTime`).

**No waiting-session is written yet** — only when the table moves Reserved →
Occupied (see §2.5) is the waiting time persisted.

---

## 2.5 Assign a reserved (Waiting) table — the Seating moment

**Trigger:** Tap a **reserved** table → modal → "Assign".

**Steps** (`_handleAssign` line 3555-3584):
1. `wasReserved = _currentTable.status == reserved` ← captured BEFORE update.
2. Parse `_personsController`, `_adultController`, `_childrenController` —
   each falls back to the existing value if parse fails (`??`).
3. Update `_currentTable`:
   - `status` = `occupied`
   - `occupiedTime` = `DateTime.now()`
   - `items` = `0`, `elapsedTime` = `"0 Min"`, `billAmount` = `"₹0"`
   - `waitingStartTime` = `null`, `waitingTime` = `null`
   - `comments` = trimmed text or `null` (the user can leave the
     comments empty here — comments were only required on **Close**).
4. Await `widget.onUpdate(_currentTable, wasReserved=true)`.
5. **Because `wasReserved == true`**, the parent calls
   `_saveWaitingTime(updatedTable.id, waitingSeconds)` where
   `waitingSeconds = DateTime.now() - oldTable.waitingStartTime` in seconds.
   This appends a `"<seconds>|<ISO>"` entry under key
   `waiting_time_<tableId>` (line 2846-2855).
6. Close dialog.

**Migration parity rule:** `POST /api/tables/{id}/assign` must atomically
write the `waiting_sessions` document AND update the table doc.

---

## 2.6 Assign an empty (available) table directly — walk-in seating

**Trigger:** Tap an **available** table → modal → "Assign".

Same as §2.5 except:
- `wasReserved = false` → no waiting session written.
- `comments` cannot be entered (the comment field only renders when
  `isOccupied || isReserved`, line 3239).

---

## 2.7 Close a Waiting (reserved) table

**Trigger:** Reserved table → modal → "Close".
This is the "guest didn't show up" / cancellation path.

**Validation** (`_handleClose` line 3586-3615):
1. If `_currentTable.status == reserved` AND `_commentController.text.trim().isEmpty`:
   - Set `_showCommentError = true` → red error text "Please enter a comment
     before closing".
   - **Abort** — do not close.
2. Comment text-controller listener (`initState` line 3019-3025) automatically
   clears the error when the user types.

**State transition (when validation passes):**
- `status` = `available`
- Every other field reset to `null` (including `comments`).

**⚠ Note:** The "Close" path is also used by some Available card UIs (when a
reserved table is closed; the available card itself doesn't render a Close
button — it renders the "+ Add" button instead — but the dialog's "Close"
button is **only** visible when `isReserved` evaluates true).

**The comment that was entered just before closing is NOT persisted** — it's
wiped along with everything else. This is a **deliberate Flutter choice**;
documented; we will preserve it.

---

## 2.8 Clear an occupied (Seated) table

**Trigger:** Two paths:
- (a) "Clear" button on the small inline card footer (`_buildBottomButtons`
  for occupied tables, line 2898-2920) — calls `_clearTable`.
- (b) The dialog's "Clear" button when shown (currently commented out in the
  occupied branch, line 3415-3455 — replaced by "Reserve" + "Reassign" buttons,
  line 3458-3527).

**Steps** (`_clearTable` line 2640-2664):
1. Find the table by `id` in `tables`.
2. Replace it with a fresh `Table(id, status=available)` and every other field
   `null`.
3. `_saveTableState()`.

**⚠ Important nuance**: `_clearTable` does **NOT** save a waiting session.
The occupied → available transition through this path loses the occupied
duration. The "Reassign" and "Reserve from Occupied" flows (§2.10) do save
the occupied duration as a waiting session.

This is a **known behaviour difference** in the Flutter app. We will preserve
it during migration; logged as Risk R-02.

---

## 2.9 Reassign an occupied table (new party seated at same table)

**Trigger:** Occupied table → modal → "Reassign".

**Steps** (`handleReassign` line 3685-3722):
1. If `occupiedTime != null`, compute
   `previousSeconds = now - occupiedTime` and call
   `saveWaitingTime(id, previousSeconds)`
   → writes under key **`waitingtime_<id>`** ⚠ (note the missing underscore).
2. Update guests / table number / location from form.
3. `occupiedTime = now`, `elapsedTime = "0 Min"`, `status` stays `occupied`.

**Migration parity rule:** The new `POST /api/tables/{id}/reassign` writes a
`waiting_sessions` doc with `type: "occupied"` AND updates the table doc,
atomically.

---

## 2.10 Reserve from occupied (downgrade)

**Trigger:** Occupied table → modal → "Reserve".

**Steps** (`handleReserveFromOccupied` line 3641-3682):
1. Same as §2.9 step 1 (saves occupied duration to `waitingtime_<id>`).
2. `status` = `reserved`.
3. `waitingStartTime = now`, `waitingTime = "0s"`, `reservationTime = now`.
4. `occupiedTime = null`, `elapsedTime = null`.

---

## 2.11 Add a dynamic (extra) table — NR section

**Trigger:** After breakfast starts, tap the "+ Add Extra Table" tile at the
bottom of the grid (`_buildAddDynamicTableButton` line 1996).

**Steps** (`_showAddDynamicTableDialog` line 2020-2110):
1. Dialog with a single text field "Enter Table No. or Name (Default: WC)".
2. On submit:
   - If text is empty → name = `"WC-<N+1>"` where N = count of tables whose
     id starts with `"WC"`.
   - Else name = trimmed text.
3. Append `Table(id: name, status: available, isDynamic: true)` to `tables`.
4. `_saveTableState()`.

**Notes:**
- Dynamic tables **bypass** `_migrateTableIds` (line 314-315) — their custom
  ID is preserved verbatim.
- Sorted by string `id.compareTo` in the **Waiting** sort tie-break and in
  the section bucketing fallback (they never match any range and are routed
  to the NR bucket instead, line 1607-1612).

---

## 2.12 Remove a dynamic table

A dynamic table is removed when **either**:
- It is "Closed" or "Cleared" while it is occupied → the `onUpdate` callback
  detects `updatedTable.isDynamic && status == available` and **removes** it
  from the list rather than updating it (line 2858-2862).
- The "Reset All Tables" action is performed (§2.13).

This is a meaningful UX behaviour: the NR section auto-shrinks back to zero
when service ends or when extra tables empty out.

---

## 2.13 Reset all tables

**Trigger:** Tap "Reset" in the AppBar → confirm in dialog.

**Steps** (`_resetAllTables` line 2732-2763):
1. `_breakfastStarted = false`.
2. Clear `_selectedTables`, `_tableCategories`, `_activeCategoryFilters`.
3. **Remove every `table.isDynamic == true`** from `tables`.
4. For each remaining table, replace with a fresh `Table(id, available)`.
5. `_saveTableState()` + `_saveBreakfastState()`.

**⚠ Note:** Waiting-time sessions (`waiting_time_*` / `waitingtime_*`) are
**NOT** cleared. The README explicitly says: "Waiting time data in reports is
preserved". This is critical and must be preserved.

---

## 2.14 Filter & search workflows

See §06 (dedicated document). Summary:

- **Mode tab** (`Not Arrived`/`Waiting`/`Seated`/`null`) filters by status.
- **Search field** matches against `id` (with format-normalisation for `R#`
  prefix) using `contains` — case-insensitive.
- **Category filter chips** (VIP/Email/Complain) apply **OR** logic — a table
  is shown if it has **any** of the active filter categories.

---

## 2.15 Reporting workflow

**Trigger:** Tap the blue chart icon in the AppBar → opens `ReportScreen`.

**Steps** (`report_screen.dart`):
1. `_loadWaitingTimes()` scans all SharedPreferences keys for those
   prefixed `waiting_time_`. (Does **NOT** scan `waitingtime_` — bug R-01.)
2. Parses each entry as `"<seconds>|<ISO>"` (or fallback: just `<seconds>` →
   timestamp = now).
3. Builds `Map<String, List<WaitingTimeSession>> allWaitingTimes`.
4. `_filterByDate()` between `fromDate` and `toDate` (inclusive, normalised
   to start-of-day).
5. Tab 1: per-room sessions list + day average/max/min summary cards.
6. Tab 2: per-day aggregation.
7. Excel export buttons → `excel_report.dart` functions.

**Migration parity rule:** `GET /api/reports/current-date?from=YYYY-MM-DD&to=YYYY-MM-DD`
returns the same shape; `GET /api/reports/day-wise?...` returns day-bucketed
data. Excel/CSV/PDF generated server-side.

---

## 2.16 Workflow dependencies (high-level)

```
            ┌────────────────────────────┐
            │   App startup / restore    │
            └─────────────┬──────────────┘
                          │
                          ▼
       ┌──────────────────────────────────┐
       │  Pre-breakfast: tag categories   │  ← multi-select + checkboxes
       └─────────────┬────────────────────┘
                     ▼
            ┌────────────────────────┐
            │     Start breakfast    │  ← gate flag
            └──────────┬─────────────┘
                       ▼
   ┌───────────────────┴────────────────────┐
   │            Operational mode             │
   ├───────────────┬─────────────────────────┤
   │  Reserve      │   Assign (walk-in)      │
   │     │         │        │                │
   │     ▼         │        ▼                │
   │  Waiting ────►   Seated                 │
   │     │  (assign) │   │                   │
   │     ▼           │   ▼                   │
   │   Close         │  Reassign / Reserve   │
   │   (back to     │   (writes sessions)   │
   │    available)  │      │                 │
   │                │      ▼                 │
   │                │   Clear / Close ──►    │
   │                │   (back to available)  │
   └────────────────┴─────────────────────────┘
                       │
                       ▼
              ┌────────────────────┐
              │  Reset all tables  │  ← wipes everything
              └────────────────────┘                except waiting_time_* keys
```

This diagram is replicated in §03 with explicit allowed transitions and
side-effects.
