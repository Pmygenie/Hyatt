/**
 * Phase H (Δ-13) — responsive AppBar.
 *
 * CR-0014b polish (Δ-13b, 2026-05-30):
 *  - Mobile (<md): search icon MOVED to tab row. When expanded, tabs
 *    hide (not chips). Chips stay visible in their own row, centred.
 *  - Tablet (md to xl): 3-section flex. Tabs LEFT, search CENTRED,
 *    chips RIGHT. `pt-3` for breathing room from brand row.
 *  - Pill geometry on tabs/chips/search → rounded-md (handled in
 *    child components).
 *  - Desktop (≥xl): unchanged. Search centred between brand+tabs
 *    cluster (left) and chips+actions cluster (right).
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
      {/* Row 1: brand left, lifecycle + report right. Desktop (≥xl)
          also inlines tabs (left) + centred search + right-aligned chips. */}
      <div className="flex items-center px-4 py-3 gap-3">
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

        {/* Desktop centre — centred search at ≥xl */}
        <div className="hidden xl:flex flex-1 justify-center">
          <SearchField />
        </div>

        {/* Right cluster */}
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

      {/* TABLET (md to <xl): 3-section row. Tabs left · search centred · chips right.
          `pt-3` gives breathing room from brand row. Δ-13b. */}
      <div
        data-testid="filter-row-tablet"
        className="hidden md:flex xl:hidden items-center gap-3 px-4 pb-3 pt-3 border-t"
        style={{ borderColor: "#F3F4F6", backgroundColor: "#FAFAFA" }}
      >
        <div className="shrink-0">
          <ModeTabs />
        </div>
        <div className="flex-1 flex justify-center">
          <SearchField />
        </div>
        <div className="shrink-0">
          <CategoryFilterChips />
        </div>
      </div>

      {/* MOBILE (<md) Row 2 — TABS + SEARCH ICON share the row.
          When expanded, tabs hide and search input fills the row. Δ-13b. */}
      <div
        data-testid="filter-row-mobile-tabs"
        className="md:hidden flex items-center gap-2 px-4 pt-3 pb-1 border-t"
        style={{ borderColor: "#F3F4F6", backgroundColor: "#FAFAFA" }}
      >
        {!mobileSearchExpanded && (
          <>
            <div className="flex-1 min-w-0 overflow-hidden">
              <ModeTabs />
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

      {/* MOBILE (<md) Row 3 — chips CENTERED. Stays visible even when
          search is expanded. Δ-13b. */}
      {breakfastStarted && (
        <div
          data-testid="filter-row-mobile-chips"
          className="md:hidden flex items-center gap-2 px-4 pb-3 pt-2"
          style={{ backgroundColor: "#FAFAFA" }}
        >
          <CategoryFilterChips centerOnMobile />
        </div>
      )}
    </header>
  );
}
