# 06 — Search & Filtering

This document captures every filter / search rule in `_buildTableGrid`
(`main.dart:1564-1995`) so the React migration can reproduce them exactly.

## 1. Three independent filter dimensions

The grid's visible table set = intersection of three filters, applied in this
order:

1. **Status mode tab** (`selectedMode`)
2. **Search query** (`_searchController.text`)
3. **Category filter chips** (`_activeCategoryFilters`) — only when breakfast started.

If any filter rejects the row, the row is hidden. After filtering, results
are sorted (per mode) and grouped into sections.

## 2. Status mode filter

```dart
if (selectedMode == 'Not Arrived') keep iff status == available
if (selectedMode == 'Waiting')     keep iff status == reserved
if (selectedMode == 'Seated')      keep iff status == occupied
if (selectedMode == null)          keep all
```

(`main.dart:1568-1576`.)

The mode tab is **NOT persisted** across app restarts — `selectedMode`
starts at `null` every time (line 86, only commented-out default).

## 3. Search filter

`main.dart:1579-1590`:

```dart
final searchQuery = _searchController.text.toLowerCase().trim();
if (searchQuery.isNotEmpty) {
  final normalizedSearch = _formatRoomId(searchQuery);   // "5" → "R#005"
  final normalizedTableId = _formatRoomId(table.id);
  if (!normalizedTableId.toLowerCase().contains(normalizedSearch.toLowerCase())
   && !table.id.toLowerCase().contains(searchQuery)) {
    return false;
  }
}
```

### Semantics

- **Case-insensitive** (lowercases both sides).
- **Substring contains**, not prefix or exact.
- **Two predicates joined with OR**:
  - the *formatted* table id (always `R#NNN` for regular tables, raw for
    dynamic) contains the *formatted* query (which normalises raw numbers
    to `R#NNN`), **OR**
  - the raw table id contains the raw query.
- The OR covers:
  - User types `12` → matches `R#012`, `R#112`, `R#120`, etc. (normalised
    `R#012` is contained as substring inside `R#120`).
  - User types `wc` → matches `WC-1`, `WC-2`, dynamic tables — because
    `_formatRoomId("wc")` returns `R#000` (no digits → 0), and the raw
    fallback `table.id.toLowerCase().contains("wc")` saves us.

### ⚠ Edge cases the Flutter app has (and we will preserve)

- Typing `0` matches almost everything because `R#000` is a substring of
  `R#001`...`R#009`, `R#100`...`R#109`, etc. (Flutter behaviour: deliberate
  contains-match.)
- Typing `r` matches every regular table (all have `R#`).
- Typing `#` matches every regular table.

### The README claims search also includes `tableNumber` and `comments`

The README's "Advanced Search" section says search applies across:
- Table ID
- Table number (assigned)
- Comments

However the **actual Dart code only matches the `id`** (`table.id` /
`_formatRoomId(table.id)`). `tableNumber` and `comments` are NOT consulted.

**Migration decision**: we will preserve the **actual code behaviour**
(id-only search) for parity. If the user wants tableNumber/comments search,
it becomes an explicit Δ in a later phase.

## 4. Category filter chips

`main.dart:1593-1601`:

```dart
if (_activeCategoryFilters.isNotEmpty && _breakfastStarted) {
  final tableCategories = _tableCategories[table.id] ?? <String>{};
  if (!_activeCategoryFilters.any((filter) => tableCategories.contains(filter))) {
    return false;
  }
}
```

### Semantics

- **OR logic** (an `any()` call): table is shown if it has **any** of the
  active filter categories.
- **Only applies when `_breakfastStarted == true`** — chips don't render
  before breakfast starts.
- An **empty active-filters set** is treated as "no filter applied"
  (show all).

### Worked example

```
table.categories       = {vip, complain}
activeCategoryFilters  = {email, complain}

is_visible = activeCategoryFilters.any( cat => table.categories.contains(cat) )
           = {email IN {vip,complain}}? false
             OR
             {complain IN {vip,complain}}? true
           = true
```

## 5. Sorting after filtering

`main.dart:1657-1724`.

### 5.1 `Waiting` mode

