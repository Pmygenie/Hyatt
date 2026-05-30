/**
 * Phase H (Δ-13) — responsive AppBar.
 *
 * CR-0014a polish (Δ-13a, 2026-05-30):
 *  - Desktop (≥xl): single row with search **centred** between
 *    left brand+tabs cluster and right chips+lifecycle cluster.
 *  - Tablet (md to xl): 2 rows. Row 1 brand + actions. Row 2 inline
 *    tabs + search + chips.
 *  - Mobile (<md): 3 rows. Row 1 brand + actions. Row 2 tabs only
 *    (ALWAYS VISIBLE). Row 3 = chips + circular 🔍 icon. On
 *    icon-tap, Row 3 collapses chips and expands the search input
 *    to fill the row. ✕ restores chips view.
 *  - `Reset` + Report icon stay top-right on every viewport.
 */
import { useState } from "react";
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
  const [mobileSearchExpanded, setMobileSearchExpanded] = useState(false);

  return (
    <header
      data-testid="app-bar"
      className="sticky top-0 z-50"
      style={{ backgroundColor: "#FFFFFF", borderBottom: "1px solid #E0E0E0" }}
    >
      {/* Row 1: brand left, lifecycle + report right.
          On desktop (≥xl): also hosts tabs (left) and centred search and
          right-aligned chips for the single-row layout. */}
      <div className="flex items-center px-4 py-3 gap-3">
        {/* Left cluster: brand + (xl) tabs */}
        <div className="flex items-center gap-3 shrink-0 min-w-0">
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
          <div className="hidden xl:flex ml-4">
            <ModeTabs />
          </div>
        </div>

        {/* Centre cluster — only at ≥xl: centred search */}
        <div className="hidden xl:flex flex-1 justify-center">
          <SearchField />
        </div>

        {/* Right cluster: (xl) chips + always lifecycle + report */}
        <div className="flex items-center gap-2 shrink-0 ml-auto xl:ml-0">
          <div className="hidden xl:flex">
            <CategoryFilterChips />
          </div>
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

      {/* TABLET (md to <xl): single secondary row with tabs + search + chips */}
      <div
        data-testid="filter-row-tablet"
        className="hidden md:flex xl:hidden items-center gap-3 px-4 pb-3 pt-1 border-t"
        style={{ borderColor: "#F3F4F6", backgroundColor: "#FAFAFA" }}
      >
        <ModeTabs />
        <SearchField />
        <CategoryFilterChips />
      </div>

      {/* MOBILE (<md): Row 2 — tabs only, ALWAYS visible. */}
      <div
        data-testid="filter-row-mobile-tabs"
        className="md:hidden flex items-center px-4 pt-2 pb-1 border-t"
        style={{ borderColor: "#F3F4F6", backgroundColor: "#FAFAFA" }}
      >
        <ModeTabs />
      </div>

      {/* MOBILE (<md): Row 3 — chips + 🔍 icon when collapsed,
          full-width search input when expanded (chips hidden). */}
      {breakfastStarted && (
        <div
          data-testid="filter-row-mobile-chips"
          className="md:hidden flex items-center gap-2 px-4 pb-3 pt-1"
          style={{ backgroundColor: "#FAFAFA" }}
        >
          {!mobileSearchExpanded && (
            <>
              <div className="flex-1 min-w-0 overflow-hidden">
                <CategoryFilterChips />
              </div>
              <SearchField
                mobileExpanded={false}
                onToggleMobile={setMobileSearchExpanded}
              />
            </>
          )}
          {mobileSearchExpanded && (
            <SearchField
              mobileExpanded={true}
              onToggleMobile={setMobileSearchExpanded}
            />
          )}
        </div>
      )}

      {/* MOBILE (<md): when breakfast NOT started, no chips — but search
          icon still useful. Provide a thin row with just the icon. */}
      {!breakfastStarted && (
        <div
          data-testid="filter-row-mobile-search-only"
          className="md:hidden flex items-center justify-end gap-2 px-4 pb-3 pt-1"
          style={{ backgroundColor: "#FAFAFA" }}
        >
          <SearchField
            mobileExpanded={mobileSearchExpanded}
            onToggleMobile={setMobileSearchExpanded}
          />
        </div>
      )}
    </header>
  );
}
