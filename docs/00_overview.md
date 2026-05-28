# 00 — Overview & Migration Goals

## 1. What is MyGenie Hostess?

A single-tenant, on-device restaurant **hostess / front-of-house** application
used to manage **table availability, reservations and seating** during
service (primarily breakfast). It runs entirely offline on the device using
Flutter + SharedPreferences.

The application supports:

- **180+ physical tables** organised into **5 floor sections** (R#001-025,
  R#104-138, R#203-241, R#301-341, R#403-439).
- A "**NR**" (Not-Regular) section for **dynamically added overflow tables**
  (custom-named, e.g. `WC-1`, `Table Smith`).
- A **multi-category tagging system** (VIP / Email / Complain) applied
  *before* service starts.
- A **two-phase service mode**:
  - *Pre-breakfast*: tables are selectable to be tagged with categories.
  - *Post-breakfast*: tables become operational (Reserve / Assign / Close / Clear).
- A **waiting-time analytics report** with day-wise & detailed Excel export.

## 2. Why migrate?

| Limitation today | Consequence | Migration addresses it by |
|------------------|-------------|---------------------------|
| Single-device, no shared state | Two hosts cannot collaborate | Centralised MongoDB |
| Local SharedPreferences only | Data lost if device wiped; no backup | Server persistence |
| Flutter timer loop ticks every second across all 180+ tables | Performance jitter | Client timers from authoritative `start_time` |
| Excel-only export, Android-bound | Not portable for managers | Server-generated XLSX + CSV + PDF |
| No audit trail | Cannot prove SLA / waiting-time complaints | Append-only `waiting_sessions` collection |
| No multi-user model | No accountability | Optional JWT auth (deferred) |

## 3. Golden rule of this migration

> **No existing business functionality may be lost or changed during migration**,
> unless the change is explicitly approved and tracked as a deliberate *Δ*.

Every document in this set carries a **traceability table** mapping the Flutter
code (file + line) to the React + FastAPI + MongoDB counterpart so this rule
can be enforced mechanically during code review.

## 4. Target stack at a glance

```
┌──────────────────────────────────┐
│           React 18 (CRA)         │  ◄── runs on /app/frontend
│  - Functional components + hooks │
│  - Zustand for global state      │
│  - React Query for server cache  │
│  - shadcn/ui + Tailwind          │
│  - Client-side timers via setInterval
└──────────────┬───────────────────┘
               │ REST (/api/*)
               ▼
┌──────────────────────────────────┐
│       FastAPI (Python 3.11+)     │  ◄── runs on /app/backend
│  - Routers: tables, reservations,│
│             waiting, reports,    │
│             dynamic, categories  │
│  - Pydantic v2 + PyObjectId      │
│  - Motor (async MongoDB driver)  │
└──────────────┬───────────────────┘
               │
               ▼
┌──────────────────────────────────┐
│            MongoDB               │
│  Collections:                    │
│   - tables                       │
│   - waiting_sessions             │
│   - app_state (singleton)        │
│   - dynamic_tables (sub-doc)     │
└──────────────────────────────────┘
```

## 5. Out of scope for Phase 1

- Code generation of any kind.
- Any deployment / CI changes.
- Any business-logic improvement (deferred to a separate "Δ proposals" doc).

## 6. Glossary (used throughout the docs)

| Term | Meaning |
|------|---------|
| **Section** | A floor block of contiguous room IDs (5 sections + NR). |
| **NR** | "Not-Regular" — the dynamic-tables section that appears at the bottom. |
| **Dynamic table** | A table created at runtime via "Add Extra Table"; carries `isDynamic = true`. |
| **Category** | One of `vip` / `email` / `complain`; a table may carry any subset. |
| **Breakfast started** | Boolean global flag that gates operational features. |
| **Mode tab** | One of `Not Arrived` / `Waiting` / `Seated`, or `null` (no filter). |
| **Waiting session** | A persisted record of how long a guest waited, written when reservation → occupied (and other transitions). |
| **Table state** | One of `available` / `reserved` / `occupied` (enum index 0 / 2 / 1 — see §03). |
