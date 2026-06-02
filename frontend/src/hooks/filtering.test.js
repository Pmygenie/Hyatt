import { describe, it, expect } from 'vitest';
import { formatRoomId, extractNumber } from '@/utils/formatRoomId';
import { bucketBySection } from '@/utils/sections';

// Pure-function test of the filtering logic extracted from useFilteredTables.
// We can't test the hook directly (needs React context), but we test the
// core matching, sorting, and bucketing logic.

const STATUS_PRIORITY = { available: 0, reserved: 1, occupied: 2 };

function matchesSearch(table, query) {
  if (!query) return true;
  const raw = query.trim();
  if (raw === '') return true;
  const rawLower = raw.toLowerCase();
  const normalisedQuery = formatRoomId(raw).toLowerCase();
  const code = (table.code || '').toLowerCase();
  const normalisedCode = formatRoomId(table.code).toLowerCase();
  return normalisedCode.includes(normalisedQuery) || code.includes(rawLower);
}

function matchesMode(table, mode) {
  if (mode === null || mode === undefined) return true;
  if (mode === 'Not Arrived') return table.status === 'available';
  if (mode === 'Waiting') return table.status === 'reserved';
  if (mode === 'Seated') return table.status === 'occupied';
  return true;
}

function matchesCategories(table, activeFilters, breakfastStarted) {
  if (!breakfastStarted) return true;
  if (!activeFilters || activeFilters.length === 0) return true;
  const cats = table.categories || [];
  for (const f of activeFilters) {
    if (cats.includes(f)) return true;
  }
  return false;
}

function compareWaiting(a, b) {
  const ta = a.waiting_start_time ? Date.parse(a.waiting_start_time) : Infinity;
  const tb = b.waiting_start_time ? Date.parse(b.waiting_start_time) : Infinity;
  return ta - tb;
}

function compareAllMode(a, b) {
  const pa = STATUS_PRIORITY[a.status] ?? 99;
  const pb = STATUS_PRIORITY[b.status] ?? 99;
  if (pa !== pb) return pa - pb;
  return extractNumber(a.code) - extractNumber(b.code);
}

// Generate test tables
function makeTables(count, startNum, section, overrides = {}) {
  return Array.from({ length: count }, (_, i) => ({
    code: `R#${String(startNum + i).padStart(3, '0')}`,
    status: 'available',
    section,
    sort_order: startNum + i,
    is_dynamic: false,
    categories: [],
    waiting_start_time: null,
    occupied_time: null,
    ...overrides,
  }));
}

const ALL_TABLES = [
  ...makeTables(25, 1, 0),    // R#001-R#025 section 0
  ...makeTables(35, 104, 1),  // R#104-R#138 section 1
  ...makeTables(39, 203, 2),  // R#203-R#241 section 2
  ...makeTables(41, 301, 3),  // R#301-R#341 section 3
  ...makeTables(37, 403, 4),  // R#403-R#439 section 4
];

describe('Filtering — search', () => {
  it('FIL-01: empty search → all tables shown', () => {
    const filtered = ALL_TABLES.filter(t => matchesSearch(t, ''));
    expect(filtered).toHaveLength(177);
  });

  it('FIL-02: search "12" → 15 matches', () => {
    // R#012, R#112(no), R#120-R#129(section 1: R#120..R#129), R#212, R#312, R#412
    // From our set: R#012(sect0), R#120-R#129(sect1, 10 tables), R#212(sect2), R#312(sect3), R#412(sect4)
    // That's 1+10+1+1+1 = 14... let me check R#112
    // R#104..R#138 includes R#112, so R#112 is in set
    // "12" formatted = R#012. Does R#112 contain "012"? formatRoomId("R#112")="R#112", "r#012" not in "r#112"
    // But raw: "r#112".includes("12") = true!
    // So matches: R#012, R#112, R#120-R#129, R#212, R#312, R#412 = 1+1+10+1+1+1 = 15
    const filtered = ALL_TABLES.filter(t => matchesSearch(t, '12'));
    expect(filtered).toHaveLength(15);
    const codes = filtered.map(t => t.code);
    expect(codes).toContain('R#012');
    expect(codes).toContain('R#112');
    expect(codes).toContain('R#212');
    expect(codes).toContain('R#312');
    expect(codes).toContain('R#412');
  });

  it('FIL-03: search "wc" on dynamic tables (case-insensitive)', () => {
    const tables = [...ALL_TABLES, { code: 'WC-1', status: 'available', section: null, categories: [] }];
    const filtered = tables.filter(t => matchesSearch(t, 'wc'));
    expect(filtered.length).toBeGreaterThan(0);
    expect(filtered.every(t => t.code.toLowerCase().includes('wc'))).toBe(true);
  });

  it('FIL-10: search "0" matches many tables', () => {
    const filtered = ALL_TABLES.filter(t => matchesSearch(t, '0'));
    expect(filtered.length).toBeGreaterThan(50);
  });

  it('FIL-11: search "r" matches all regular tables', () => {
    const filtered = ALL_TABLES.filter(t => matchesSearch(t, 'r'));
    expect(filtered).toHaveLength(177);
  });
});