- **Combine** regular tables + dynamic tables into one list (`filteredTables`).
- Sort **descending** by waiting seconds:
  - If `waitingStartTime != null`, use `(now - waitingStartTime).inSeconds`.
  - Else parse `waitingTime` string with regex (`"X Min Ys"` → seconds).
- Tie-break:
  - Both non-dynamic: by `extractNumber(id)` ascending.
  - Otherwise: by `id.compareTo` (lexicographic).

### 5.2 `Not Arrived` and `Seated` modes

- Sort regular tables ascending by `extractNumber(id)`.
- Dynamic tables are sorted separately (kept in their own NR section).

### 5.3 Default (no mode selected)

- Sort by **status priority** first:
  - `available` (0) → `reserved` (1) → `occupied` (2)
- Then by `extractNumber(id)` ascending.

> The README phrases this as "Empty first, then Reserved, then Occupied" —
> matches the code.

## 6. Section grouping (only when mode is `Not Arrived`, `Seated` or null)

After filtering+sorting, regular tables are bucketed into 5 sections by
numeric range (`main.dart:1761-1784`):

| Section | Range | Numbers |
|---------|-------|---------|
| 0 | R#001 – R#025 | 1-25 |
| 1 | R#104 – R#138 | 104-138 |
| 2 | R#203 – R#241 | 203-241 |
| 3 | R#301 – R#341 | 301-341 |
| 4 | R#403 – R#439 | 403-439 |

Between non-empty sections, a `DottedLine` divider is drawn (`buildDivider`,
line 1787-1797).

Dynamic tables go into a separate **"NR"** section that appears after
section 4 (line 1947-1978). The "NR" header is only shown when `selectedMode
== null` (line 1952-1960). The "Add Extra Table" button appears below NR only
when `selectedMode == null` (line 1981-1989).

### `Waiting` mode is special

In `Waiting` mode the screen renders as a **single horizontal scrolling row**
(no sections, no grid columns) using `ListView.builder` with horizontal
scroll (`main.dart:1854-1884` and the equivalent block at line 1734-1758
for the single-grid path). Migration preserves this layout.

## 7. Performance characteristics

- ~180 regular + N dynamic tables → ~200 cards max in practice.
- Filter is `O(N)`; sort is `O(N log N)` → fast on any device.
- The full re-filter runs on **every keystroke** in the search field
  (because `_searchController.addListener` calls `setState`).
- The full re-filter also runs on **every timer tick** because timer's
  `setState` rebuilds the whole `_buildTableGrid`. In React, our
  per-card-subscription pattern avoids this entirely (the filter only re-runs
  when the grid actually wants to re-paint).

## 8. Migration mapping

| Flutter | React |
|---------|-------|
| `_searchController.text` | `useAppStore(s => s.searchQuery)` |
| `selectedMode` | `useAppStore(s => s.selectedMode)` |
| `_activeCategoryFilters` | `useAppStore(s => s.activeCategoryFilters)` |
| `_formatRoomId(s)` | `formatRoomId(s: string): string` helper |
| `filteredTables.where(...)` | `useMemo` selector inside `<TableGrid/>` |
| Section bucketing | Same helper, returns `Record<number, Table[]>` |
| `DottedLine` between sections | `<hr className="border-t border-dashed border-gray-400 my-6" />` |
| Horizontal row in Waiting mode | `<div className="flex overflow-x-auto gap-2">` |

## 9. Test cases the React implementation must pass

A dedicated test fixture in `tests/filtering.test.ts` (Phase J) must cover:

1. Empty search + null mode + no filters → all tables shown.
2. Search `"12"` → matches `R#012`, `R#112`, `R#120`-`R#129`, `R#212`,
   `R#312`, `R#412`. Verify exact count.
3. Search `"wc"` → matches all `WC-*` dynamic tables (case-insensitive).
4. `Waiting` mode + filter `vip` → only reserved VIP tables, sorted by
   waiting duration descending.
5. `Seated` mode + filters `email` + `complain` → tables that are occupied
   AND tagged with email OR complain.
6. Reset clears all filter chips: visible tables = all available tables.
7. NR section appears only when `breakfastStarted && dynamicTables.length > 0`.
8. NR header label appears only when `selectedMode == null`.
9. "Add Extra Table" button visible only when `breakfastStarted &&
   selectedMode == null`.
