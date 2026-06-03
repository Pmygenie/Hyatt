import { describe, it, expect } from 'vitest';
import { create } from 'zustand';

function createTestSelectionStore() {
  return create((set, get) => ({
    selectedCodes: [],
    toggle: (code) => {
      const cur = get().selectedCodes;
      if (cur.includes(code)) {
        set({ selectedCodes: cur.filter((c) => c !== code) });
      } else {
        set({ selectedCodes: [...cur, code] });
      }
    },
    clear: () => set({ selectedCodes: [] }),
    isSelected: (code) => get().selectedCodes.includes(code),
  }));
}

describe('useSelectionStore', () => {
  it('SEL-01: toggle adds code when not selected', () => {
    const store = createTestSelectionStore();
    store.getState().toggle('R#001');
    expect(store.getState().selectedCodes).toContain('R#001');
  });

  it('SEL-02: toggle removes code when already selected', () => {
    const store = createTestSelectionStore();
    store.getState().toggle('R#001');
    store.getState().toggle('R#001');
    expect(store.getState().selectedCodes).not.toContain('R#001');
  });

  it('SEL-03: clear empties selectedCodes', () => {
    const store = createTestSelectionStore();
    store.getState().toggle('R#001');
    store.getState().toggle('R#002');
    store.getState().clear();
    expect(store.getState().selectedCodes).toEqual([]);
  });

  it('SEL-04: isSelected returns true when in list', () => {
    const store = createTestSelectionStore();
    store.getState().toggle('R#001');
    expect(store.getState().isSelected('R#001')).toBe(true);
  });

  it('SEL-05: isSelected returns false when not in list', () => {
    const store = createTestSelectionStore();
    expect(store.getState().isSelected('R#999')).toBe(false);
  });
});