describe('Filtering — mode', () => {
  it('FIL-04: Waiting mode → only reserved tables', () => {
    const tables = [
      { code: 'R#001', status: 'reserved', categories: ['vip'], waiting_start_time: '2026-01-01T10:00:00Z' },
      { code: 'R#002', status: 'reserved', categories: ['vip'], waiting_start_time: '2026-01-01T10:01:00Z' },
      { code: 'R#003', status: 'reserved', categories: [], waiting_start_time: '2026-01-01T10:02:00Z' },
      { code: 'R#004', status: 'available', categories: ['vip'] },
    ];
    const filtered = tables
      .filter(t => matchesMode(t, 'Waiting'))
      .filter(t => matchesCategories(t, ['vip'], true));
    expect(filtered).toHaveLength(2); // R#001, R#002
    // Sort by waiting_start_time ASC (C-23)
    const sorted = [...filtered].sort(compareWaiting);
    expect(sorted[0].code).toBe('R#001'); // oldest first
  });

  it('FIL-05: Seated mode + email + complain → OR logic', () => {
    const tables = [
      { code: 'R#001', status: 'occupied', categories: ['email'] },
      { code: 'R#002', status: 'occupied', categories: ['complain'] },
      { code: 'R#003', status: 'occupied', categories: [] },
    ];
    const filtered = tables
      .filter(t => matchesMode(t, 'Seated'))
      .filter(t => matchesCategories(t, ['email', 'complain'], true));
    expect(filtered).toHaveLength(2); // R#001, R#002 (OR logic)
    expect(filtered.map(t => t.code)).not.toContain('R#003');
  });
});

describe('Filtering — category gate on breakfast', () => {
  it('FIL-14: category filter ignored when breakfastStarted=false', () => {
    const tables = [
      { code: 'R#001', status: 'available', categories: [] },
      { code: 'R#002', status: 'available', categories: ['vip'] },
    ];
    const filtered = tables.filter(t => matchesCategories(t, ['vip'], false));
    expect(filtered).toHaveLength(2); // All shown — filter ignored pre-breakfast
  });
});

describe('Filtering — sort orders', () => {
  it('FIL-12: All mode sort → (statusPriority, extractNumber) within section (C-24)', () => {
    const tables = [
      { code: 'R#005', status: 'occupied', section: 0 },
      { code: 'R#001', status: 'reserved', section: 0 },
      { code: 'R#003', status: 'available', section: 0 },
      { code: 'R#002', status: 'available', section: 0 },
    ];
    const sorted = [...tables].sort(compareAllMode);
    expect(sorted.map(t => t.code)).toEqual(['R#002', 'R#003', 'R#001', 'R#005']);
  });

  it('FIL-13: Waiting mode sort → waiting_start_time ASC (C-23)', () => {
    const tables = [
      { code: 'R#002', status: 'reserved', waiting_start_time: '2026-01-01T10:02:00Z' },
      { code: 'R#001', status: 'reserved', waiting_start_time: '2026-01-01T10:00:00Z' },
      { code: 'R#003', status: 'reserved', waiting_start_time: '2026-01-01T10:01:00Z' },
    ];
    const sorted = [...tables].sort(compareWaiting);
    expect(sorted.map(t => t.code)).toEqual(['R#001', 'R#003', 'R#002']); // oldest first
  });
});

describe('Filtering — bucketing', () => {
  it('FIL-06: after reset, all 177 available tables bucketed into 5 sections', () => {
    const result = bucketBySection(ALL_TABLES);
    expect(result.sections[0]).toHaveLength(25);
    expect(result.sections[1]).toHaveLength(35);
    expect(result.sections[2]).toHaveLength(39);
    expect(result.sections[3]).toHaveLength(41);
    expect(result.sections[4]).toHaveLength(37);
    expect(result.dynamic).toHaveLength(0);
  });
});
