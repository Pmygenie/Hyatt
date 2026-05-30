/**
 * Phase H (Δ-13) — Status mode tabs.
 *
 * CR-0014a polish (Δ-13a, 2026-05-30):
 *  - Dropped the "All" pill. Toggling the currently-active tab clears
 *    the mode back to `null` (which is the default "show everything"
 *    state). Three tabs only: Not Arrived / Waiting / Seated.
 *  - Unified pill geometry: `rounded-full px-3 py-1 text-xs` to match
 *    `SearchField` and `CategoryFilterChips`.
 */
import useAppStore from "@/store/useAppStore";

const MODES = [
  { id: "Not Arrived", label: "Not Arrived" },
  { id: "Waiting", label: "Waiting" },
  { id: "Seated", label: "Seated" },
];

export default function ModeTabs() {
  const selectedMode = useAppStore((s) => s.selectedMode);
  const setSelectedMode = useAppStore((s) => s.setSelectedMode);

  return (
    <div
      data-testid="mode-tabs"
      className="flex items-center gap-1 overflow-x-auto no-scrollbar"
    >
      {MODES.map((m) => {
        const active = selectedMode === m.id;
        const testId = `mode-tab-${m.id.toLowerCase().replace(/\s+/g, "-")}`;
        return (
          <button
            key={m.id}
            data-testid={testId}
            onClick={() => setSelectedMode(active ? null : m.id)}
            className="whitespace-nowrap rounded-full px-3 py-1 text-xs font-medium transition-colors"
            style={{
              backgroundColor: active ? "#424242" : "transparent",
              border: `1px solid ${active ? "#424242" : "#E0E0E0"}`,
              color: active ? "#FFFFFF" : "#424242",
            }}
          >
            {m.label}
          </button>
        );
      })}
    </div>
  );
}
