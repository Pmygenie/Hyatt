import { describe, it, expect } from 'vitest';

// Test the pure store logic by creating a fresh store for each test
import { create } from 'zustand';

function createTestStore() {
  return create((set, get) => ({
    tables: {},
    appState: {
      breakfast_started: false,
      selected_tables: [],
      active_category_filters: [],
    },
    selectedMode: null,
    searchQuery: '',
    setSelectedMode: (mode) => set({ selectedMode: mode }),
    setSearchQuery: (q) => set({ searchQuery: q ?? '' }),
    tick: 0,
    bumpTick: () => set((s) => ({ tick: s.tick + 1 })),
    setTables: (tablesList) => {
      const map = {};
      for (const t of tablesList) { map[t.code] = t; }
      set({ tables: map });
    },
    setAppState: (state) => set({ appState: state }),
    applyBulkCategories: (codes, category, add) => {
      const snapshot = {};
      const tables = { ...get().tables };
      for (const code of codes) {
        const t = tables[code];
        if (!t) continue;
        snapshot[code] = [...(t.categories || [])];
        const s = new Set(snapshot[code]);
        if (add) s.add(category); else s.delete(category);
        tables[code] = { ...t, categories: Array.from(s) };
      }
      set({ tables });
      return snapshot;
    },
    restoreCategoriesSnapshot: (snapshot) => {
      const tables = { ...get().tables };
      for (const code of Object.keys(snapshot)) {
        const t = tables[code];
        if (!t) continue;
        tables[code] = { ...t, categories: snapshot[code] };
      }
      set({ tables });
    },
  }));
}

describe('useAppStore', () => {
  it('STO-01: setTables creates a map keyed by code', () => {
    const store = createTestStore();
    store.getState().setTables([
      { code: 'R#001', status: 'available' },
      { code: 'R#002', status: 'reserved' },
    ]);
    const tables = store.getState().tables;
    expect(Object.keys(tables)).toHaveLength(2);
    expect(tables['R#001'].status).toBe('available');
  });

  it('STO-02: setAppState updates appState', () => {
    const store = createTestStore();
    store.getState().setAppState({ breakfast_started: true, selected_tables: [], active_category_filters: [] });
    expect(store.getState().appState.breakfast_started).toBe(true);
  });

  it('STO-03: setSelectedMode to "Waiting"', () => {
    const store = createTestStore();
    store.getState().setSelectedMode('Waiting');
    expect(store.getState().selectedMode).toBe('Waiting');
  });

  it('STO-04: setSelectedMode to null', () => {
    const store = createTestStore();
    store.getState().setSelectedMode('Waiting');
    store.getState().setSelectedMode(null);
    expect(store.getState().selectedMode).toBe(null);
  });

  it('STO-05: setSearchQuery to "12"', () => {
    const store = createTestStore();
    store.getState().setSearchQuery('12');
    expect(store.getState().searchQuery).toBe('12');
  });

  it('STO-06: setSearchQuery null → ""', () => {
    const store = createTestStore();
    store.getState().setSearchQuery(null);
    expect(store.getState().searchQuery).toBe('');
  });

  it('STO-07: bumpTick increments tick by 1', () => {
    const store = createTestStore();
    expect(store.getState().tick).toBe(0);
    store.getState().bumpTick();
    expect(store.getState().tick).toBe(1);
    store.getState().bumpTick();
    expect(store.getState().tick).toBe(2);
  });

  it('STO-08: applyBulkCategories (add) adds category + returns snapshot', () => {
    const store = createTestStore();
    store.getState().setTables([
      { code: 'A', categories: [] },
      { code: 'B', categories: ['email'] },
    ]);
    const snapshot = store.getState().applyBulkCategories(['A', 'B'], 'vip', true);
    expect(store.getState().tables['A'].categories).toContain('vip');
    expect(store.getState().tables['B'].categories).toContain('vip');
    expect(store.getState().tables['B'].categories).toContain('email');
    expect(snapshot['A']).toEqual([]);
    expect(snapshot['B']).toEqual(['email']);
  });

  it('STO-09: applyBulkCategories (remove) removes category', () => {
    const store = createTestStore();
    store.getState().setTables([{ code: 'A', categories: ['vip', 'email'] }]);
    store.getState().applyBulkCategories(['A'], 'vip', false);
    expect(store.getState().tables['A'].categories).not.toContain('vip');
    expect(store.getState().tables['A'].categories).toContain('email');
  });

  it('STO-10: restoreCategoriesSnapshot reverts categories', () => {
    const store = createTestStore();
    store.getState().setTables([{ code: 'A', categories: [] }]);
    const snapshot = store.getState().applyBulkCategories(['A'], 'vip', true);
    expect(store.getState().tables['A'].categories).toContain('vip');
    store.getState().restoreCategoriesSnapshot(snapshot);
    expect(store.getState().tables['A'].categories).not.toContain('vip');
  });
});
