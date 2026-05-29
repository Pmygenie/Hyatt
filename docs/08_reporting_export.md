# 08 — Reporting & Export

## 1. Flutter behaviour

`report_screen.dart` provides a 2-tab modal screen.

### Tab 1 — Current Date Report

| Column | Aggregation |
|--------|-------------|
| Room (table id) | grouped key |
| Sessions | count of `WaitingTimeSession`s in `[fromDate, toDate]` |
| Average Time | `total_seconds // n` |
| Max Time | max |
| Min Time | min |

Below the table, three summary cards: Day Average, Day Max, Day Min,
computed across **all** rooms in the filter window.

Default `fromDate = toDate = today`.

### Tab 2 — Day Wise Report

Same data, but bucketed by **session date** (`session.timestamp.date()`).

### Excel export

`excel_report.dart` writes:

- **Sheet "Current Date Report"** (`exportCurrentDateReportToExcel`):
  - Headers `Room, Sessions, Average Time, Max Time, Min Time`
  - For each room: blank row → orange-coloured Room cell + summary → indented
    `"  Session N"` rows with timestamp & duration.
- **Sheet "Day Wise Report"** (`exportDayWiseReportToExcel`):
  - Headers `Date, Total Rooms, Total Sessions, Average Time, Max Time, Min Time`
  - One row per day in the range.

File is saved to:
- Android 10+: `Downloads/Report_CurrentDate_2024-09-04.xlsx` via the native
  `MediaStore` MethodChannel.
- Older Android: same path via `path_provider` + `permission_handler`.
- iOS / desktop: app documents directory.

After saving, `open_file.open(...)` opens the XLSX in the default viewer.

### Date filtering

`_filterByDate` (`report_screen.dart:160-191`):
- Normalises `fromDate` and `toDate` to start-of-day.
- Includes sessions where `sessionDate.day ∈ [fromDate, toDate]` inclusive.
- Calls `setState({ filteredWaitingTimes })`.

### From-date / to-date pickers

Standard Material `showDatePicker` (line 193-229) with cross-validation:
- `firstDate` for to-date = `fromDate`
- `lastDate` for from-date = `toDate`
- If user picks an out-of-range value, the other end is auto-adjusted.

## 2. Migration

### 2.1 Endpoints

| Method | Path | Description |
|--------|------|-------------|
| `GET`  | `/api/reports/current-date?from=YYYY-MM-DD&to=YYYY-MM-DD` | Per-table summary + per-session list |
| `GET`  | `/api/reports/day-wise?from=YYYY-MM-DD&to=YYYY-MM-DD` | Per-day aggregation |
| `GET`  | `/api/reports/current-date/export?from=...&to=...&format=xlsx\|csv\|pdf` | Streamed download |
| `GET`  | `/api/reports/day-wise/export?from=...&to=...&format=xlsx\|csv\|pdf` | Streamed download |

### 2.2 Backend implementation

```python
# backend/services/reports_service.py
async def current_date_report(from_d: date, to_d: date) -> CurrentDateReport:
    pipeline = [
        {"$match": {"timestamp": {
            "$gte": datetime.combine(from_d, time.min, tzinfo=timezone.utc),
            "$lte": datetime.combine(to_d,   time.max, tzinfo=timezone.utc),
        }}},
        {"$group": {
            "_id": "$table_code",
            "sessions": {"$push": {
                "seconds": "$seconds",
                "timestamp": "$timestamp",
                "type": "$type",
            }},
            "n": {"$sum": 1},
            "avg": {"$avg": "$seconds"},
            "max": {"$max": "$seconds"},
            "min": {"$min": "$seconds"},
        }},
        {"$sort": {"_id": 1}},
    ]
    rows = [r async for r in db.waiting_sessions.aggregate(pipeline)]
    return rows
```

The aggregation runs in-Mongo, scales to many days, and returns the same
shape the Excel writer expects.

### 2.3 Generation libraries

| Format | Library | Why |
|--------|---------|-----|
| XLSX | `openpyxl` (or `XlsxWriter`) | Pure Python, supports cell colours (orange room cells), formulas if we ever need them |
| CSV  | Python `csv` stdlib | Trivial; UTF-8 BOM optional |
| PDF  | `reportlab` (or `WeasyPrint` from HTML template) | `reportlab` for tabular; `WeasyPrint` for a nicer look |

### 2.4 Endpoint behaviour

- `Content-Disposition: attachment; filename="Report_CurrentDate_2024-09-04.xlsx"`
- File built **in memory** with `io.BytesIO` and streamed back via
  `StreamingResponse`.
