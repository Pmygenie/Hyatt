# 05 — State Management & Timers

## 1. Current architecture (Flutter)

### 1.1 The single source of truth

`_RestaurantHomePageState` (a `StatefulWidget`) holds **all** UI state in a
handful of instance variables:

```dart
List<Table> tables;                       // 180+ entities
bool _breakfastStarted;
Set<String> _selectedTables;
Map<String, Set<String>> _tableCategories;
Set<String> _activeCategoryFilters;
String? selectedMode;                     // not persisted
TextEditingController _searchController;  // not persisted
bool _isSearchExpanded;                   // not persisted
```

Mutations go through `setState(() { ... })` — which triggers a **full
re-render** of the screen. The tree includes every card, every divider, every
chip. Flutter's element-recycling mitigates the cost for ~200 cards but it is
still wasteful, especially when only a few cards' timer text needs updating.

### 1.2 Persistence triggers

Every mutating action calls one (or both) of:

| Function | What it writes | Approximate latency |
|----------|----------------|--------------------|
| `_saveTableState()` | `tables_state` (the full JSON list) | ~10-50ms |
| `_saveBreakfastState()` | `breakfast_started`, `selected_tables`, `table_categories`, `active_category_filters` | ~5-20ms |

Both are `async` (`Future<void>`) but are **fire-and-forget** in most callers —
the UI updates synchronously via `setState` first, then the disk write
trails. This is acceptable on a single device but creates **race conditions**
in a multi-client REST world; see Risk R-03.

### 1.3 The timer

`_startTimer()` at line 465-494 is a **recursive `Future.delayed`** loop:

```dart
void _startTimer() {
  Future.delayed(const Duration(seconds: 1), () {
    if (mounted) {
      setState(() {
        for (var table in tables) {
          if (table.status == TableStatus.occupied && table.occupiedTime != null) {
            table.elapsedTime = '${elapsed.inMinutes} Min';
          }
          if (table.status == TableStatus.reserved && table.waitingStartTime != null) {
            // formats as "X Min Ys" or "Ys"
          }
        }
      });
      _startTimer();  // recurse forever
    }
  });
}
```

**Properties**:
- Fires every 1s.
- Does a **full `setState`** even if nothing changed.
- Updates the *string fields* `elapsedTime` / `waitingTime` on the in-memory
  Dart objects — but **never persists them** to disk (only the `*Time`
  `DateTime` values are persisted).
- On app restart, the strings start as `null` and the next tick recomputes
  them.

**Implication for migration**: the timer ticking is purely cosmetic — the
*authoritative* state is the `DateTime` (start time). We replicate this in
React without ever round-tripping the tick to the server.

---

## 2. Migration: state management in React

### 2.1 Recommended primitives

| Concern | Recommendation | Why |
|--------|----------------|-----|
| Global app state | **Zustand** (single store, slices) | Minimal API, no provider, selector-based subscriptions → per-card re-renders |
| Server cache | **TanStack Query (React Query) v5** | Polling, deduping, optimistic updates |
| Forms | **React Hook Form** + Zod | Tight integration with shadcn/ui |
| Local UI state | `useState` / `useReducer` | Per-component |
| Timer ticks | **One `setInterval` in a root `<TimerProvider>`** that bumps a `tick: number` value in a Zustand store; cards derive their own display string from `Date.now() - startTime`. | Avoid per-card intervals; avoid prop drilling. |

> **Why not Redux?** The app has no time-travel needs and few cross-cutting
> reducers; Zustand's footprint is ~1KB and the boilerplate is dramatically
> lower. The state-shape itself is small (~180 docs + global flags).

> **Why not Context-only?** Tapping any card would re-render every other card
> because Context propagation is by reference equality on the root value.

### 2.2 Store shape (proposed)

```ts
// /app/frontend/src/store/useAppStore.ts
type Table = {
  code: string;
  status: 'available' | 'reserved' | 'occupied';
  // ...all the fields from §04 …
  waitingStartTime?: string;   // ISO
  occupiedTime?: string;       // ISO
};

type AppStore = {
  // Server-mirrored data
  tables: Record<string, Table>;          // keyed by code for O(1) updates
  breakfastStarted: boolean;
  selectedTables: Set<string>;
  activeCategoryFilters: Set<string>;

  // Pure UI state
  selectedMode: 'Not Arrived' | 'Waiting' | 'Seated' | null;
  searchQuery: string;
  isSearchExpanded: boolean;

  // Ticker
  tick: number;                            // monotonically increasing, +1 every second

  // Actions (thin wrappers around React Query mutations)
  upsertTable: (t: Table) => void;
  setBreakfastStarted: (v: boolean) => void;
  toggleSelectedTable: (code: string) => void;
  setActiveCategoryFilters: (s: Set<string>) => void;
  setSelectedMode: (m: AppStore['selectedMode']) => void;
};
```

### 2.3 Per-card subscription pattern

