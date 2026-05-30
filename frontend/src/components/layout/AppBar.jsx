/**
 * Phase H (Δ-13) — responsive AppBar with 3 filter clusters.
 *
 * Layout breakpoints (Tailwind):
 *   xl (≥1280px): 1 row — [brand] [mode tabs] [search] [chips] [Reset][📊]
 *   md (≥768px) : 2 rows — Row 1 [brand]                  [Reset][📊]
 *                          Row 2 [mode tabs] [search] [chips]
 *   <md         : 3 rows — Row 1 [brand]                  [Reset][📊]
 *                          Row 2 [mode tabs] [🔍 icon]
 *                          Row 3 [chips]  (only if breakfast_started)
 *
 * Reset + Report icon stay top-right on every viewport. C-22 + Stage 3 Q2.4.
 */
import { BarChart3 } from "lucide-react";
import useAppStore from "@/store/useAppStore";
import {
  StartBreakfastButton,
  ResetButton,
} from "@/components/controls/LifecycleButtons";
import ModeTabs from "@/components/appbar/ModeTabs";
import SearchField from "@/components/appbar/SearchField";
import CategoryFilterChips from "@/components/appbar/CategoryFilterChips";

export default function AppBar() {
  const breakfastStarted = useAppStore((s) => s.appState?.breakfast_started);

  return (
    <header
      data-testid="app-bar"
      className="sticky top-0 z-50"
      style={{ backgroundColor: "#FFFFFF", borderBottom: "1px solid #E0E0E0" }}
    >
      {/* Row 1: brand left, lifecycle + report right */}
      <div className="flex items-center justify-between px-4 py-3 gap-3">
        <div className="flex items-center gap-3 min-w-0">
          <div
            data-testid="app-logo"
            className="flex items-center justify-center rounded-lg shrink-0"
            style={{ width: 36, height: 36, backgroundColor: "#424242" }}
          >
            <span className="text-white font-bold text-sm">MG</span>
          </div>
          <span
            className="text-base font-semibold truncate"
            style={{ color: "#424242" }}
          >
            MyGenie Hostess
          </span>

          {/* Inline filter cluster — visible only at ≥xl (single-row layout) */}
          <div className="hidden xl:flex items-center gap-3 ml-4">
            <ModeTabs />
            <SearchField />
            <CategoryFilterChips />
          </div>
        </div>

        <div className="flex items-center gap-2 shrink-0">
          {breakfastStarted ? <ResetButton /> : <StartBreakfastButton />}
          <button
            data-testid="report-btn"
            className="flex items-center justify-center rounded-lg p-2 hover:bg-gray-100 transition-colors"
            title="Reports"
          >
            <BarChart3 size={22} style={{ color: "#2196F3" }} />
          </button>
        </div>
      </div>

      {/* Row 2 (and 3 on mobile): tablet/mobile filter cluster.
          Hidden at ≥xl because it's inline in Row 1. */}
      <div
        data-testid="filter-row"
        className="xl:hidden flex items-center gap-2 px-4 pb-3 border-t"
        style={{ borderColor: "#F3F4F6", backgroundColor: "#FAFAFA" }}
      >
        {/* On <md (mobile), tabs + search icon share one row; chips wrap below */}
        <div className="flex items-center gap-2 pt-3 flex-1 min-w-0 overflow-hidden">
          <ModeTabs />
          <SearchField />
        </div>

        {/* Chips: at md they're inline on row 2;
            at <md they wrap to a 3rd visual row via flex-wrap */}
        <div className="hidden md:flex items-center pt-3">
          <CategoryFilterChips />
        </div>
      </div>

      {/* Row 3 (mobile only): chips on their own row */}
      <div
        data-testid="filter-row-mobile-chips"
        className="md:hidden flex items-center gap-2 px-4 pb-3"
        style={{ backgroundColor: "#FAFAFA" }}
      >
        <CategoryFilterChips />
      </div>
    </header>
  );
}
