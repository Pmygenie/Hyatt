/**
 * Root Zustand store (Phase B skeleton).
 *
 * Slices land in Phase E (tables, appState, ui, selection). For now we
 * expose only a sanity-check counter and the eventual `tick` slice
 * placeholder used by the TimerProvider in Phase G.
 *
 * See /app/docs/05_state_management_and_timers.md §2.2 for the target shape.
 */
import { create } from "zustand";

export const useAppStore = create((set) => ({
  // --- Cosmetic ticker (Phase G will wire setInterval to bumpTick) ---
  tick: 0,
  bumpTick: () => set((s) => ({ tick: s.tick + 1 })),

  // --- Health (Phase B sanity) ---
  backendStatus: "unknown", // "ok" | "down" | "unknown"
  setBackendStatus: (v) => set({ backendStatus: v }),
}));