```tsx
// TableCard.tsx — re-renders ONLY when its own table OR the global tick changes
function TableCard({ code }: { code: string }) {
  const table = useAppStore((s) => s.tables[code]);
  const tick  = useAppStore((s) => s.tick);   // bumped every 1s by TimerProvider

  // Derived display values
  const elapsedMin = useMemo(() => {
    if (table.status !== 'occupied' || !table.occupiedTime) return null;
    return Math.floor((Date.now() - new Date(table.occupiedTime).getTime()) / 60000);
  }, [table.status, table.occupiedTime, tick]);

  // ...render
}
```

Zustand's shallow-compare selector means a card subscribed to `state.tables[code]`
only re-renders when **that** specific table changes, not when its
neighbour does. This is a strict improvement over Flutter's `setState`
re-render-the-world model.

### 2.4 Server cache & polling

```ts
// useTables.ts — replaces the SharedPreferences load
function useTables() {
  return useQuery({
    queryKey: ['tables'],
    queryFn: api.listTables,
    refetchInterval: 10_000,        // 10s polling for multi-device sync
    refetchOnWindowFocus: true,
    staleTime: 5_000,
  });
}
```

When the user mutates a table (e.g. assigns), we do an **optimistic update**
plus the REST call, plus a query invalidation:

```ts
const queryClient = useQueryClient();
const assign = useMutation({
  mutationFn: (input) => api.assign(input.tableCode, input.body),
  onMutate: async (input) => {
    await queryClient.cancelQueries({ queryKey: ['tables'] });
    const previous = queryClient.getQueryData<Table[]>(['tables']);
    queryClient.setQueryData<Table[]>(['tables'], (old = []) =>
      old.map(t => t.code === input.tableCode ? { ...t, status: 'occupied', ...input.body } : t)
    );
    return { previous };
  },
  onError: (_e, _v, ctx) => queryClient.setQueryData(['tables'], ctx?.previous),
  onSettled: () => queryClient.invalidateQueries({ queryKey: ['tables'] }),
});
```

### 2.5 Timer provider

```tsx
// TimerProvider.tsx — mounted once at app root
export function TimerProvider({ children }: PropsWithChildren) {
  const bump = useAppStore((s) => s.bumpTick);
  useEffect(() => {
    const id = window.setInterval(bump, 1000);
    return () => window.clearInterval(id);
  }, [bump]);
  return <>{children}</>;
}
```

The timer is **purely client-side**. The server never returns a "current
elapsed minutes" — only `waiting_start_time` / `occupied_time`. This is the
Flutter parity rule (the server's job is **start-time authority**, not
*tick* authority).

---

## 3. Persistence timing (REST analog of SharedPreferences saves)

Flutter calls `_saveTableState()` synchronously after each `setState`. The
analog in the React migration is:

| Trigger | REST call | Optimistic update? |
|---------|-----------|--------------------|
| Reserve | `POST /api/tables/{code}/reserve` | Yes |
| Assign  | `POST /api/tables/{code}/assign`  | Yes |
| Close   | `POST /api/tables/{code}/close`   | Yes |
| Clear   | `POST /api/tables/{code}/clear`   | Yes |
| Reassign | `POST /api/tables/{code}/reassign` | Yes |
| Reserve-from-occupied | `POST /api/tables/{code}/reserve-from-occupied` | Yes |
| Add dynamic | `POST /api/tables` | Yes |
| Bulk categories | `POST /api/tables/categories/bulk` | Yes |
| Toggle filter chip | `PATCH /api/app/state {active_category_filters}` | Yes (debounced 200ms) |
| Set selected_tables | `PATCH /api/app/state {selected_tables}` | Yes (debounced 200ms) |
| Start breakfast | `POST /api/app/start-breakfast` | Yes |
| Reset | `POST /api/app/reset` | Yes |
| Change mode tab | **no REST call** (purely client UI) | n/a |
| Type in search | **no REST call** (client-side filter) | n/a |

The PATCH calls are debounced so rapid clicking on filter chips doesn't
hammer the backend.

---

## 4. Rebuild / update triggers (summary)

| Trigger | Flutter behaviour | React migration |
|---------|------------------|------------------|
| 1s timer tick | full screen `setState` | one `tick` state bump; only timer-aware cards re-render |
| Tap a card | full screen `setState` (selection or open dialog) | local card click → store update |
| Type in search | full screen `setState` via controller listener | `searchQuery` slice; only grid re-renders |
| Toggle filter chip | full screen `setState` + `_saveBreakfastState` | toggle slice + debounced PATCH |
| Submit modal | full screen `setState` + `_saveTableState` (+ maybe waiting-time write) | optimistic store update + mutation |
| App restart | `_loadTableState` + `_loadBreakfastState` in initState | `useQuery(['tables'])` + `useQuery(['app_state'])` on mount |
| Reset | full screen `setState` + clears + saves | mutation + invalidate |

---

## 5. Why this preserves Flutter behaviour

- All state is **server-anchored** but **client-cached**, mirroring SharedPrefs.
- Timer math is **identical** (`now - waitingStartTime`).
- The "save after every mutation" rhythm becomes "REST after every mutation"
  — no behavioural change visible to the hostess.
- Mode tab / search / search-expanded state remain **purely client-side and
  non-persistent**, exactly like Flutter.
