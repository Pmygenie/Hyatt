# 23. Phase F — Reservation & Seating Workflow UI Spec

> Frozen design specification for Phase F. Captures the locked decisions
> made during kickoff (2026-05-29) and the concrete component contract
> the React frontend implements.
>
> Companion: `docs/22_card_design_spec.md` (visual chrome) and
> `docs/CHANGELOG.md` (Δ-05, Δ-06, Δ-07).

---

## 1. Scope

Phase F transforms the read-only Phase E grid into a fully interactive
hostess workstation. Three dialog variants drive the table state machine,
plus dynamic table creation, pre-breakfast category tagging, and service
lifecycle controls.

**Zero backend changes.** All 14 endpoints from Phase D / D' are consumed
as-is.

---

## 2. Locked Design Decisions

| # | Topic | Decision |
|---|---|---|
| 1 | Close-form comment field | Single-line `<Input>` (not multi-line textarea) |
| 2 | Reserved/Occupied dialog initial state | **Pre-fill** with current reservation data (`adult`, `children`, `comments`, `location_type`, `table_number`) |
| 3 | Reserve-from-Occupied semantics | **Same-party edit** — pre-filled form so hostess only adjusts what changed; backend behaviour unchanged (still clears `occupied_time` and sets fresh `reservation_time`) |
| 4 | Location field | Maps to existing `location_type: "indoor" \| "outdoor"` enum — no payload change |
| 5 | "Room Number" label in dialog header | Displays the table's `code` (e.g. `R#012`, `T-12`) — no new `room_number` field is introduced |

See CHANGELOG Δ-05 for the canonical record.

---

## 3. Component Map

```
frontend/src/
├── api/
│   └── mutations.js                       # axios POST helpers (10 endpoints)
├── hooks/
│   └── useTableMutations.js               # TanStack mutation wrappers + 409 toast
├── store/
│   └── useSelectionStore.js               # Zustand: selectedCodes[]
├── components/
│   ├── dialog/
│   │   ├── TableDialog.jsx                # shell + status router
│   │   ├── DialogFieldGroup.jsx           # shared body fields
│   │   ├── AvailableForm.jsx              # Reserve · Assign
│   │   ├── ReservedForm.jsx               # Assign · Close
│   │   ├── OccupiedForm.jsx               # Reserve · Reassign · Clear
│   │   └── AddDynamicTableDialog.jsx      # Cancel · Add (orange)
│   ├── category/
│   │   └── CategoryMultiSelectPanel.jsx   # tristate VIP/Email/Complain
│   ├── controls/
│   │   ├── LifecycleButtons.jsx           # StartBreakfast + Reset (with confirm)
│   │   └── AddExtraTableButton.jsx        # full-width footer button
│   └── card/
│       └── TableCard.jsx                  # adds click router (select vs dialog)
└── pages/
    └── HomePage.jsx                       # mounts CategoryMultiSelectPanel pre-breakfast
```

---

## 4. Dialog Shell — Visual Contract

```
┌──────────────────────────────────────────────┐
│  ROOM NUMBER                          [ ✕ ]  │
│  R#012                                       │
├──────────────────────────────────────────────┤
│  Table Number  [ ___________________ ]       │
│  Adult         [ ___________________ ]       │
│  Children      [ ___________________ ]       │
│  Comment*      [ ___________________ ]       │  ← only Reserved/Occupied
│  Location      ( ◉ Indoor )  ( ◯ Outdoor )   │
├──────────────────────────────────────────────┤
│              [ Action 1 ]  [ Action 2 ] ...  │
└──────────────────────────────────────────────┘
```

