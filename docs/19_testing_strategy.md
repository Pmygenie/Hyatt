# 19 — Testing Strategy

## 1. Testing pyramid

```
                  ┌─────────────────────┐
                  │   E2E (Playwright)  │   ~12 user journeys
                  │       slow          │   - covers screen, real REST, real Mongo
                  └─────────────────────┘
              ┌───────────────────────────┐
              │ Integration (httpx + pyt) │  ~30 endpoints × 2-3 cases each
              │ Backend service-layer     │  - real Mongo (testcontainers or in-mem)
              └───────────────────────────┘
        ┌─────────────────────────────────────┐
        │ Unit (Vitest + pytest)              │  ~100+ small tests
        │ - pure helpers, time math, formatters│
        │ - Pydantic schemas, validators       │
        └─────────────────────────────────────┘
```

## 2. Backend tests (pytest)

### Layout

```
backend/tests/
├── conftest.py                  (Motor fixture + db_clean fixture)
├── test_state_machine.py        (every transition × 2)
├── test_categories.py           (bulk add/remove)
├── test_app_state.py            (start_breakfast, reset, patch)
├── test_dynamic_tables.py
├── test_reports.py              (aggregation correctness)
├── test_exports_xlsx.py         (parity with Flutter XLSX)
├── test_exports_csv_pdf.py
├── test_search_filter.py        (server-side regex correctness)
└── test_concurrency.py          (two parallel mutations on same table)
```

### Key fixtures (conftest.py)

```python
@pytest.fixture
async def db():
    """Spin up a real Mongo via Motor against MONGO_URL; clean before each test."""
    client = AsyncIOMotorClient(os.environ["MONGO_URL"])
    db = client[os.environ["DB_NAME"] + "_test"]
    yield db
    await client.drop_database(db.name)

@pytest.fixture
async def client(db):
    from server import app
    async with httpx.AsyncClient(app=app, base_url="http://test") as c:
        yield c
```

### State-machine test pattern

```python
@pytest.mark.parametrize("from_,action,to_,extra", [
    ("available","reserve","reserved", {}),
    ("available","assign","occupied",  {}),
    ("reserved","assign","occupied",   {}),    # writes waiting_session
    ("reserved","close","available",   {"comments":"no show"}),
    ("occupied","clear","available",   {}),
    ("occupied","reassign","occupied", {}),    # writes waiting_session
    ("occupied","reserve_from_occupied","reserved", {}),
])
async def test_transition(client, db, from_, action, to_, extra, seed_table_in_state):
    code = await seed_table_in_state(from_)
    r = await client.post(f"/api/tables/{code}/{action.replace('_','-')}", json=extra)
    assert r.status_code == 200
    body = r.json()
    assert body["status"] == to_
```

Plus a **wrong-state** variant per action: returns `409`.

### Concurrency test

```python
async def test_concurrent_reserve_one_wins(client, db, seed_table_available):
    code = await seed_table_available()
    a, b = await asyncio.gather(
        client.post(f"/api/tables/{code}/reserve", json={"adult":2}),
        client.post(f"/api/tables/{code}/reserve", json={"adult":2}),
        return_exceptions=True,
    )
    statuses = sorted([a.status_code, b.status_code])
    assert statuses == [200, 409]
```

## 3. Frontend unit tests (Vitest)

```
frontend/src/tests/
├── formatRoomId.test.ts
├── filtering.test.ts             (the 9 cases from §06 §9)
├── timeMath.test.ts              (formatElapsed, formatWaiting)
├── responsive.test.ts            (column counts at all reference sizes)
├── stateMachine.test.ts          (the field lifecycle table from §03)
└── store.test.ts                 (Zustand reducers)
```

## 4. E2E (Playwright)

```
e2e/
├── playwright.config.ts          (3 browsers × 3 viewports = 9 matrix)
├── fixtures/
│   └── seedFromApi.ts            (resets DB via /api/app/reset, then seeds)
└── tests/
    ├── 01-startup.spec.ts
    ├── 02-pre-breakfast-tagging.spec.ts
    ├── 03-start-breakfast.spec.ts
    ├── 04-reserve-then-assign.spec.ts
    ├── 05-close-requires-comment.spec.ts
    ├── 06-clear-occupied.spec.ts
    ├── 07-reassign-and-reserve-from-occupied.spec.ts
    ├── 08-dynamic-table-add-clear.spec.ts
    ├── 09-search-and-filters.spec.ts
    ├── 10-reset-all.spec.ts
    ├── 11-reports-current-date.spec.ts
    └── 12-export-xlsx-csv-pdf.spec.ts
```

Each test uses `page.clock.install()` (Playwright 1.45+) to freeze /
advance the wall clock, so timer parity can be asserted deterministically.

## 5. Visual parity tests (optional)

Use Playwright `expect(page).toHaveScreenshot()` against a baseline
captured manually from the Flutter app. Stored under
`e2e/__screenshots__/flutter-baseline/`. Strict pixel match is not the goal
— layout density is. We use a tolerance of `maxDiffPixelRatio: 0.02`.

## 6. CI matrix

```yaml
# .github/workflows/ci.yml (or platform native)
matrix:
  backend:
    - python: ["3.11"]
      mongo:  ["6.0", "7.0"]
  frontend:
    - node: ["20"]
      browsers: ["chromium", "webkit"]
```

## 7. Acceptance gates (per phase)

| Phase | Gate |
|------|------|
| D | All state-machine + concurrency tests green |
| E | Visual snapshots match at 6 reference sizes |
| F | E2E `04-reserve-then-assign` + `05-close-requires-comment` green |
| G | E2E timer-continuity test (advance clock, reload page) green |
| H | Filtering unit tests + E2E `09-search-and-filters` green |
| I | Reports tests + XLSX byte-diff against fixture file |
| J | All suites green; coverage > 80% on services/ and store/ |
| K | Smoke test post-deploy: `/api/healthz` + 3 GETs + 1 POST + UI loads |

## 8. Manual test checklist (UAT)

A hostess walks through this with a stopwatch:

- [ ] Tag VIP on 5 random tables; restart app; tags still present.
- [ ] Start breakfast; tabs appear; filter chips appear.
- [ ] Reserve a table; check the seconds tick.
- [ ] Wait ~30s; assign the reserved table; report shows the waiting time.
- [ ] Reassign an occupied table; report shows the previous occupied time.
- [ ] Add a dynamic table "WC-1"; clear it; it disappears.
- [ ] Add a dynamic table with custom name "Bar-1"; reset; it disappears.
- [ ] Type `12` in search → R#012, R#112, R#120-129, R#212, R#312, R#412
  visible.
- [ ] Toggle VIP filter → only VIP tables visible (per OR semantics).
- [ ] Open reports → today's range shows the test session.
- [ ] Export XLSX → file downloads; orange Room cells, indented sessions.
- [ ] Export CSV → opens cleanly in Excel.
- [ ] Export PDF → A4 layout, summary band, per-room table.
- [ ] Reset all → all tables become available; waiting_sessions preserved.

## 9. Coverage targets

| Layer | Target |
|------|--------|
| Backend services | ≥ 85% |
| Backend routers | ≥ 70% |
| Frontend store | ≥ 90% |
| Frontend hooks | ≥ 80% |
| Frontend components | ≥ 50% (most coverage via Playwright) |

## 10. Test data fixtures

Stored in `backend/tests/fixtures/`:

- `seed_minimal.py` — 5 tables, no sessions.
- `seed_realistic.py` — 177 tables + 200 sessions across 14 days.
- `excel_baseline.xlsx` — reference XLSX for parity diffing.
