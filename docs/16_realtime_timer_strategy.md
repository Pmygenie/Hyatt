# 16 — Real-time & Timer Strategy

> **User decision (recorded):** **Client-side timers + REST polling** —
> the same model as Flutter, no WebSockets/SSE in v1.

## 1. Why this is the right choice for v1

- The Flutter app already works this way (a per-app local timer; no network).
- Single device per hostess → no real-time multi-device sync needed.
- WebSockets add operational complexity (sticky sessions, reconnection,
  heartbeat) and infra cost for negligible benefit at this scale.
- Adding live sync is **additive** later — no schema changes required.

## 2. The two clocks

```
   ┌────────────────────────────┐     ┌────────────────────────────┐
   │     SERVER (FastAPI)       │     │       CLIENT (React)       │
   │                            │     │                            │
   │  - Returns ISO 8601 UTC    │ ──► │  - Stores ISO strings as-  │
   │    `waiting_start_time`,   │     │    is in Zustand store     │
   │    `occupied_time` on      │     │  - One global tick: bumped │
   │    each table response.    │     │    by `setInterval(1000ms)`│
   │  - NEVER computes          │     │  - Each card derives its   │
   │    elapsedMinutes /        │     │    own display string via  │
   │    waitingTime strings     │     │    `Date.now() - startTime`│
   │    as authoritative —      │     │    on every tick.          │
   │    those are display only. │     │                            │
   └────────────────────────────┘     └────────────────────────────┘
                  ▲                                  │
                  │                                  │ 10s polling
                  └──────────────────────────────────┘
                  GET /api/tables   (refetch on focus + every 10s)
```

The server is the **start-time authority**; the client is the **tick
authority**.

## 3. Detailed flow

### 3.1 On mount

```ts
// HomePage.tsx
useEffect(() => {
  // 1. Fetch tables + app_state on mount
}, []);
const { data: tables } = useQuery({
  queryKey: ['tables'],
  queryFn: api.listTables,
  refetchInterval: 10_000,
  refetchOnWindowFocus: true,
  staleTime: 5_000,
});
useTimerTick();  // mounts setInterval(1000) that bumps store.tick
```

### 3.2 In each card

```ts
function OccupiedCard({ code }: { code: string }) {
  const t = useAppStore((s) => s.tables[code]);
  const tick = useAppStore((s) => s.tick);

  const elapsed = useMemo(() => {
    if (!t.occupied_time) return '';
    const minutes = Math.floor((Date.now() - new Date(t.occupied_time).getTime()) / 60_000);
    return `${minutes} Min`;
  }, [t.occupied_time, tick]);    // recompute every tick

  // ...
}
```

The card subscribes to `state.tables[code]` (its own slice) and
`state.tick`. The selector means **other cards' updates do not re-render
this card**, but every card re-renders once per second when the tick bumps
— which is the same density as Flutter today.

### 3.3 When a mutation lands

The optimistic update path:

```
User clicks Assign
  ├─► setLocalDialogState  (immediate)
  ├─► api.assign(...)      (network call)
  │     └─► onMutate: setQueryData(['tables'], next)   ← optimistic
  │     └─► onError:    rollback to previous snapshot
  │     └─► onSettled:  invalidateQueries(['tables']) ← background refetch
  └─► dialog closes
```

The store update path:

```
queryClient.setQueryData(['tables'], next)
   ↓ (via setupQueryStoreSync subscriber)
useAppStore.setState({ tables: indexByCode(next) })
   ↓
Affected cards re-render (via Zustand selector)
```

### 3.4 Multi-device behaviour (today)

Two devices both open:
1. Device A reserves R#012.
2. Device B is currently showing R#012 as "available".
3. Within ~10 seconds, Device B's poll completes and the card updates.
4. If Device B clicks "Reserve" on R#012 in the meantime, the server
   returns `409 stale_or_invalid_state` with the current state. The mutation
   wrapper invalidates the query, refetches, and shows a toast: "Table
   already reserved by another device — refreshed."

This is **eventually consistent**, which is acceptable for v1. The 10s
polling interval is a tunable (`REACT_APP_POLL_INTERVAL_MS`).

## 4. Performance budget

| Operation | Target | Justification |
|----------|--------|----------|
| Tick bump | < 1ms | Just `setState({tick: t+1})` |
| Card re-render | < 0.1ms per card | Memoised; only the elapsed string updates |
| Full table poll | < 200ms | 177 docs ≈ ~110KB JSON |
| Mutation round-trip | < 150ms | Single doc `findAndModify` |
| Reports query | < 300ms | Mongo aggregation + JSON serialization |
| Excel export | < 2s | openpyxl on ~5k cells |

## 5. Fallback if polling is too aggressive

If 10s polling proves chatty (e.g. 4 hostesses on tablets):
- Increase to 30s.
- Add `If-Modified-Since` header on `GET /api/tables` returning **`304`** if
  no row has `updated_at` newer.
- Optionally, switch to a per-resource polling (poll **only** tables with
  active timers — `status in {reserved, occupied}`).

These are tunings, not architectural changes.

## 6. The future "real-time" upgrade path (NOT v1)

When/if the customer requests live sync:

1. Add a `GET /api/events?since=<eventId>` long-poll endpoint that returns
   table-change events.
2. Or — proper — add **Server-Sent Events** (`text/event-stream`) on
   `/api/events`. SSE is HTTP-friendly, works through proxies, doesn't need
   sticky sessions; auto-reconnects.
3. The client subscribes once on mount, dispatches store updates as events
   arrive, and **stops polling**.

The schema and endpoints designed in §13/§14/§15 are unchanged by this
upgrade. Only the *delivery* shape changes.

## 7. Mapping back to Flutter parity

| Flutter | React equivalent | Same behaviour? |
|--------|------------------|------------------|
| Recursive `Future.delayed(1s)` + setState | One `setInterval(1000)` + store.tick bump | ✅ Yes — 1Hz cosmetic refresh |
| Per-card elapsed string computed from absolute `DateTime` | Per-card elapsed string from absolute ISO timestamp | ✅ Yes |
| State persisted to SharedPreferences on each setState | State persisted to Mongo via REST | ✅ Yes — semantically identical |
| App restart: timers continue from stored start times | App reload: ditto | ✅ Yes |
| Single-device, no sync | Multi-device, 10s eventually-consistent | Δ improvement (acceptable) |

## 8. Test coverage for timing behaviour

Add Playwright tests that:
1. Reserve a table, freeze the clock with `page.clock.install()`, advance
   60s, verify the card shows `"1 Min 0s"` (the same string the Flutter
   timer produces).
2. Reload the page; verify the timer **continues** from the persisted
   start time (no reset to 0).
3. Open two tabs (sharing same backend), have tab A assign, verify tab B
   shows the new status within `< 12s` (10s poll + grace).