| Element | Spec |
|---|---|
| Header label | "ROOM NUMBER" — uppercase, 12px, `#6B7280` |
| Header code | 18px bold, `#1A1A1A` |
| Close icon | Lucide `X`, 20px, hover bg `gray-100` |
| Body padding | `px-5 py-4`, `space-y-4` |
| Field labels | 12px, `#6B7280`, above input |
| Inputs | shadcn `<Input>`, single-line everywhere (decision #1) |
| Location | shadcn `<RadioGroup>` with two pill items |
| Footer | `flex justify-end gap-3 px-5 py-4 border-t` |
| Border colour | `#E5E7EB` |

### Variant button matrix

| Variant | Status filter | Buttons (left → right) | Required field |
|---|---|---|---|
| Available | `available` | `Reserve` 🟡 · `Assign` 🟢 | — |
| Reserved | `reserved` | `Assign` 🟢 · `Close` 🔴 | `comments` (Close only) |
| Occupied | `occupied` | `Reserve` 🟡 · `Reassign` 🟢 · `Clear` ⚪ | — |

### Button colour spec

| Button | Background | Text | Hover |
|---|---|---|---|
| Reserve | `#F5C518` | `#1A1A1A` | `#E0AE00` |
| Assign | `#16A34A` | `#FFFFFF` | `#15803D` |
| Close | `#DC2626` | `#FFFFFF` | `#B91C1C` |
| Clear | `#888888` | `#FFFFFF` | `#6B7280` |
| Reassign | `#16A34A` | `#FFFFFF` | `#15803D` |

---

## 5. Card Click Routing

```
TableCard.onClick
  ├── breakfast_started === false  → useSelectionStore.toggle(table.code)
  └── breakfast_started === true   → setDialogOpen(true)

OccupiedCard "Clear" bar.onClick   → useClearTable.mutate(...) + e.stopPropagation()
```

Selection visual: blue border `#2196F3`, 2px solid, **overrides** category
border colour. Background tint preserved (per `docs/22_card_design_spec.md §2.6`).

---

## 6. Pre-Breakfast Category Multi-Select

### Visibility

```
selectedCodes.length > 0 AND breakfast_started === false
```

When breakfast starts, the panel unmounts and selection is cleared.

### Tristate logic

Per category C against the current selection S:

```
checked       iff  ∀ t ∈ S, C ∈ t.categories
unchecked     iff  ∀ t ∈ S, C ∉ t.categories
indeterminate otherwise
```

### Toggle action

```
add = (currentTri !== true)
POST /api/tables/categories/bulk
  { codes: [...selectedCodes], category, add }
```

A single bulk call applies/removes the category to/from all selected tables
at once.

---

## 7. Add Extra Table

### Button visibility

```
visible = breakfast_started === true
       && status_filter   === none
       && category_filter === none   ← Phase H (currently always inactive)
       && search_query    === empty  ← Phase H (currently always inactive)
```

### Placement

Full-width card, last child of `<TableGrid>` (after the NR section
divider). Border: `1px dashed #BDBDBD`, radius 12px, white background.

### Dialog

- Title: **Extra Table Name** (left-aligned, 18px, weight 600)
- Divider: 1px `#E5E7EB`
- Single `<Input>` with placeholder `Enter Table No. or Name(Default - WC)`
- Buttons: `Cancel` (outline) · `Add` (orange `#F97316`)
- Empty submit → backend assigns `WC-{N+1}` per PRD #7
- `Enter` submits, `ESC` cancels

---

## 8. Service Lifecycle Controls

Mounted inside `<AppBar>` based on `appState.breakfast_started`:

| State | Button shown | API |
|---|---|---|
| `false` | Start Breakfast (yellow) | `POST /api/app/start-breakfast` |
| `true` | Reset (outline) | `POST /api/app/reset` (after confirm) |

### Reset confirmation copy

> All reservations and seated tables will be cleared. Dynamic tables will
> be removed. **Reports remain intact** — waiting sessions are preserved
> for analytics.

---

## 9. Optimistic Concurrency (Δ-06)

Every state-machine mutation sends:

```
If-Match: <table.version>
```

Backend behaviour (Phase D): returns `409 Conflict` if the stored version
does not match.

Frontend behaviour:

```
onError: error => {
  if (error.response?.status === 409) {
    toast.error("Table state changed — refreshing");
    queryClient.invalidateQueries({ queryKey: ['tables'] });
  } else {
    toast.error(error.response?.data?.detail ?? error.message);
  }
}
```

No silent retry — surface conflicts to the hostess.

---

## 10. Toast Surface

Sonner `<Toaster richColors position="top-right" />` mounted in `App.js`.

Used by:
- 409 conflicts (`error`)
- Generic mutation errors (`error`)
- (Reserved for future: success confirmations on Reset and Dynamic create)

---

## 11. Out of Scope (deferred to Phase G/H)

- 1-second timer tick for Reserved/Occupied card display refresh
- 10-second polling on `useTables`
- Status mode tabs (Not Arrived / Waiting / Seated)
- Search field + filter chips
- "Waiting" mode horizontal scroll layout
- Backend `app_state.selected_tables` synchronisation (currently the
  selection store is client-only; future phases may sync for multi-device)