- No file persisted on the server (statelessness preserved).

### 2.5 React side

```tsx
// ReportPage.tsx
const { data } = useQuery({
  queryKey: ['report', 'current', from, to],
  queryFn: () => api.getCurrentDateReport(from, to),
});

// Export buttons:
<Button onClick={() => window.open(`/api/reports/current-date/export?from=${from}&to=${to}&format=xlsx`)}>Excel</Button>
<Button onClick={() => window.open(`/api/reports/current-date/export?from=${from}&to=${to}&format=csv`)}>CSV</Button>
<Button onClick={() => window.open(`/api/reports/current-date/export?from=${from}&to=${to}&format=pdf`)}>PDF</Button>
```

(Or `useMutation` + `Blob` if we want a programmatic download with progress.)

### 2.6 Excel parity rules

The migrated XLSX must visually match the Flutter output for the
"Current Date Report" sheet:

- Column widths: `[20, 15, 18, 18, 18]` (chars).
- Headers in row 1 (1-indexed).
- One blank row between rooms.
- The first cell of each room's summary row coloured `#FF6600` (orange).
- Session rows start with two literal spaces: `  Session 1`.
- Time format: `_format_time(seconds)` → `"Xh Ym Zs"`, `"Ym Zs"`, or `"Zs"`.

```python
# Excerpt from openpyxl writer
ws['A1'] = 'Room';  ws['B1'] = 'Sessions';  ws['C1'] = 'Average Time'
ws['D1'] = 'Max Time';  ws['E1'] = 'Min Time'
ws.column_dimensions['A'].width = 20
# ... etc

orange = Font(color="FF6600")
for room in sorted_rooms:
    ws.append([""] * 5)               # blank gap row
    summary_row = ws.append([room.code, room.n,
                             fmt(room.avg), fmt(room.max), fmt(room.min)])
    ws.cell(row=summary_row, column=1).font = orange
    for i, s in enumerate(room.sessions, 1):
        ws.append([f"  Session {i}", fmt_dt(s.timestamp), fmt(s.seconds), "", ""])
```

### 2.7 CSV format

Same column order, no styling, no blank-row gaps (CSV consumers don't expect
them). Each row is a separate "table summary or session":

```csv
Room,Sessions,Average Time,Max Time,Min Time,Session #,Session Time,Session Duration
R#012,3,2m 15s,3m 40s,55s,,,
R#012,,,,,1,9:42 AM,55s
R#012,,,,,2,10:11 AM,3m 40s
R#012,,,,,3,11:08 AM,2m 50s
```

(Or — alternative — two separate CSVs: `summary.csv` and `sessions.csv`. We
default to the single CSV with combined rows for parity with XLSX layout.)

### 2.8 PDF format

A clean A4 portrait layout with:
- Title: "Waiting Time Report"
- Subtitle: "From {from} to {to}"
- Summary band (3 cards: Day Avg / Max / Min)
- Per-room table (Room | Sessions | Avg | Max | Min)
- Optional per-session detail (collapsible — implemented as separate page)

Implementation: `reportlab` with `Table` flowable.

## 3. Performance considerations

- Mongo aggregation does the heavy lifting; the Python loop only formats.
- 200 rooms × 5 sessions/day × 30 days = 30,000 docs. Aggregation < 100ms on
  a free-tier Atlas.
- File generation is in-memory; for very large ranges (e.g. 1 year) we should
  paginate the PDF or chunk the CSV; XLSX is OK because openpyxl streams to
  `BytesIO`.

## 4. Acceptance criteria for parity

✅ Identical column headers, order, types.
✅ Identical sort order (room ascending; sessions in chronological order).
✅ Orange Room cell in XLSX.
✅ Same time-formatting helper (`fmt_time(seconds)` → `Xh Ym Zs` etc.).
✅ Same date-range inclusive semantics.
✅ Same default "today" range when the page opens.
✅ NEW: includes `type == "occupied"` sessions (bug R-01 fix) — surfaced in
  the per-session list with a small "type" badge in the UI but **merged** in
  the room summary so totals are right.

## 5. UI parity

The React `<ReportPage>` should keep:
- Two **tabs** (`Current Date` / `Day Wise`).
- Two **date pickers** with cross-validation.
- Three **summary cards** (Avg / Max / Min) with the same colour scheme:
  - Avg → blue
  - Max → red
  - Min → green
- One **list/table** showing per-room sessions, indented.
- Three **export buttons** (Excel / CSV / PDF).

Component map (see §20) routes each Flutter widget to its React counterpart.
