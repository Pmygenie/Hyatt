import { create } from "zustand";

const useAppStore = create((set) => ({
  tables: {},
  appState: {
    breakfast_started: false,
    selected_tables: [],
    active_category_filters: [],
  },

  setTables: (tablesList) => {
    const map = {};
    for (const t of tablesList) {
      map[t.code] = t;
    }
    set({ tables: map });
  },

  setAppState: (state) => set({ appState: state }),
}));

export default useAppStore;
