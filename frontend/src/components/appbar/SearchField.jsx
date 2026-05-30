/**
 * Phase H — Search field.
 *
 * Desktop (≥md): inline input, 240px wide.
 * Mobile (<md): icon button → tap → expands to full-row input with
 * `✕` to collapse. State is the same `useAppStore.searchQuery` —
 * collapse does NOT clear the query unless the user taps `✕`.
 *
 * Client-only (C-22).
 */
import { useState } from "react";
import { Search, X } from "lucide-react";
import useAppStore from "@/store/useAppStore";

export default function SearchField() {
  const searchQuery = useAppStore((s) => s.searchQuery);
  const setSearchQuery = useAppStore((s) => s.setSearchQuery);
  const [mobileExpanded, setMobileExpanded] = useState(false);

  const handleClearAndCollapse = () => {
    setSearchQuery("");
    setMobileExpanded(false);
  };

  return (
    <>
      {/* Desktop / tablet inline input */}
      <div
        data-testid="search-field-desktop"
        className="hidden md:flex items-center gap-2 rounded-full border px-3 py-1 w-[240px]"
        style={{ borderColor: "#E0E0E0", backgroundColor: "#FAFAFA" }}
      >
        <Search size={14} style={{ color: "#9CA3AF" }} />
        <input
          data-testid="search-input-desktop"
          type="text"
          value={searchQuery}
          onChange={(e) => setSearchQuery(e.target.value)}
          placeholder="Search tables…"
          className="flex-1 bg-transparent text-xs outline-none"
          style={{ color: "#424242" }}
        />
        {searchQuery && (
          <button
            data-testid="search-clear-desktop"
            onClick={() => setSearchQuery("")}
            className="rounded-full p-0.5 hover:bg-gray-200"
            aria-label="Clear search"
          >
            <X size={12} style={{ color: "#6B7280" }} />
          </button>
        )}
      </div>

      {/* Mobile collapsed → icon trigger */}
      {!mobileExpanded && (
        <button
          data-testid="search-icon-mobile"
          onClick={() => setMobileExpanded(true)}
          className="md:hidden flex items-center justify-center rounded-lg p-2 hover:bg-gray-100"
          aria-label="Open search"
        >
          <Search size={18} style={{ color: "#424242" }} />
        </button>
      )}

      {/* Mobile expanded → full-row input */}
      {mobileExpanded && (
        <div
          data-testid="search-field-mobile"
          className="md:hidden flex items-center gap-2 rounded-full border px-3 py-1 flex-1"
          style={{ borderColor: "#E0E0E0", backgroundColor: "#FAFAFA" }}
        >
          <Search size={14} style={{ color: "#9CA3AF" }} />
          <input
            autoFocus
            data-testid="search-input-mobile"
            type="text"
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            placeholder="Search tables…"
            className="flex-1 bg-transparent text-xs outline-none"
            style={{ color: "#424242" }}
          />
          <button
            data-testid="search-collapse-mobile"
            onClick={handleClearAndCollapse}
            className="rounded-full p-0.5 hover:bg-gray-200"
            aria-label="Close search"
          >
            <X size={14} style={{ color: "#6B7280" }} />
          </button>
        </div>
      )}
    </>
  );
}
